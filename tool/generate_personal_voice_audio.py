#!/usr/bin/env python3
"""
Kıssadan Öğren — Stüdyo Kalitesinde Kişisel Sesli Anlatım Üreticisi (v2)
========================================================================
Model   : Chatterbox Multilingual (Resemble AI — MIT Lisansı, ticari kullanıma açık)
Dil     : Yalnızca Türkçe (`language_id="tr"`)
Referans: `assets/raw_imports/referans_sesim.wav` (15–18 sn temiz konuşma penceresi)

Kalite & Doğruluk Özellikleri:
  1. Kapsamlı Türkçe telaffuz motoru (İslami kısaltmalar, sıra sayıları, Romen rakamları,
     sûre/âyet parantezleri, `İbn` -> `İbni`, `b.` -> `bin`, şapkalı ünlü dengesi).
  2. Doğal anlatım ritmi ve duraklar (Başlık -> 650ms, cümle -> 330ms, paragraf -> 560ms,
     hisse geçişi -> 480ms, maddeler arası -> 420ms).
  3. Sıfır nefes / iç çekme / hışırtı kuyruğu:
     - `faster-whisper` (`word_timestamps=True`) ile her parçada son Türkçe kelimenin
       gerçek bitiş milisaniyesi kilitlenir (`+165ms` ünsüz korumalı kuyruk + `48ms` kosinüs sönümleme).
     - Eksik/bozuk sentez yakalanırsa o parça otomatik 1 kez yeniden üretilir.
  4. KESİN KIRMIZI ÇİZGİ: Kur'an sûreleri, Zamm-ı Sûreler ve Namaz duaları ASLA üretilmez.
"""

from __future__ import annotations

import argparse
from dataclasses import dataclass
from datetime import datetime, timezone
import hashlib
import inspect
import json
from pathlib import Path
import re
import subprocess
import sys
import tempfile
from typing import Any
import wave

PROJECT_ROOT = Path(__file__).resolve().parent.parent
DEFAULT_REFERENCE_WAV = PROJECT_ROOT / "assets" / "raw_imports" / "referans_sesim.wav"
DEFAULT_OUTPUT_ROOT = PROJECT_ROOT / "docs" / "audio" / "tr"
GITHUB_PAGES_AUDIO_BASE = (
    "https://taskinaliramazan-coder.github.io/kissadanogren/audio/tr"
)

# KESİN KIRMIZI ÇİZGİ: Kur'an sûreleri, Zamm-ı Sûreler ve Namaz dosyaları asla taranmaz!
EXCLUDED_FILENAMES: frozenset[str] = frozenset(
    {
        "zammi_sureler.json",
        "elifba_curriculum.json",
        "yerli_rehber.json",
        "religious_days.json",
        "social_feed.json",
    }
)

# Arapça Unicode aralıkları (Türkçe kişisel sesle kesinlikle okunmaz)
_ARABIC_BLOCK_RE = re.compile(
    r"[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF\u064B-\u065F\u0670]+"
)


@dataclass(frozen=True)
class NarrationSegment:
    text: str
    pause_after_ms: int = 330


@dataclass(frozen=True)
class NarrationItem:
    item_id: str
    category: str
    title: str
    segments: tuple[NarrationSegment, ...]
    source_file: str

    @property
    def text(self) -> str:
        return " ".join(s.text for s in self.segments)


# ---------------------------------------------------------------------------
# 1) Gelişmiş Türkçe Sayı, Sıra Sayısı, Kısaltma ve İslami Telaffuz Motoru
# ---------------------------------------------------------------------------
_ONES = ["", "bir", "iki", "üç", "dört", "beş", "altı", "yedi", "sekiz", "dokuz"]
_TENS = ["", "on", "yirmi", "otuz", "kırk", "elli", "altmış", "yetmiş", "seksen", "doksan"]

_ORDINAL_LAST_WORD: dict[str, str] = {
    "sıfır": "sıfırıncı",
    "bir": "birinci",
    "iki": "ikinci",
    "üç": "üçüncü",
    "dört": "dördüncü",
    "beş": "beşinci",
    "altı": "altıncı",
    "yedi": "yedinci",
    "sekiz": "sekizinci",
    "dokuz": "dokuzuncu",
    "on": "onuncu",
    "yirmi": "yirminci",
    "otuz": "otuzuncu",
    "kırk": "kırkıncı",
    "elli": "ellinci",
    "altmış": "altmışıncı",
    "yetmiş": "yetmişinci",
    "seksen": "sekseninci",
    "doksan": "doksanıncı",
    "yüz": "yüzüncü",
    "bin": "bininci",
}

_ROMAN_ORDINALS: dict[str, str] = {
    "I": "birinci",
    "II": "ikinci",
    "III": "üçüncü",
    "IV": "dördüncü",
    "V": "beşinci",
    "VI": "altıncı",
    "VII": "yedinci",
    "VIII": "sekizinci",
    "IX": "dokuzuncu",
    "X": "onuncu",
    "XI": "on birinci",
    "XII": "on ikinci",
    "XIII": "on üçüncü",
    "XIV": "on dördüncü",
    "XV": "on beşinci",
    "XVI": "on altıncı",
    "XVII": "on yedinci",
    "XVIII": "on sekizinci",
    "XIX": "on dokuzuncu",
    "XX": "yirminci",
    "XXI": "yirmi birinci",
}


def _int_to_turkish_words(n: int) -> str:
    if n < 0:
        return f"eksi {_int_to_turkish_words(-n)}"
    if n == 0:
        return "sıfır"
    if n >= 1_000_000:
        return str(n)

    parts: list[str] = []
    thousands = n // 1000
    rem = n % 1000
    if thousands > 0:
        parts.append("bin" if thousands == 1 else f"{_int_to_turkish_words(thousands)} bin")
    hundreds = rem // 100
    rem = rem % 100
    if hundreds > 0:
        parts.append("yüz" if hundreds == 1 else f"{_ONES[hundreds]} yüz")
    tens = rem // 10
    ones = rem % 10
    if tens > 0:
        parts.append(_TENS[tens])
    if ones > 0:
        parts.append(_ONES[ones])
    return " ".join(parts)


def _int_to_turkish_ordinal(n: int) -> str:
    words = _int_to_turkish_words(n).split()
    if not words:
        return str(n)
    last = words[-1]
    words[-1] = _ORDINAL_LAST_WORD.get(last, last + "inci")
    return " ".join(words)


