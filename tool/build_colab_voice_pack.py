#!/usr/bin/env python3
"""
Kıssadan Öğren — Google Colab T4 GPU Ses Üretim Defteri ve Giriş Paketi Oluşturucu
===================================================================================
Çıktılar (`colab_voice_studio/` — APK dışındadır):
  1. `colab_voice_studio/Kissadan_Ogren_Ses_Uretici_Colab.ipynb`
  2. `colab_voice_studio/colab_input_pack.zip` (yalnızca 7 izinli Türkçe JSON + betik + referans ses)
"""

from __future__ import annotations

import json
from pathlib import Path
import zipfile

PROJECT_ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = PROJECT_ROOT / "colab_voice_studio"

PACK_FILES = [
    "tool/generate_personal_voice_audio.py",
    "assets/raw_imports/referans_sesim.wav",
    "assets/data/kissalar.json",
    "assets/data/games/minik_masallar.json",
    "assets/data/library/siyer.json",
    "assets/data/library/hadis_40.json",
    "assets/data/library/sahabe_alimler.json",
    "assets/data/library/klasik_kitaplar.json",
    "assets/data/library/tarihte_bugun.json",
]


def _md(lines: list[str]) -> dict[str, object]:
    return {
        "cell_type": "markdown",
        "metadata": {},
        "source": [line + "\n" for line in lines[:-1]] + [lines[-1]],
    }


def _code(lines: list[str]) -> dict[str, object]:
    return {
        "cell_type": "code",
        "execution_count": None,
        "metadata": {},
        "outputs": [],
        "source": [line + "\n" for line in lines[:-1]] + [lines[-1]],
    }


