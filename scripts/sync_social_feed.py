#!/usr/bin/env python3
"""Kıssadan Öğren — YouTube & Instagram Yeni İçerik Senkronizasyon ve FCM HTTP v1 Bildirim Betiği.

Özellikler:
1. Resmi YouTube Atom RSS beslemesini (`YOUTUBE_CHANNEL_ID`) kontrol eder; yeni video ve
   Shorts içeriklerini `docs/data/social_feed.json` dosyasına ekler.
2. Opsiyonel `INSTAGRAM_ACCESS_TOKEN` (ve varsa `INSTAGRAM_USER_ID`, varsayılan `me`)
   tanımlıysa Meta Graph API'den yeni Reels/gönderileri aynı akışa ekler.
3. `INSTAGRAM_ACCESS_TOKEN` tanımlı değilse `docs/data/social_feed.json` içindeki `items`
   listesine manuel eklenmiş ve `notified_ids` içinde yer almayan Instagram kayıtlarını
   algılayıp bildirim kuyruğuna alır.
4. Yeni kayıtlar için `FIREBASE_SERVICE_ACCOUNT_JSON` secret'ı üzerinden FCM HTTP v1 API
   kullanarak `yeni_icerikler` konusuna başlık + kapak + deep-link bildirimi gönderir.
   (`google-auth` yoksa `openssl` CLI ile RS256 OAuth2 JWT imzalar — ek pip paketi gerektirmez.)
"""

from __future__ import annotations

import argparse
import base64
import datetime as dt
import json
import os
import pathlib
import subprocess
import sys
import tempfile
import urllib.error
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
from typing import Any

ROOT_DIR = pathlib.Path(__file__).resolve().parent.parent
DEFAULT_FEED_PATH = ROOT_DIR / "docs" / "data" / "social_feed.json"
ASSETS_FEED_PATH = ROOT_DIR / "assets" / "data" / "social_feed.json"

FCM_TOPIC = "yeni_icerikler"
ANDROID_CHANNEL_ID = "kissadan_yeni_icerikler_v1"
MAX_FEED_ITEMS = 40
MAX_NOTIFIED_HISTORY = 200
MAX_PUSH_PER_RUN = 3

ALLOWED_SOCIAL_HOSTS = {
    "youtube.com",
    "www.youtube.com",
    "m.youtube.com",
    "youtu.be",
    "instagram.com",
    "www.instagram.com",
}

XML_NS = {
    "atom": "http://www.w3.org/2005/Atom",
    "yt": "http://www.youtube.com/xml/schemas/2015",
    "media": "http://search.yahoo.com/mrss/",
}


def utc_now_iso() -> str:
    return dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def is_allowed_social_url(raw_url: str) -> bool:
    parsed = urllib.parse.urlparse((raw_url or "").strip())
    return parsed.scheme.lower() == "https" and parsed.netloc.lower() in ALLOWED_SOCIAL_HOSTS


def http_get_bytes(url: str, timeout: int = 20) -> bytes:
    req = urllib.request.Request(
        url,
        headers={"User-Agent": "KissadanOgrenFeedSync/1.1 (+https://github.com)"},
    )
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return resp.read()


def http_post_json(url: str, payload: dict[str, Any], headers: dict[str, str], timeout: int = 20) -> dict[str, Any]:
    data = json.dumps(payload, ensure_ascii=False).encode("utf-8")
    merged_headers = {"Content-Type": "application/json; charset=utf-8", **headers}
    req = urllib.request.Request(url, data=data, headers=merged_headers, method="POST")
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        body = resp.read().decode("utf-8", errors="replace")
        return json.loads(body) if body.strip() else {}


def load_feed(path: pathlib.Path) -> dict[str, Any]:
    if not path.exists():
        return {
            "schema_version": 1,
            "topic": FCM_TOPIC,
            "updated_at": utc_now_iso(),
            "channel": {
                "name": "Kıssadan Öğren",
                "youtube_url": "https://www.youtube.com/@KissadanOgren",
                "instagram_url": "https://www.instagram.com/kissadanogren",
            },
            "notified_ids": [],
            "items": [],
        }
    data = json.loads(path.read_text(encoding="utf-8"))
    data.setdefault("schema_version", 1)
    data.setdefault("topic", FCM_TOPIC)
    data.setdefault("notified_ids", [])
    data.setdefault("items", [])
    return data