# Doğal Türkçe edep ve durak vurgulu kısaltma dönüşümleri
_ABBREV_RULES: list[tuple[re.Pattern[str], str]] = [
    (re.compile(r"\(\s*s\.?\s*a\.?\s*[vs]\.?\s*\)", re.I), ", sallallahu aleyhi ve sellem,"),
    (re.compile(r"\bs\.a\.[vs]\.?", re.I), ", sallallahu aleyhi ve sellem,"),
    (re.compile(r"\(\s*a\.?\s*s\.?\s*\)", re.I), ", aleyhisselam,"),
    (re.compile(r"\ba\.s\.?", re.I), ", aleyhisselam,"),
    (re.compile(r"\(\s*r\.?\s*anh[aâ]\s*\)", re.I), ", radıyallahu anha,"),
    (re.compile(r"\br\.?\s*anh[aâ]\.?", re.I), ", radıyallahu anha,"),
    (re.compile(r"\(\s*r\.?\s*anh[uü]m[aâ]\s*\)", re.I), ", radıyallahu anhüma,"),
    (re.compile(r"\(\s*r\.?\s*a\.?\s*\)", re.I), ", radıyallahu anh,"),
    (re.compile(r"\br\.a\.?", re.I), ", radıyallahu anh,"),
    (re.compile(r"\(\s*rh\.?\s*\)", re.I), ", rahmetullahi aleyh,"),
    (re.compile(r"\brh\.", re.I), ", rahmetullahi aleyh,"),
    (re.compile(r"\(\s*k\.?\s*s\.?\s*\)", re.I), ", kuddise sirruh,"),
    (re.compile(r"\(\s*c\.?\s*c\.?\s*\)", re.I), ", celle celaluhu,"),
    (re.compile(r"\bc\.c\.?", re.I), ", celle celaluhu,"),
    (re.compile(r"\bHz\.\s*", re.I), "Hazreti "),
    (re.compile(r"\bProf\.\s*", re.I), "Profesör "),
    (re.compile(r"\bDr\.\s*", re.I), "Doktor "),
    (re.compile(r"\bM\.Ö\.?\s*", re.I), "milattan önce "),
    (re.compile(r"\bM\.S\.?\s*", re.I), "milattan sonra "),
    (re.compile(r"\bH\.\s*(\d+)", re.I), r"Hicri \1"),
    (re.compile(r"\bM\.\s*(\d+)", re.I), r"Miladi \1"),
    (re.compile(r"\bvb\.?", re.I), "ve benzeri"),
    (re.compile(r"\bvs\.?", re.I), "vesaire"),
    (re.compile(r"\börn\.?", re.I), "örneğin"),
    (re.compile(r"\bbkz\.?", re.I), "bakınız"),
    (re.compile(r"\bmd\.", re.I), "madde"),
    (re.compile(r"\bno\.", re.I), "numara"),
    (re.compile(r"\byy\.?", re.I), "yüzyıl"),
    (re.compile(r"\bdk\b", re.I), "dakika"),
    (re.compile(r"\bsn\b", re.I), "saniye"),
]

# İslami özel isimler ve telaffuz incelikleri (Türkçe ince kâ/gâ/lâ korunur!)
_TURKISH_PHONETIC_RULES: list[tuple[re.Pattern[str], str]] = [
    # İki isim arası "b." -> "bin" (Ömer b. Hattab -> Ömer bin Hattab)
    (re.compile(r"(?<=[A-ZÇĞİÖŞÜa-zçğıöşüâîû])\s+b\.\s+(?=[A-ZÇĞİÖŞÜÂÎÛ])"), " bin "),
    # "İbn Abbas" -> konuşma Türkçesinde akıcı "İbni Abbas"
    (re.compile(r"\bİbn\s+(?=[A-ZÇĞİÖŞÜÂÎÛ])"), "İbni "),
    # Özel telaffuz düzeltmeleri (modelin yabancı/yanlış okumasını önler; ünlü uyumu korunur!)
    (re.compile(r"\bKur'([aâ])n", re.I), "Kuran"),
    (re.compile(r"\bRabb'([iıeua])"), r"Rabb\1"),
    (re.compile(r"\bYa'k[uû]b\b"), "Yakub"),
    (re.compile(r"\bEyy[uû]b"), "Eyyub"),
    (re.compile(r"\bBuh[aâ]r[iî]"), "Buhari"),
    (re.compile(r"\bSah[iî]h"), "Sahih"),
    (re.compile(r"\br[aâ]v[iî]", re.I), "ravi"),
    (re.compile(r"\bR[aâ]v[iî]"), "Ravi"),
    (re.compile(r"\bRes[uû]lullah"), "Resulullah"),
    (re.compile(r"\bRes[uû]l"), "Resul"),
    (re.compile(r"\bEb[uû]\b"), "Ebu"),
    (re.compile(r"\bEnbiy[aâ]\b"), "Enbiya"),
    (re.compile(r"\bsek[iî]net", re.I), "sekinet"),
    (re.compile(r"\b[aâ]lim", re.I), "alim"),
    (re.compile(r"\b[aâ]yet", re.I), "ayet"),
    (re.compile(r"\bs[uû]re", re.I), "sure"),
    (re.compile(r"\bh[aâ]lde\b", re.I), "halde"),
    (re.compile(r"\bh[aâ]ller"), "haller"),
    (re.compile(r"\bh[aâ]li\b", re.I), "hali"),
    (re.compile(r"\bAbb[aâ]s"), "Abbas"),
    (re.compile(r"\bHatt[aâ]b"), "Hattab"),
    (re.compile(r"\bF[aâ]t[ıi]ma"), "Fatıma"),
    (re.compile(r"\b[AÂ]i[şs]e"), "Aişe"),
    (re.compile(r"\bM[uû]s[aâ]\b"), "Musa"),
    (re.compile(r"\b[İÎ]s[aâ]\b"), "İsa"),
    (re.compile(r"\bD[aâ]v[uû]d"), "Davud"),
    (re.compile(r"\bS[uü]leym[aâ]n"), "Süleyman"),
    (re.compile(r"\bMu[aâ]z\b"), "Muaz"),
    (re.compile(r"\bC[aâ]bir\b"), "Cabir"),
    (re.compile(r"\bMevl[aâ]n[aâ]"), "Mevlana"),
    (re.compile(r"\bSelm[aâ]n-ı\s+F[aâ]ris[iî]"), "Selmanı Farisi"),
    (re.compile(r"\bMescid-i\s+Nebev[iî]"), "Mescidi Nebevi"),
    (re.compile(r"\bBeyt[uü]lm[aâ]l"), "Beytülmal"),
    (re.compile(r"\bMi'r[aâ]c"), "Miraç"),
    (re.compile(r"\bD[aâ]r[uü]lerkam"), "Darülerkam"),
    (re.compile(r"\bHicr[iî]\b"), "Hicri"),
    (re.compile(r"\bK[aâ]be"), "Kabe"),
    (re.compile(r"\bK[uû]fe"), "Kufe"),
    (re.compile(r"\bS[iî]n[aâ]\b"), "Sina"),
    (re.compile(r"\bHald[uû]n\b"), "Haldun"),
    (re.compile(r"\bNevev[iî]\b"), "Nevevi"),
    (re.compile(r"\bGazz[aâ]l[iî]\b"), "Gazzali"),
    (re.compile(r"\bGaz[aâ]l[iî]\b"), "Gazali"),
    (re.compile(r"\bHan[iî]fe\b"), "Hanife"),
    (re.compile(r"\bŞ[aâ]fi[iî]\b"), "Şafii"),
    (re.compile(r"\bM[aâ]lik\b"), "Malik"),
    (re.compile(r"\bHanbel\b"), "Hanbel"),
    (re.compile(r"\bTirmiz[iî]\b"), "Tirmizi"),
    (re.compile(r"\bNes[aâ][iî]\b"), "Nesai"),
    (re.compile(r"\bD[uû]h[aâ]\b"), "Duha"),
    (re.compile(r"\b[İI]hl[aâ]s\b"), "İhlas"),
    (re.compile(r"\bRef[iî]k-i\s+A'l[aâ]"), "Refiki Ala"),
    # Kalan î ve û harflerini akıcı Türkçe i/u'ya çevir (ince kâ/gâ/lâ korunur!)
    (re.compile(r"î"), "i"),
    (re.compile(r"Î"), "İ"),
    (re.compile(r"û"), "u"),
    (re.compile(r"Û"), "U"),
    # Yalnızca k/g/l dışındaki harflerden sonra gelen â -> a
    (re.compile(r"(?<![kKgGlL])â"), "a"),
    (re.compile(r"Â"), "A"),
]