def build_notebook() -> dict[str, object]:
    return {
        "nbformat": 4,
        "nbformat_minor": 5,
        "metadata": {
            "colab": {"provenance": [], "gpuType": "T4"},
            "kernelspec": {"name": "python3", "display_name": "Python 3"},
            "language_info": {"name": "python"},
            "accelerator": "GPU",
        },
        "cells": [
            _md([
                "# Kıssadan Öğren — Kişisel Sesli Anlatım Üreticisi (Google Colab T4 GPU)",
                "",
                "Bu defter, **MIT lisanslı Chatterbox Multilingual (`language_id=\"tr\"`)** modeliyle yalnızca 7 Türkçe okuma/anlatım kategorisini (`311 kayıt`) kendi sesinizden üretir:",
                "- **Dahil:** `kissalar`, `minik_masallar`, `siyer`, `hadis_40`, `sahabe_alimler`, `klasik_kitaplar`, `tarihte_bugun`",
                "- **Hariç (Kırmızı Çizgi):** Kur’an-ı Kerim sûreleri, Zamm-ı Sûreler ve Namaz duaları **asla** dahil edilmez.",
                "",
                "> **Başlamadan önce:** Üst menüden **Çalışma Zamanı → Çalışma zamanı türünü değiştir → T4 GPU** seçili olduğundan emin olun.",
            ]),
            _md(["## 1. GPU Kontrolü ve Google Drive Bağlantısı (Kaldığı Yerden Devam)"]),
            _code([
                "import os",
                "import subprocess",
                "from pathlib import Path",
                "",
                "!nvidia-smi --query-gpu=name,memory.total --format=csv,noheader",
                "",
                "# True bırakırsanız üretilen .ogg dosyaları doğrudan Google Drive'a kaydedilir.",
                "# Oturum kopsa bile yeniden çalıştırdığınızda mevcut .ogg dosyaları atlanır.",
                'USE_GOOGLE_DRIVE = True  #@param {type:"boolean"}',
                "",
                'WORK_ROOT = Path("/content/kissadan_work")',
                "WORK_ROOT.mkdir(parents=True, exist_ok=True)",
                "",
                "if USE_GOOGLE_DRIVE:",
                "    from google.colab import drive",
                '    drive.mount("/content/drive")',
                '    OUTPUT_DIR = Path("/content/drive/MyDrive/kissadan_ogren_audio/tr")',
                "else:",
                '    OUTPUT_DIR = WORK_ROOT / "docs/audio/tr"',
                "",
                "OUTPUT_DIR.mkdir(parents=True, exist_ok=True)",
                'print(f"Çıktı klasörü hazır: {OUTPUT_DIR}")',
            ]),
            _md(["## 2. Chatterbox Multilingual ve FFmpeg Kurulumu (~1–2 dk)"]),
            _code([
                "%%bash",
                "set -e",
                "apt-get -qq update && apt-get -qq install -y ffmpeg >/dev/null 2>&1 || true",
                "",
                "# Colab'ın hazır CUDA PyTorch kurulumunu bozmadan chatterbox-tts kur",
                'python3 -c "import torch; print(\'PyTorch:\', torch.__version__, \'CUDA:\', torch.cuda.is_available())"',
                "pip install -q --no-deps chatterbox-tts",
                "pip install -q resemble-perth conformer diffusers==0.29.0 safetensors s3tokenizer transformers==4.46.3 omegaconf librosa soundfile spylls pykakasi",
                'python3 -c "from chatterbox.mtl_tts import ChatterboxMultilingualTTS; print(\'[OK] Chatterbox Multilingual hazır!\')"',
            ]),
            _md([
                "## 3. `colab_input_pack.zip` Dosyasını Yükle ve Doğrula",
                "Bilgisayarınızdaki `D:\\important\\kissadan_ogren\\colab_voice_studio\\colab_input_pack.zip` dosyasını seçin (`~4.5 MB`).",
            ]),
            _code([
                "import zipfile",
                "from google.colab import files",
                "",
                'if not (WORK_ROOT / "tool/generate_personal_voice_audio.py").exists():',
                '    print("Lütfen bilgisayarınızdan colab_input_pack.zip dosyasını seçin...")',
                "    uploaded = files.upload()",
                "    zip_name = next(iter(uploaded.keys()))",
                '    with zipfile.ZipFile(zip_name, "r") as zf:',
                "        zf.extractall(WORK_ROOT)",
                '    print(f"[OK] {zip_name} -> {WORK_ROOT} içine açıldı.")',
                "else:",
                '    print("[OK] Giriş paketi zaten çalışma klasöründe hazır.")',
                "",
                '!python3 "{WORK_ROOT}/tool/generate_personal_voice_audio.py" --dry-run --output-dir "{OUTPUT_DIR}"',
            ]),
            _md([
                "## 4. İlk 5 Kıssa Deneme Üretimi ve Anında Dinleme",
                "Tüm 311 kayda geçmeden önce ilk 5 kıssayı üretip ses tonunuzu ve Türkçe telaffuzu doğrudan burada dinleyin.",
            ]),
            _code([
                'EXAGGERATION = 0.45  #@param {type:"slider", min:0.25, max:0.75, step:0.05}',
                'CFG_WEIGHT = 0.50    #@param {type:"slider", min:0.20, max:0.80, step:0.05}',
                "",
                '!python3 "{WORK_ROOT}/tool/generate_personal_voice_audio.py" \\',
                "  --category kissalar \\",
                "  --limit 5 \\",
                "  --device cuda \\",
                "  --exaggeration {EXAGGERATION} \\",
                "  --cfg-weight {CFG_WEIGHT} \\",
                '  --output-dir "{OUTPUT_DIR}"',
                "",
                "from IPython.display import Audio, display",
                'samples = sorted((OUTPUT_DIR / "kissalar").glob("*.ogg"))[:5]',
                "for p in samples:",
                '    print(f"▶ {p.name} ({p.stat().st_size / 1024:.1f} KB)")',
                "    display(Audio(filename=str(p)))",
            ]),
            _md([
                "## 5. Toplu Üretim (Tek Kategori veya Tüm 311 Kayıt)",
                "- Mevcut `.ogg` dosyaları otomatik atlanır (oturum koparsa tekrar çalıştırmak yeterlidir).",
                "- Her 10 dosyada bir `audio_manifest.json` otomatik güncellenir.",
            ]),
            _code([
                "# Tümü için boş bırakın; tek kategori seçmek için açılır listeden seçin",
                'CATEGORY = ""  #@param ["", "kissalar", "minik_masallar", "siyer", "hadis_40", "sahabe_alimler", "klasik_kitaplar", "tarihte_bugun"]',
                'OVERWRITE_EXISTING = False  #@param {type:"boolean"}',
                "",
                "cmd = [",
                '    "python3",',
                '    str(WORK_ROOT / "tool/generate_personal_voice_audio.py"),',
                '    "--device", "cuda",',
                '    "--exaggeration", str(EXAGGERATION),',
                '    "--cfg-weight", str(CFG_WEIGHT),',
                '    "--output-dir", str(OUTPUT_DIR),',
                "]",
                "if CATEGORY:",
                '    cmd += ["--category", CATEGORY]',
                "if OVERWRITE_EXISTING:",
                '    cmd.append("--overwrite")',
                "",
                "subprocess.run(cmd, check=True)",
            ]),
            _md([
                "## 6. Üretilen Sesleri `.zip` Olarak İndir",
                "İnen `kissadan_ogren_audio_tr.zip` arşivini doğrudan `D:\\important\\kissadan_ogren\\docs\\audio\\tr\\` içine çıkarıp GitHub’a (`docs/`) gönderdiğinizde uygulamadaki **\"Sesli Dinle\"** çubuğu otomatik aktif olur.",
            ]),
            _code([
                "import zipfile",
                "from google.colab import files",
                "",
                "# Manifesti son kez eksiksiz güncelle",
                '!python3 "{WORK_ROOT}/tool/generate_personal_voice_audio.py" --rebuild-manifest --output-dir "{OUTPUT_DIR}"',
                "",
                'out_zip = Path("/content/kissadan_ogren_audio_tr.zip")',
                "count = 0",
                'with zipfile.ZipFile(out_zip, "w", compression=zipfile.ZIP_STORED) as zf:',
                '    for f in sorted(OUTPUT_DIR.rglob("*")):',
                '        if f.is_file() and (f.suffix == ".ogg" or f.name == "audio_manifest.json"):',
                "            zf.write(f, arcname=f.relative_to(OUTPUT_DIR).as_posix())",
                "            count += 1",
                "",
                'print(f"[HAZIR] {out_zip.name} -> {count} dosya ({out_zip.stat().st_size / (1024*1024):.2f} MB)")',
                "files.download(str(out_zip))",
            ]),
        ],
    }


def main() -> int:
    OUT_DIR.mkdir(parents=True, exist_ok=True)

    zip_path = OUT_DIR / "colab_input_pack.zip"
    with zipfile.ZipFile(zip_path, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as zf:
        for rel in PACK_FILES:
            p = PROJECT_ROOT / rel
            if not p.exists():
                raise FileNotFoundError(f"Eksik dosya: {p}")
            zf.write(p, arcname=rel)

    nb_path = OUT_DIR / "Kissadan_Ogren_Ses_Uretici_Colab.ipynb"
    nb_path.write_text(
        json.dumps(build_notebook(), ensure_ascii=False, indent=2),
        encoding="utf-8",
    )

    print(f"[OK] Giriş paketi  : {zip_path} ({zip_path.stat().st_size / (1024*1024):.2f} MB)")
    print(f"[OK] Colab defteri : {nb_path} ({nb_path.stat().st_size / 1024:.1f} KB)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