def save_feed(path: pathlib.Path, data: dict[str, Any]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def fetch_youtube_rss(channel_id: str) -> list[dict[str, Any]]:
    rss_url = f"https://www.youtube.com/feeds/videos.xml?channel_id={urllib.parse.quote(channel_id.strip())}"
    raw_xml = http_get_bytes(rss_url)
    root = ET.fromstring(raw_xml)
    entries: list[dict[str, Any]] = []

    for entry in root.findall("atom:entry", XML_NS):
        video_id = (entry.findtext("yt:videoId", default="", namespaces=XML_NS) or "").strip()
        title = (entry.findtext("atom:title", default="", namespaces=XML_NS) or "").strip()
        published = (entry.findtext("atom:published", default="", namespaces=XML_NS) or "").strip()

        link_el = entry.find("atom:link[@rel='alternate']", XML_NS)
        href = (link_el.attrib.get("href", "") if link_el is not None else "").strip()
        if not href and video_id:
            href = f"https://www.youtube.com/watch?v={video_id}"

        thumb_el = entry.find("media:group/media:thumbnail", XML_NS)
        thumb_url = (thumb_el.attrib.get("url", "") if thumb_el is not None else "").strip()
        if not thumb_url and video_id:
            thumb_url = f"https://i.ytimg.com/vi/{video_id}/hqdefault.jpg"

        if not video_id or not title or not is_allowed_social_url(href):
            continue

        kind = "shorts" if "/shorts/" in href.lower() else "video"
        entries.append(
            {
                "id": f"yt_{video_id}",
                "platform": "youtube",
                "kind": kind,
                "title": title,
                "url": href,
                "thumbnail_url": thumb_url,
                "published_at": published or utc_now_iso(),
                "source": "Kıssadan Öğren Resmî YouTube Kanalı (RSS)",
            }
        )
    return entries


def fetch_instagram_graph(access_token: str, user_id: str = "me") -> list[dict[str, Any]]:
    fields = "id,caption,media_type,media_url,thumbnail_url,permalink,timestamp"
    params = urllib.parse.urlencode(
        {"fields": fields, "limit": "10", "access_token": access_token.strip()}
    )
    api_url = f"https://graph.instagram.com/v21.0/{urllib.parse.quote(user_id.strip() or 'me')}/media?{params}"
    raw = http_get_bytes(api_url).decode("utf-8", errors="replace")
    payload = json.loads(raw)
    entries: list[dict[str, Any]] = []

    for media in payload.get("data", []):
        media_id = str(media.get("id", "")).strip()
        permalink = str(media.get("permalink", "")).strip()
        if not media_id or not is_allowed_social_url(permalink):
            continue
        caption = str(media.get("caption", "")).strip()
        first_line = caption.splitlines()[0].strip() if caption else "Yeni Instagram Paylaşımı"
        title = (first_line[:97] + "…") if len(first_line) > 100 else first_line
        media_type = str(media.get("media_type", "")).upper()
        kind = "reel" if media_type in ("VIDEO", "REELS") or "/reel/" in permalink else "post"
        thumb = str(media.get("thumbnail_url") or media.get("media_url") or "").strip()
        ts = str(media.get("timestamp") or utc_now_iso()).strip()
        entries.append(
            {
                "id": f"ig_{media_id}",
                "platform": "instagram",
                "kind": kind,
                "title": title,
                "url": permalink,
                "thumbnail_url": thumb,
                "published_at": ts,
                "source": "Kıssadan Öğren Resmî Instagram Hesabı (Meta Graph API)",
            }
        )
    return entries


def _b64url(raw: bytes) -> str:
    return base64.urlsafe_b64encode(raw).rstrip(b"=").decode("ascii")


def _sign_rs256_jwt(header: dict[str, Any], claim_set: dict[str, Any], private_key_pem: str) -> str:
    signing_input = f"{_b64url(json.dumps(header, separators=(',', ':')).encode())}.{_b64url(json.dumps(claim_set, separators=(',', ':')).encode())}"
    with tempfile.NamedTemporaryFile("w", suffix=".pem", delete=False, encoding="utf-8") as tmp:
        tmp.write(private_key_pem)
        key_path = tmp.name
    try:
        proc = subprocess.run(
            ["openssl", "dgst", "-sha256", "-sign", key_path],
            input=signing_input.encode("ascii"),
            capture_output=True,
            check=True,
        )
        sig = proc.stdout
    finally:
        try:
            os.remove(key_path)
        except OSError:
            pass
    return f"{signing_input}.{_b64url(sig)}"


def obtain_fcm_access_token(sa_info: dict[str, Any]) -> str:
    scope = "https://www.googleapis.com/auth/firebase.messaging"
    try:
        from google.auth.transport.requests import Request  # type: ignore
        from google.oauth2 import service_account  # type: ignore

        creds = service_account.Credentials.from_service_account_info(sa_info, scopes=[scope])
        creds.refresh(Request())
        return str(creds.token)
    except ImportError:
        pass

    token_uri = str(sa_info.get("token_uri") or "https://oauth2.googleapis.com/token")
    now = int(dt.datetime.now(dt.timezone.utc).timestamp())
    jwt_token = _sign_rs256_jwt(
        {"alg": "RS256", "typ": "JWT"},
        {
            "iss": sa_info["client_email"],
            "scope": scope,
            "aud": token_uri,
            "iat": now,
            "exp": now + 3600,
        },
        sa_info["private_key"],
    )
    form_body = urllib.parse.urlencode(
        {
            "grant_type": "urn:ietf:params:oauth:grant-type:jwt-bearer",
            "assertion": jwt_token,
        }
    ).encode("ascii")
    req = urllib.request.Request(
        token_uri,
        data=form_body,
        headers={"Content-Type": "application/x-www-form-urlencoded"},
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=20) as resp:
        token_data = json.loads(resp.read().decode("utf-8"))
    return str(token_data["access_token"])


def build_fcm_message(item: dict[str, Any], topic: str = FCM_TOPIC) -> dict[str, Any]:
    platform = str(item.get("platform", "youtube")).lower()
    kind = str(item.get("kind", "video")).lower()
    if platform == "instagram":
        notif_title = "Yeni Reels Yayında · Kıssadan Öğren" if kind == "reel" else "Yeni Instagram Paylaşımı"
    else:
        notif_title = "Yeni Shorts Yayında · Kıssadan Öğren" if kind == "shorts" else "Yeni Video Yayında · Kıssadan Öğren"

    body_text = str(item.get("title", "")).strip() or "Yeni kıssa yayını sizi bekliyor."
    thumb = str(item.get("thumbnail_url", "")).strip()
    url = str(item.get("url", "")).strip()

    notification_block: dict[str, Any] = {
        "title": notif_title,
        "body": body_text,
    }
    android_notif: dict[str, Any] = {
        "channel_id": ANDROID_CHANNEL_ID,
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
    }
    apns_block: dict[str, Any] = {
        "payload": {"aps": {"sound": "default", "mutable-content": 1}},
    }
    if thumb.startswith("https://"):
        notification_block["image"] = thumb
        android_notif["image"] = thumb
        apns_block["fcm_options"] = {"image": thumb}

    return {
        "message": {
            "topic": topic,
            "notification": notification_block,
            "android": {
                "priority": "HIGH",
                "notification": android_notif,
            },
            "apns": apns_block,
            "data": {
                "id": str(item.get("id", "")),
                "platform": platform,
                "kind": kind,
                "title": body_text,
                "url": url,
                "deep_link": url,
                "thumbnail_url": thumb,
                "route": "library_new_releases",
            },
        }
    }


def send_fcm_notification(
    project_id: str,
    access_token: str,
    item: dict[str, Any],
    dry_run: bool = False,
) -> bool:
    payload = build_fcm_message(item)
    if dry_run:
        print(f"[DRY-RUN] FCM -> topic/{FCM_TOPIC}: {item['id']} | {item['title']}")
        return True
    endpoint = f"https://fcm.googleapis.com/v1/projects/{project_id}/messages:send"
    res = http_post_json(
        endpoint,
        payload,
        headers={"Authorization": f"Bearer {access_token}"},
    )
    print(f"[SENT] FCM -> topic/{FCM_TOPIC}: {item['id']} ({res.get('name', 'ok')})")
    return True


def merge_and_sync(
    feed_path: pathlib.Path,
    *,
    youtube_channel_id: str,
    instagram_token: str,
    instagram_user_id: str,
    service_account_raw: str,
    dry_run: bool,
    mirror_assets: bool,
) -> int:
    feed = load_feed(feed_path)
    existing_items: list[dict[str, Any]] = [
        it for it in feed.get("items", []) if isinstance(it, dict) and str(it.get("id", "")).strip()
    ]
    by_id: dict[str, dict[str, Any]] = {}
    for it in existing_items:
        cid = str(it["id"]).strip()
        if not str(it.get("source", "")).strip():
            it["source"] = (
                "Kıssadan Öğren Resmî Instagram Hesabı (Manuel Kayıt)"
                if str(it.get("platform", "")).lower() == "instagram"
                else "Kıssadan Öğren Resmî Kanalı"
            )
        by_id[cid] = it

    fetched_count = 0
    if youtube_channel_id.strip():
        try:
            yt_items = fetch_youtube_rss(youtube_channel_id)
            for it in yt_items:
                if it["id"] not in by_id:
                    fetched_count += 1
                by_id[it["id"]] = it
            print(f"[INFO] YouTube RSS: {len(yt_items)} kayıt okundu.")
        except Exception as exc:  # noqa: BLE001
            print(f"[WARN] YouTube RSS okunamadı: {exc}", file=sys.stderr)
    else:
        print("[INFO] YOUTUBE_CHANNEL_ID tanımlı değil; YouTube RSS atlandı.")

    if instagram_token.strip():
        try:
            ig_items = fetch_instagram_graph(instagram_token, instagram_user_id)
            for it in ig_items:
                if it["id"] not in by_id:
                    fetched_count += 1
                by_id[it["id"]] = it
            print(f"[INFO] Instagram Graph API: {len(ig_items)} kayıt okundu.")
        except Exception as exc:  # noqa: BLE001
            print(f"[WARN] Instagram Graph API okunamadı: {exc}", file=sys.stderr)
    else:
        manual_ig = [
            it for it in by_id.values() if str(it.get("platform", "")).lower() == "instagram"
        ]
        print(
            f"[INFO] INSTAGRAM_ACCESS_TOKEN yok; manuel Instagram kayıtları taranıyor ({len(manual_ig)} kayıt)."
        )

    merged = [it for it in by_id.values() if is_allowed_social_url(str(it.get("url", "")))]
    merged.sort(key=lambda x: str(x.get("published_at", "")), reverse=True)
    merged = merged[:MAX_FEED_ITEMS]

    notified_ids: list[str] = [str(x).strip() for x in feed.get("notified_ids", []) if str(x).strip()]
    notified_set = set(notified_ids)
    pending = [it for it in merged if str(it["id"]) not in notified_set]

    # İlk tohumlamada eski arşivi topluca bildirim yağmuruna tutmamak için sınır uygula
    to_notify = pending[:MAX_PUSH_PER_RUN]
    sent_count = 0

    if to_notify:
        if dry_run:
            for item in to_notify:
                send_fcm_notification("dry-run", "", item, dry_run=True)
                sent_count += 1
        elif service_account_raw.strip():
            sa_info = json.loads(service_account_raw)
            project_id = str(sa_info["project_id"])
            access_token = obtain_fcm_access_token(sa_info)
            for item in to_notify:
                try:
                    if send_fcm_notification(project_id, access_token, item, dry_run=False):
                        notified_ids.append(str(item["id"]))
                        notified_set.add(str(item["id"]))
                        sent_count += 1
                except Exception as exc:  # noqa: BLE001
                    print(f"[WARN] FCM gönderimi başarısız ({item['id']}): {exc}", file=sys.stderr)
            # İlk senkronda 3'ten fazla eski kayıt varsa sessizce işaretlenir
            for overflow_item in pending[MAX_PUSH_PER_RUN:]:
                oid = str(overflow_item["id"])
                if oid not in notified_set:
                    notified_ids.append(oid)
                    notified_set.add(oid)
        else:
            print(
                f"[INFO] FIREBASE_SERVICE_ACCOUNT_JSON tanımlı değil; {len(to_notify)} yeni kayıt bekliyor (bildirim atlandı)."
            )

    changed = (
        merged != feed.get("items", [])
        or notified_ids[-MAX_NOTIFIED_HISTORY:] != feed.get("notified_ids", [])
    )
    if changed and not dry_run:
        feed["updated_at"] = utc_now_iso()
        feed["items"] = merged
        feed["notified_ids"] = notified_ids[-MAX_NOTIFIED_HISTORY:]
        save_feed(feed_path, feed)
        if mirror_assets:
            save_feed(ASSETS_FEED_PATH, feed)
        print(f"[OK] {feed_path} güncellendi (yeni={fetched_count}, gönderilen={sent_count}).")
    else:
        print(
            f"[OK] Değişiklik yok veya dry-run (toplam={len(merged)}, bekleyen={len(pending)}, gönderilen={sent_count})."
        )
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Kıssadan Öğren sosyal yayın senkronu & FCM HTTP v1")
    parser.add_argument("--feed", type=pathlib.Path, default=DEFAULT_FEED_PATH)
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--mirror-assets", action="store_true")
    args = parser.parse_args()

    return merge_and_sync(
        args.feed,
        youtube_channel_id=os.environ.get("YOUTUBE_CHANNEL_ID", ""),
        instagram_token=os.environ.get("INSTAGRAM_ACCESS_TOKEN", ""),
        instagram_user_id=os.environ.get("INSTAGRAM_USER_ID", "me"),
        service_account_raw=os.environ.get("FIREBASE_SERVICE_ACCOUNT_JSON", ""),
        dry_run=args.dry_run,
        mirror_assets=args.mirror_assets,
    )


if __name__ == "__main__":
    raise SystemExit(main())