def _normalize_parentheticals(text: str) -> str:
    """Parantez içi ayet referanslarını, yaşam yıllarını ve açıklamaları doğal konuşmaya çevirir."""
    # 1) Ayet aralığı: (Alak, 96:1–5) -> ", Alak suresi, birden beşe kadar olan ayetler."
    def _surah_range(m: re.Match[str]) -> str:
        surah = m.group(1).strip()
        a1 = int(m.group(2))
        a2 = int(m.group(3))
        return f", {surah} suresi, {_int_to_turkish_words(a1)} ila {_int_to_turkish_words(a2)}. ayetler,"

    text = re.sub(
        r"\(\s*([A-ZÇĞİÖŞÜÂÎÛa-zçğıöşüâîû'\-\s]{2,24}),\s*(?:\d{1,3}:)?(\d{1,3})\s*[–\-]\s*(\d{1,3})\s*\)",
        _surah_range,
        text,
    )

    # 2) Tek ayet: (Enbiyâ, 83) veya (Enbiyâ, 21:83) -> ", Enbiya suresi, seksen üçüncü ayet,"
    def _surah_single(m: re.Match[str]) -> str:
        surah = m.group(1).strip()
        ayah = int(m.group(2))
        return f", {surah} suresi, {_int_to_turkish_ordinal(ayah)} ayet,"

    text = re.sub(
        r"\(\s*([A-ZÇĞİÖŞÜÂÎÛa-zçğıöşüâîû'\-\s]{2,24}),\s*(?:\d{1,3}:)?(\d{1,3})\s*\)",
        _surah_single,
        text,
    )

    # 3) Yalnızca sayısal referans: (59:9) veya (3:139-159) -> sessizce çıkar (anlatımı bölmez)
    text = re.sub(r"\(\s*\d{1,3}:\d{1,3}(?:\s*[–\-]\s*\d{1,3})?\s*\)", "", text)

    # 4) Yaşam yılları: (810–870) -> ", sekiz yüz on ile sekiz yüz yetmiş yılları arasında,"
    def _year_span(m: re.Match[str]) -> str:
        y1 = int(m.group(1))
        y2 = int(m.group(2))
        return f", {_int_to_turkish_words(y1)} ile {_int_to_turkish_words(y2)} yılları arasında,"

    text = re.sub(r"\(\s*(\d{3,4})\s*[–\-]\s*(\d{3,4})\s*\)", _year_span, text)

    # 5) Kısa Türkçe açıklayıcı parantezler: "huzur (sekînet) indirdi" -> "huzur, yani sekinet indirdi"
    def _short_gloss(m: re.Match[str]) -> str:
        inner = m.group(1).strip().strip("'\"")
        if not inner:
            return ""
        # Tek kelimelik eş anlamlı açıklama ise (ör. sekînet) "yani" ile akıcı bağla
        if " " not in inner and inner[0].islower():
            return f", yani {inner} "
        return f", {inner},"

    text = re.sub(r"\(([^()]{1,42})\)", _short_gloss, text)
    return text


def normalize_turkish_text(raw: str) -> str:
    """Arapça blokları temizler; Türkçe vurgu, durak, kısaltma ve telaffuza tam hazırlar."""
    text = _ARABIC_BLOCK_RE.sub(" ", raw or "")
    text = (
        text.replace("“", '"')
        .replace("”", '"')
        .replace("’", "'")
        .replace("—", ", ")
        .replace("–", " - ")
        .replace("·", ", ")
        .replace("•", ", ")
    )

    # 1) Dini kısaltmalar önce çözülsün (parantez kuralından önce!)
    for pattern, repl in _ABBREV_RULES:
        text = pattern.sub(repl, text)

    # 2) Kalan parantez içi ayet/yıl/açıklamalar doğal akışa çevrilsin
    text = _normalize_parentheticals(text)

    # 3) Konuşma tırnaklarını yumuşak virgül vurgusuna çevir (Allah'ın / Buhari'nin kesmeleri %100 korunur!)
    text = re.sub(r"(^|[\s,:;(])'(?=[A-ZÇĞİÖŞÜÂÎÛa-zçğıöşü])", r"\1, ", text)
    text = re.sub(r"'(?=[\s,.;:!?)]|$)", ", ", text)
    text = text.replace('"', "")

    # 4) İslami özel isim & Türkçe fonetik düzeltmeler
    for pattern, repl in _TURKISH_PHONETIC_RULES:
        text = pattern.sub(repl, text)

    # 5) Romen sıra sayıları (II. Murad -> ikinci Murad, XVI. yüzyıl -> on altıncı yüzyıl)
    def _roman_repl(m: re.Match[str]) -> str:
        return _ROMAN_ORDINALS.get(m.group(1), m.group(0))

    text = re.sub(
        r"\b(XXI|XX|XIX|XVIII|XVII|XVI|XV|XIV|XIII|XII|XI|X|IX|VIII|VII|VI|V|IV|III|II|I)\.(?=\s+[A-ZÇĞİÖŞÜa-zçğıöşü])",
        _roman_repl,
        text,
    )

    # 6) Yüzde ifadeleri (%25 -> yüzde yirmi beş)
    text = re.sub(
        r"%\s*(\d{1,3})\b",
        lambda m: f"yüzde {_int_to_turkish_words(int(m.group(1)))}",
        text,
    )

    # 7) Türkçe sıra sayıları (36. ayet -> otuz altıncı ayet; sahte cümle sonu engellenir!)
    text = re.sub(
        r"\b(\d{1,3})\.(?=\s+[a-zçğıöşüA-ZÇĞİÖŞÜ])",
        lambda m: _int_to_turkish_ordinal(int(m.group(1))),
        text,
    )

    # 8) Normal sayılar + ekler (1056'da -> bin elli altı'da -> bin elli altıda)
    def _num_repl(m: re.Match[str]) -> str:
        val = int(m.group(1))
        suffix = m.group(2) or ""
        word = _int_to_turkish_words(val) if val <= 9999 else m.group(1)
        return f"{word}{suffix}"

    text = re.sub(r"\b(\d{1,4})(?:'([a-zçğıöşü]{1,4}))?\b", _num_repl, text)

    # 9) Noktalama ve durak temizliği (doğal Türkçe ritmi)
    text = re.sub(r"\(\s*\)", " ", text)
    text = re.sub(r";\s*", ", ", text)
    text = re.sub(r",\s*,+", ", ", text)
    text = re.sub(r",\s*([.!?])", r"\1", text)
    text = re.sub(r"([.!?])\s*,", r"\1 ", text)
    text = re.sub(r":\s*,", ": ", text)
    text = re.sub(r"\s+([,.;:!?])", r"\1", text)
    text = re.sub(r"([,.:!?])([^\s])", r"\1 \2", text)
    text = re.sub(r"\s{2,}", " ", text).strip()
    return text


def _ensure_terminal_punct(sentence: str) -> str:
    s = sentence.strip().rstrip(",;:")
    if not s:
        return ""
    if s[-1] not in ".!?":
        s += "."
    return s


def split_paragraph_into_segments(
    paragraph: str,
    *,
    max_chars: int = 165,
    clause_pause_ms: int = 150,
    sentence_pause_ms: int = 330,
    paragraph_pause_ms: int = 540,
) -> list[NarrationSegment]:
    """Paragrafı doğal Türkçe cümle/anlam duraklarına böler (EOS kayması ve nefes artifaktı önlenir)."""
    norm = normalize_turkish_text(paragraph)
    if not norm:
        return []

    # "? diye" veya "! dedi" gibi alıntı içi ünlem/soru sonlarından bölme!
    raw_sentences = [
        s.strip()
        for s in re.split(r"(?<=[.!?])\s+(?=[A-ZÇĞİÖŞÜ])", norm)
        if s.strip()
    ]
    pieces: list[tuple[str, bool]] = []  # (metin, tam_cumle_sonu_mu)

    for sent in raw_sentences:
        sent = _ensure_terminal_punct(sent)
        if len(sent) <= max_chars:
            pieces.append((sent, True))
            continue

        # Uzun cümleyi önce iki nokta / virgül sınırından dengeli böl
        clauses = [c.strip() for c in re.split(r"(?<=[:,])\s+", sent) if c.strip()]
        buf = ""
        sub_pieces: list[str] = []
        for cl in clauses:
            cand = f"{buf} {cl}".strip() if buf else cl
            if len(cand) <= max_chars:
                buf = cand
            else:
                if buf:
                    sub_pieces.append(buf)
                    buf = cl
                else:
                    cur = ""
                    for w in cl.split():
                        cand_w = f"{cur} {w}".strip()
                        if len(cand_w) > max_chars and cur:
                            sub_pieces.append(cur)
                            cur = w
                        else:
                            cur = cand_w
                    if cur:
                        buf = cur
        if buf:
            sub_pieces.append(buf)
        for sp_idx, sp in enumerate(sub_pieces):
            pieces.append((sp, sp_idx == len(sub_pieces) - 1))

    # Çok kısa parçacıkları (< 30 karakter) komşusuyla birleştir
    merged: list[tuple[str, bool]] = []
    for p_text, is_sent_end in pieces:
        if (
            merged
            and len(p_text) < 30
            and len(merged[-1][0]) + 1 + len(p_text) <= max_chars + 30
        ):
            merged[-1] = (f"{merged[-1][0]} {p_text}", is_sent_end)
        else:
            merged.append((p_text, is_sent_end))

    out: list[NarrationSegment] = []
    for idx, (p_text, is_sent_end) in enumerate(merged):
        is_last = idx == len(merged) - 1
        if is_last:
            pause = paragraph_pause_ms
        elif is_sent_end:
            pause = sentence_pause_ms
        else:
            pause = clause_pause_ms
        out.append(NarrationSegment(text=p_text, pause_after_ms=pause))
    return out


def build_story_segments(
    title: str,
    body: str,
    *,
    closing_heading: str = "",
    closing_items: list[str] | None = None,
) -> tuple[NarrationSegment, ...]:
    """Başlık -> paragraflar -> kapanış/hisseler için radyo spikeri ritminde segment listesi üretir."""
    segments: list[NarrationSegment] = []

    norm_title = normalize_turkish_text(title)
    if norm_title:
        segments.append(NarrationSegment(_ensure_terminal_punct(norm_title), pause_after_ms=650))

    paragraphs = [p.strip() for p in re.split(r"\n\s*\n", body or "") if p.strip()]
    for p_idx, para in enumerate(paragraphs):
        is_last_para = p_idx == len(paragraphs) - 1
        para_pause = 640 if (is_last_para and closing_items) else 540
        segments.extend(
            split_paragraph_into_segments(
                para,
                max_chars=165,
                sentence_pause_ms=330,
                paragraph_pause_ms=para_pause,
            )
        )

    clean_closing = [c.strip() for c in (closing_items or []) if c and c.strip()]
    if clean_closing:
        if closing_heading:
            h_norm = normalize_turkish_text(closing_heading)
            if h_norm:
                segments.append(
                    NarrationSegment(_ensure_terminal_punct(h_norm), pause_after_ms=480)
                )
        for c_idx, c_item in enumerate(clean_closing):
            is_last = c_idx == len(clean_closing) - 1
            segments.extend(
                split_paragraph_into_segments(
                    c_item,
                    max_chars=165,
                    sentence_pause_ms=330,
                    paragraph_pause_ms=240 if is_last else 430,
                )
            )
    elif segments:
        segments[-1] = NarrationSegment(segments[-1].text, pause_after_ms=240)

    return tuple(segments)


# ---------------------------------------------------------------------------
# 2) İzinli Türkçe JSON Kaynaklarını Tarama (Kur'an & Namaz Hariç)
# ---------------------------------------------------------------------------
def _pick_tr(val: Any) -> str:
    if isinstance(val, str):
        return val.strip()
    if isinstance(val, dict):
        tr = val.get("tr")
        if isinstance(tr, str):
            return tr.strip()
    return ""


def _safe_id(raw_id: str) -> str:
    cleaned = re.sub(r"[^a-zA-Z0-9_\-]+", "_", raw_id.strip()).strip("_").lower()
    return cleaned or "item"


def collect_narration_items(root: Path = PROJECT_ROOT) -> list[NarrationItem]:
    items: list[NarrationItem] = []

    # 1) Kıssalar Arşivi
    kissalar_path = root / "assets" / "data" / "kissalar.json"
    if kissalar_path.exists():
        data = json.loads(kissalar_path.read_text(encoding="utf-8"))
        for row in data.get("stories", []):
            if not isinstance(row, dict):
                continue
            iid = _safe_id(str(row.get("id", "")))
            title = _pick_tr(row.get("title"))
            body = _pick_tr(row.get("body"))
            hisseler = [str(h).strip() for h in (row.get("hisseler") or []) if str(h).strip()]
            segs = build_story_segments(
                title,
                body,
                closing_heading="Bu kıssadan hisseler" if hisseler else "",
                closing_items=hisseler,
            )
            if segs and len(" ".join(s.text for s in segs)) >= 20:
                items.append(NarrationItem(iid, "kissalar", title, segs, str(kissalar_path)))

    # 2) Minik Çınarlar Masalları
    minik_path = root / "assets" / "data" / "games" / "minik_masallar.json"
    if minik_path.exists():
        data = json.loads(minik_path.read_text(encoding="utf-8"))
        for row in data.get("stories", []):
            if not isinstance(row, dict):
                continue
            iid = _safe_id(str(row.get("id", "")))
            title = _pick_tr(row.get("title"))
            story = _pick_tr(row.get("story_text"))
            moral = _pick_tr(row.get("moral"))
            segs = build_story_segments(
                title,
                story,
                closing_heading="Bu masaldan öğrendiğimiz" if moral else "",
                closing_items=[moral] if moral else None,
            )
            if segs and len(" ".join(s.text for s in segs)) >= 20:
                items.append(NarrationItem(iid, "minik_masallar", title, segs, str(minik_path)))

    # 3) İlim Kütüphanesi modülleri (zammi_sureler.json ve hariç listesi KESİN DIŞARIDA!)
    library_dir = root / "assets" / "data" / "library"
    article_modules = [
        ("siyer.json", "siyer"),
        ("hadis_40.json", "hadis_40"),
        ("sahabe_alimler.json", "sahabe_alimler"),
        ("tarihte_bugun.json", "tarihte_bugun"),
    ]
    for fname, category in article_modules:
        if fname in EXCLUDED_FILENAMES:
            continue
        p = library_dir / fname
        if not p.exists():
            continue
        data = json.loads(p.read_text(encoding="utf-8"))
        for row in data.get("items", []):
            if not isinstance(row, dict):
                continue
            iid = _safe_id(str(row.get("id", "")))
            title = _pick_tr(row.get("title"))
            body = _pick_tr(row.get("body"))
            commentary = _pick_tr(row.get("commentary"))
            full_body = f"{body}\n\n{commentary}".strip() if commentary else body
            segs = build_story_segments(title, full_body)
            if segs and len(" ".join(s.text for s in segs)) >= 20:
                items.append(NarrationItem(iid, category, title, segs, str(p)))

    # 4) Telifsiz Klasik Kitaplar (bölüm bazlı)
    books_path = library_dir / "klasik_kitaplar.json"
    if books_path.exists():
        data = json.loads(books_path.read_text(encoding="utf-8"))
        for book in data.get("books", []):
            if not isinstance(book, dict):
                continue
            book_title = _pick_tr(book.get("title"))
            for ch in book.get("chapters", []):
                if not isinstance(ch, dict):
                    continue
                cid = _safe_id(str(ch.get("id", "")))
                ch_title = _pick_tr(ch.get("title"))
                ch_body = _pick_tr(ch.get("body"))
                segs = build_story_segments(f"{book_title}, {ch_title}", ch_body)
                if segs and len(" ".join(s.text for s in segs)) >= 20:
                    items.append(
                        NarrationItem(
                            cid,
                            "klasik_kitaplar",
                            f"{book_title} — {ch_title}",
                            segs,
                            str(books_path),
                        )
                    )

    return items


# ---------------------------------------------------------------------------
# 3) Nefes / İç Çekme Kuyruğu Temizleyici (Whisper Kelime Kilidi + Spektral Yedek)
# ---------------------------------------------------------------------------
def _apply_cosine_fades(arr: Any, sr: int, fade_in_ms: float = 14.0, fade_out_ms: float = 48.0) -> Any:
    import numpy as np  # type: ignore

    out = arr.astype(np.float32, copy=True)
    n = len(out)
    if n == 0:
        return out
    fi = min(n // 4, int(sr * fade_in_ms / 1000.0))
    fo = min(n // 3, int(sr * fade_out_ms / 1000.0))
    if fi > 1:
        ramp_in = 0.5 * (1.0 - np.cos(np.linspace(0.0, np.pi, fi, dtype=np.float32)))
        out[:fi] *= ramp_in
    if fo > 1:
        ramp_out = 0.5 * (1.0 + np.cos(np.linspace(0.0, np.pi, fo, dtype=np.float32)))
        out[-fo:] *= ramp_out
    return out


def _trim_spectral_fallback(arr: Any, sr: int) -> Any:
    """Whisper yoksa yalnızca konuşma enerjisi (140-3200Hz) + düşük ZCR ile kuyruk nefesini budar."""
    import numpy as np  # type: ignore

    n = len(arr)
    win = max(1, int(sr * 0.02))  # 20ms
    hop = max(1, int(sr * 0.01))  # 10ms
    if n < win * 3:
        return _apply_cosine_fades(arr, sr)

    voiced_flags: list[bool] = []
    peak_rms = float(np.sqrt(np.mean(arr**2)) + 1e-8)
    rms_thresh = max(0.012, peak_rms * 0.16)

    for start in range(0, n - win + 1, hop):
        frame = arr[start : start + win]
        rms = float(np.sqrt(np.mean(frame**2)))
        zcr = float(np.mean(frame[:-1] * frame[1:] < 0))
        # Konuşma: yeterli enerji + nefes/hışırtı gibi yüksek gürültülü olmayan ZCR (< 0.28)
        is_speech = rms > rms_thresh and zcr < 0.28
        voiced_flags.append(is_speech)

    speech_indices = [i for i, v in enumerate(voiced_flags) if v]
    if not speech_indices:
        return _apply_cosine_fades(arr, sr)

    first_s = max(0, speech_indices[0] * hop - int(sr * 0.055))
    last_s = min(n, speech_indices[-1] * hop + win + int(sr * 0.16))
    return _apply_cosine_fades(arr[first_s:last_s], sr)


def _tr_fold(text: str) -> str:
    return (
        text.replace("İ", "i")
        .replace("I", "ı")
        .lower()
        .replace("â", "a")
        .replace("î", "i")
        .replace("û", "u")
    )


def _trim_chunk_clean(
    wav_tensor: Any,
    sr: int,
    expected_text: str,
    whisper_model: Any | None,
) -> tuple[Any, float, bool]:
    """
    Her parça sonundaki nefes/iç çekme/hışırtı kuyruğunu keser ve son kelimenin
    gerçekten okunduğunu doğrular.
    Dönüş: (temiz float32 numpy dizisi, kelime kapsama skoru 0.0..1.0, son_kelime_tam_mi)
    """
    import numpy as np  # type: ignore

    arr = wav_tensor.detach().cpu().float().numpy()
    if arr.ndim > 1:
        arr = arr.mean(axis=0)
    arr = np.clip(arr, -1.0, 1.0)

    if whisper_model is None:
        return _trim_spectral_fallback(arr, sr), 1.0, True

    if sr != 16000:
        n16 = max(1, int(round(len(arr) * 16000.0 / sr)))
        x_old = np.linspace(0.0, 1.0, len(arr), dtype=np.float32)
        x_new = np.linspace(0.0, 1.0, n16, dtype=np.float32)
        arr16 = np.interp(x_new, x_old, arr).astype(np.float32)
    else:
        arr16 = arr.astype(np.float32, copy=False)

    try:
        segs_iter, _ = whisper_model.transcribe(
            arr16,
            language="tr",
            word_timestamps=True,
            vad_filter=False,
            beam_size=1,
            initial_prompt=expected_text,
        )
        words = []
        for seg in segs_iter:
            for w in seg.words or []:
                token = (w.word or "").strip()
                if token and re.search(r"[A-Za-zÇĞİÖŞÜçğıöşü]", token):
                    words.append(w)

        if not words:
            return _trim_spectral_fallback(arr, sr), 0.0, False

        exp_tokens = re.findall(r"[a-zçğıöşü]+", _tr_fold(expected_text))
        got_tokens = [
            re.sub(r"[^a-zçğıöşü]", "", _tr_fold(w.word or "")) for w in words
        ]
        got_tokens = [t for t in got_tokens if t]
        coverage = len(got_tokens) / max(1, len(exp_tokens))

        # Son beklenen kelimenin kökünün (ilk 4 harf) son 2 tanınan kelimede yer alıp almadığını doğrula
        end_ok = True
        if exp_tokens and got_tokens:
            exp_last = exp_tokens[-1]
            stem = exp_last[: min(4, len(exp_last))]
            tail_joined = " ".join(got_tokens[-3:])
            end_ok = stem in tail_joined

        # İlk gerçek kelimeden 55ms önce başla, son gerçek kelimeden 165ms sonra bitir
        # (s, ş, ç, f, h, t, k, p ünsüzleri %100 korunur; 165ms sonrası nefes/iç çekme tamamen atılır!)
        first_t = max(0.0, float(words[0].start) - 0.055)
        last_t = min(len(arr) / float(sr), float(words[-1].end) + 0.165)
        if last_t <= first_t + 0.12:
            return _trim_spectral_fallback(arr, sr), coverage, False

        s0 = int(first_t * sr)
        s1 = int(last_t * sr)
        return _apply_cosine_fades(arr[s0:s1], sr), coverage, end_ok
    except Exception as exc:
        print(f"    [WHISPER-WARN] {exc}", flush=True)
        return _trim_spectral_fallback(arr, sr), 0.5, False


# ---------------------------------------------------------------------------
# 4) FFmpeg Stüdyo Master (Mono 48 kHz, -16 LUFS, 48 kbps Opus .ogg)
# ---------------------------------------------------------------------------
def _save_mono_wav_stdlib(arr_float: Any, sample_rate: int, out_wav: Path) -> None:
    """Harici torchaudio/torchcodec backend hatası olmadan 16-bit mono PCM WAV yazar."""
    import numpy as np  # type: ignore

    arr = np.clip(arr_float, -1.0, 1.0)
    pcm16 = (arr * 32767.0).astype("<i2")
    with wave.open(str(out_wav), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(int(sample_rate))
        wf.writeframes(pcm16.tobytes())


def encode_opus_ogg(raw_wav: Path, out_ogg: Path) -> None:
    out_ogg.parent.mkdir(parents=True, exist_ok=True)
    cmd = [
        "ffmpeg",
        "-y",
        "-hide_banner",
        "-loglevel",
        "error",
        "-i",
        str(raw_wav),
        "-af",
        "highpass=f=75,loudnorm=I=-16:TP=-1.5:LRA=11",
        "-ac",
        "1",
        "-ar",
        "48000",
        "-c:a",
        "libopus",
        "-b:a",
        "48k",
        "-vbr",
        "on",
        "-application",
        "voip",
        str(out_ogg),
    ]
    subprocess.run(cmd, check=True)


def probe_duration_seconds(audio_file: Path) -> float:
    try:
        res = subprocess.run(
            [
                "ffprobe",
                "-v",
                "error",
                "-show_entries",
                "format=duration",
                "-of",
                "default=noprint_wrappers=1:nokey=1",
                str(audio_file),
            ],
            capture_output=True,
            text=True,
            check=True,
        )
        return round(float(res.stdout.strip()), 2)
    except Exception:
        return 0.0


def file_sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for block in iter(lambda: f.read(65536), b""):
            h.update(block)
    return h.hexdigest()


def rebuild_manifest(output_root: Path, base_url: str) -> Path:
    """`docs/audio/tr/` altındaki mevcut tüm `.ogg` dosyalarından manifest üretir."""
    output_root.mkdir(parents=True, exist_ok=True)
    manifest_items: dict[str, dict[str, Any]] = {}
    clean_base = base_url.rstrip("/")

    for ogg_path in sorted(output_root.rglob("*.ogg")):
        rel = ogg_path.relative_to(output_root).as_posix()
        parts = rel.split("/")
        if len(parts) < 2:
            continue
        category = parts[0]
        item_id = ogg_path.stem
        size_bytes = ogg_path.stat().st_size
        if size_bytes < 512:
            continue
        duration_sec = probe_duration_seconds(ogg_path)
        manifest_items[item_id] = {
            "id": item_id,
            "category": category,
            "path": rel,
            "url": f"{clean_base}/{rel}",
            "duration_sec": duration_sec,
            "size_bytes": size_bytes,
            "sha256": file_sha256(ogg_path),
        }

    manifest = {
        "schema_version": 1,
        "language": "tr",
        "format": "ogg/opus",
        "sample_rate_hz": 48000,
        "bitrate_kbps": 48,
        "loudness_lufs": -16,
        "base_url": clean_base,
        "updated_at": datetime.now(timezone.utc).isoformat(),
        "total_items": len(manifest_items),
        "items": manifest_items,
    }
    manifest_path = output_root / "audio_manifest.json"
    manifest_path.write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    return manifest_path


# ---------------------------------------------------------------------------
# 5) Chatterbox Multilingual Sentez Motoru (MIT Lisansı)
# ---------------------------------------------------------------------------
def _load_whisper_trimmer() -> Any | None:
    """cuDNN sürüm çakışması yaşamamak için CPU int8 faster-whisper yükler (~0.15 sn/parça)."""
    try:
        from faster_whisper import WhisperModel  # type: ignore

        print("[WHISPER] Nefes/kelime kilidi yukleniyor (base, cpu, int8)...", flush=True)
        return WhisperModel("base", device="cpu", compute_type="int8")
    except Exception as exc:
        print(f"[WHISPER] Yok ({exc}) -> spektral nefes temizleyici kullanilacak.", flush=True)
        return None


def _synthesize_single_phrase(
    text: str,
    *,
    model: Any,
    sr: int,
    gen_params: Any,
    reference_wav: Path,
    resolved_device: str,
    exaggeration: float,
    cfg_weight: float,
    temperature: float,
    repetition_penalty: float,
    whisper_model: Any | None,
    base_seed: int,
    label: str,
    max_retries: int = 3,
    allow_split: bool = True,
) -> Any:
    """Tek cümleyi %100 kelime bütünlüğüyle sentezler; erken EOS kesilmesi olursa yeniden dener / virgülden böler."""
    import numpy as np  # type: ignore
    import torch  # type: ignore

    best_arr = None
    best_score = -1.0

    for take in range(max_retries):
        seed = base_seed + take * 1009
        torch.manual_seed(seed)
        if resolved_device == "cuda" and torch.cuda.is_available():
            torch.cuda.manual_seed_all(seed)

        # Yeniden denemelerde sıcaklığı hafifçe yükselt ki ardışık sessizlik tokeni erken EOS tetiklemesin
        cur_temp = min(0.95, temperature + take * 0.06)
        kwargs: dict[str, Any] = {
            "language_id": "tr",
            "audio_prompt_path": str(reference_wav),
            "exaggeration": exaggeration,
            "cfg_weight": cfg_weight,
        }
        if "temperature" in gen_params:
            kwargs["temperature"] = cur_temp
        if "repetition_penalty" in gen_params:
            kwargs["repetition_penalty"] = repetition_penalty

        wav = model.generate(text, **kwargs)
        clean_arr, cov, end_ok = _trim_chunk_clean(wav, sr, text, whisper_model)

        expected_max_sec = max(5.5, len(text) / 5.5)
        dur_sec = len(clean_arr) / float(sr)
        is_complete = (0.82 <= cov <= 1.35) and end_ok and (dur_sec <= expected_max_sec)

        score = (1.0 if end_ok else 0.0) + min(cov, 1.0) - max(0.0, cov - 1.25)
        if score > best_score:
            best_score = score
            best_arr = clean_arr

        if is_complete:
            return clean_arr

        print(
            f"    [RETRY {take + 1}/{max_retries}] {label} "
            f"(cov={cov:.2f}, end_ok={end_ok}, dur={dur_sec:.1f}s)",
            flush=True,
        )

    # 3 denemede hâlâ erken EOS olduysa cümleyi doğal virgül/iki noktadan ikiye bölüp birleştir
    if allow_split and ("," in text or ":" in text) and len(text) >= 48:
        mid = len(text) // 2
        split_positions = [m.start() for m in re.finditer(r"[,:]\s+", text)]
        valid = [pos for pos in split_positions if 16 <= pos <= len(text) - 16]
        if valid:
            best_pos = min(valid, key=lambda p: abs(p - mid))
            left = text[: best_pos + 1].strip()
            right = text[best_pos + 1 :].strip()
            print(f"    [SPLIT] {label} -> '{left[:32]}...' | '{right[:32]}...'", flush=True)
            a_left = _synthesize_single_phrase(
                left,
                model=model,
                sr=sr,
                gen_params=gen_params,
                reference_wav=reference_wav,
                resolved_device=resolved_device,
                exaggeration=exaggeration,
                cfg_weight=cfg_weight,
                temperature=temperature,
                repetition_penalty=repetition_penalty,
                whisper_model=whisper_model,
                base_seed=base_seed + 7771,
                label=f"{label}a",
                max_retries=2,
                allow_split=False,
            )
            a_right = _synthesize_single_phrase(
                right,
                model=model,
                sr=sr,
                gen_params=gen_params,
                reference_wav=reference_wav,
                resolved_device=resolved_device,
                exaggeration=exaggeration,
                cfg_weight=cfg_weight,
                temperature=temperature,
                repetition_penalty=repetition_penalty,
                whisper_model=whisper_model,
                base_seed=base_seed + 8887,
                label=f"{label}b",
                max_retries=2,
                allow_split=False,
            )
            gap = np.zeros(int(sr * 0.14), dtype=np.float32)
            return np.concatenate([a_left, gap, a_right], axis=0)

    assert best_arr is not None
    return best_arr


def synthesize_with_chatterbox(
    items: list[NarrationItem],
    reference_wav: Path,
    output_root: Path,
    device: str,
    exaggeration: float,
    cfg_weight: float,
    temperature: float,
    repetition_penalty: float,
    overwrite: bool,
    base_url: str = GITHUB_PAGES_AUDIO_BASE,
) -> tuple[int, int]:
    if not reference_wav.exists():
        raise FileNotFoundError(
            f"Referans ses dosyası bulunamadı: {reference_wav}\n"
            "Sessiz ortamda 15–18 sn sakin Türkçe okuma kaydınızı "
            "assets/raw_imports/referans_sesim.wav olarak kaydedin."
        )

    try:
        import numpy as np  # type: ignore
        import torch  # type: ignore
        from chatterbox.mtl_tts import ChatterboxMultilingualTTS  # type: ignore
    except ImportError as exc:
        raise RuntimeError(
            "Chatterbox Multilingual kurulu değil. Kurulum komutu:\n"
            "  pip install chatterbox-tts torch torchaudio\n"
            f"(Detay: {exc})"
        ) from exc

    resolved_device = (
        ("cuda" if torch.cuda.is_available() else "cpu") if device == "auto" else device
    )
    print(f"[MODEL] ChatterboxMultilingualTTS yükleniyor (device={resolved_device})...", flush=True)
    model = ChatterboxMultilingualTTS.from_pretrained(device=resolved_device)
    sr = int(getattr(model, "sr", 24000))
    gen_params = inspect.signature(model.generate).parameters

    whisper_model = _load_whisper_trimmer()

    produced = 0
    skipped = 0

    for idx, item in enumerate(items, start=1):
        out_ogg = output_root / item.category / f"{item.item_id}.ogg"
        if out_ogg.exists() and out_ogg.stat().st_size > 2048 and not overwrite:
            skipped += 1
            continue

        if not item.segments:
            skipped += 1
            continue

        print(
            f"  [{idx}/{len(items)}] {item.category}/{item.item_id} ({len(item.segments)} segment)...",
            flush=True,
        )
        audio_parts: list[Any] = []

        for seg_idx, seg in enumerate(item.segments):
            clean_arr = _synthesize_single_phrase(
                seg.text,
                model=model,
                sr=sr,
                gen_params=gen_params,
                reference_wav=reference_wav,
                resolved_device=resolved_device,
                exaggeration=exaggeration,
                cfg_weight=cfg_weight,
                temperature=temperature,
                repetition_penalty=repetition_penalty,
                whisper_model=whisper_model,
                base_seed=4200 + idx * 97 + seg_idx * 13,
                label=f"{item.item_id}#{seg_idx + 1}",
            )
            audio_parts.append(clean_arr)
            pause_samples = int(sr * (seg.pause_after_ms / 1000.0))
            if pause_samples > 0:
                audio_parts.append(np.zeros(pause_samples, dtype=np.float32))

        full_audio = np.concatenate(audio_parts, axis=0)
        with tempfile.TemporaryDirectory() as tmpdir:
            tmp_wav = Path(tmpdir) / f"{item.item_id}.wav"
            _save_mono_wav_stdlib(full_audio, sr, tmp_wav)
            encode_opus_ogg(tmp_wav, out_ogg)
        produced += 1

        if resolved_device == "cuda" and torch.cuda.is_available():
            torch.cuda.empty_cache()
        if produced % 10 == 0:
            rebuild_manifest(output_root, base_url)
            print(
                f"  [CHECKPOINT] {produced} dosya tamamlandı, audio_manifest.json güncellendi.",
                flush=True,
            )

    return produced, skipped


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Kıssadan Öğren — Chatterbox Multilingual (MIT) Stüdyo Sesli Anlatım Üreticisi"
    )
    parser.add_argument("--reference", type=Path, default=DEFAULT_REFERENCE_WAV)
    parser.add_argument("--output-dir", type=Path, default=DEFAULT_OUTPUT_ROOT)
    parser.add_argument("--base-url", type=str, default=GITHUB_PAGES_AUDIO_BASE)
    parser.add_argument("--category", type=str, default="", help="Yalnızca belirli kategoriyi işle")
    parser.add_argument("--id", type=str, default="", help="Yalnızca belirli ID'yi işle")
    parser.add_argument("--limit", type=int, default=0, help="En fazla N kayıt üret (0 = sınırsız)")
    parser.add_argument("--device", choices=["auto", "cuda", "cpu"], default="auto")
    parser.add_argument("--exaggeration", type=float, default=0.38)
    parser.add_argument("--cfg-weight", type=float, default=0.52)
    parser.add_argument("--temperature", type=float, default=0.80)
    parser.add_argument("--repetition-penalty", type=float, default=2.0)
    parser.add_argument("--overwrite", action="store_true")
    parser.add_argument("--dry-run", action="store_true", help="Ses üretmeden tarama & normalizasyonu doğrula")
    parser.add_argument("--rebuild-manifest", action="store_true", help="Yalnızca audio_manifest.json'u yenile")
    args = parser.parse_args()

    if args.rebuild_manifest:
        mpath = rebuild_manifest(args.output_dir, args.base_url)
        print(f"[OK] Manifest güncellendi -> {mpath}")
        return 0

    all_items = collect_narration_items(PROJECT_ROOT)
    if args.category:
        all_items = [i for i in all_items if i.category == args.category.strip()]
    if args.id:
        all_items = [i for i in all_items if i.item_id == args.id.strip()]
    if args.limit > 0:
        all_items = all_items[: args.limit]

    by_cat: dict[str, int] = {}
    for it in all_items:
        by_cat[it.category] = by_cat.get(it.category, 0) + 1

    print("=== KISSADAN OGREN · KISISEL SESLI ANLATIM v2 (CHATTERBOX + WHISPER KILIDI) ===")
    print(f"Referans ses : {args.reference} ({'MEVCUT' if args.reference.exists() else 'EKSIK'})")
    print(f"Hedef klasor : {args.output_dir}")
    print(f"Toplam kayit : {len(all_items)} -> {by_cat}")

    if args.dry_run:
        arabic_leaks = [i.item_id for i in all_items if _ARABIC_BLOCK_RE.search(i.text)]
        forbidden_files = [
            i.item_id
            for i in all_items
            if "zammi_sureler" in i.source_file or "namaz" in i.source_file
        ]
        if arabic_leaks or forbidden_files:
            print(
                f"HATA: Kırmızı çizgi ihlali! arabic={arabic_leaks}, forbidden={forbidden_files}",
                file=sys.stderr,
            )
            return 1
        for sample in all_items[:5]:
            print(f"\n--- {sample.category}/{sample.item_id} ({len(sample.segments)} segment) ---")
            for idx, seg in enumerate(sample.segments, 1):
                print(f"  [{idx}|+{seg.pause_after_ms}ms] {seg.text}")
        mpath = rebuild_manifest(args.output_dir, args.base_url)
        print(f"\n[DRY-RUN OK] 0 Arapca/Kur'an/Namaz sizintisi · Manifest hazir -> {mpath}")
        return 0

    produced, skipped = synthesize_with_chatterbox(
        items=all_items,
        reference_wav=args.reference,
        output_root=args.output_dir,
        device=args.device,
        exaggeration=args.exaggeration,
        cfg_weight=args.cfg_weight,
        temperature=args.temperature,
        repetition_penalty=args.repetition_penalty,
        overwrite=args.overwrite,
        base_url=args.base_url,
    )
    mpath = rebuild_manifest(args.output_dir, args.base_url)
    print(
        f"\n[TAMAMLANDI] Uretilen: {produced} · Atlanan (mevcut): {skipped} · Manifest: {mpath}",
        flush=True,
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
