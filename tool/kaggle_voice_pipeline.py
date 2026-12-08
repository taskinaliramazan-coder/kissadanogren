#!/usr/bin/env python3
"""
Kıssadan Öğren — 311 Kayıtlık Kaggle T4 GPU Toplu Ses Üretim & GitHub Yayın Orkestratörü
=========================================================================================
4 dengeli T4 GPU partisi (her biri ~45-60 dk, oturum zaman aşımı riski sıfır):
  - Batch 1: kissalar (40) + minik_masallar (24) = 64 kayıt
  - Batch 2: siyer (40) + hadis_40 (40)          = 80 kayıt
  - Batch 3: sahabe_alimler (36) + klasik_kitaplar (41) = 77 kayıt
  - Batch 4: tarihte_bugun (90)                  = 90 kayıt
  Toplam   : 311 kayıt (~90-100 MB, 48 kbps Opus 48 kHz mono -16 LUFS)

Kur'an-ı Kerim, Zamm-ı Sûre ve Namaz kayıtları kesinlikle hariçtir.

Kullanım:
  python tool/kaggle_voice_pipeline.py --status
  python tool/kaggle_voice_pipeline.py --pull-sample
  python tool/kaggle_voice_pipeline.py --push-batch 1
  python tool/kaggle_voice_pipeline.py --pull-batch 1
  python tool/kaggle_voice_pipeline.py --merge-all
  python tool/kaggle_voice_pipeline.py --publish-git
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import shutil
import subprocess
import sys

PROJECT_ROOT = Path(__file__).resolve().parent.parent
STUDIO_ROOT = PROJECT_ROOT / "kaggle_voice_studio"
DOCS_AUDIO_TR = PROJECT_ROOT / "docs" / "audio" / "tr"
DATASET_SLUG = "aliramazantakn/kissadan-ogren-voice-input"
SAMPLE_KERNEL_SLUG = "aliramazantakn/kissadan-ogren-voice-v3"
KAGGLE_USER = "aliramazantakn"

BATCHES: dict[int, dict[str, object]] = {
    1: {
        "slug": "kissadan-voice-b1-kissa-minik",
        "title": "Kissadan Voice B1 Kissa Minik",
        "categories": ["kissalar", "minik_masallar"],
        "expected": 64,
    },
    2: {
        "slug": "kissadan-voice-b2-siyer-hadis",
        "title": "Kissadan Voice B2 Siyer Hadis",
        "categories": ["siyer", "hadis_40"],
        "expected": 80,
    },
    3: {
        "slug": "kissadan-voice-b3-sahabe-klasik",
        "title": "Kissadan Voice B3 Sahabe Klasik",
        "categories": ["sahabe_alimler", "klasik_kitaplar"],
        "expected": 77,
    },
    4: {
        "slug": "kissadan-voice-b4-tarihte-bugun",
        "title": "Kissadan Voice B4 Tarihte Bugun",
        "categories": ["tarihte_bugun"],
        "expected": 90,
    },
}


def find_kaggle_exe() -> str:
    candidate = Path.home() / ".local" / "bin" / "kaggle.exe"
    if candidate.exists():
        return str(candidate)
    found = shutil.which("kaggle")
    if found:
        return found
    raise FileNotFoundError("kaggle CLI bulunamadı.")


def run_kaggle(args: list[str], capture: bool = False) -> subprocess.CompletedProcess[str]:
    cmd = [find_kaggle_exe(), *args]
    return subprocess.run(cmd, text=True, capture_output=capture, check=False)


def render_batch_script(categories: list[str], batch_id: int) -> str:
    cats_repr = repr(categories)
    return f'''#!/usr/bin/env python3
"""Kıssadan Öğren — Kaggle T4 GPU Toplu Ses Üretim Çekirdeği (Batch {batch_id}: {", ".join(categories)})."""
from __future__ import annotations

import importlib
import os
from pathlib import Path
import shutil
import subprocess
import sys
import types
import zipfile

CATEGORIES = {cats_repr}
EXAGGERATION = 0.38
CFG_WEIGHT = 0.52
TEMPERATURE = 0.80
REPETITION_PENALTY = 2.0

WORK_ROOT = Path("/kaggle/working/work_src")
OUT_ROOT = Path("/kaggle/working/audio_tr")
ZIP_OUT = Path("/kaggle/working/kissadan_audio_batch_{batch_id}.zip")


def run(cmd: list[str], check: bool = True) -> subprocess.CompletedProcess[str]:
    print(f"$ {{' '.join(cmd)}}", flush=True)
    return subprocess.run(cmd, check=check, text=True)


def prepare_workspace() -> None:
    WORK_ROOT.mkdir(parents=True, exist_ok=True)
    OUT_ROOT.mkdir(parents=True, exist_ok=True)
    kaggle_input = Path("/kaggle/input")
    zips = sorted(kaggle_input.rglob("voice_input_pack.zip")) or sorted(kaggle_input.rglob("*.zip"))
    if zips:
        with zipfile.ZipFile(zips[0], "r") as zf:
            zf.extractall(WORK_ROOT)
    else:
        scripts = sorted(kaggle_input.rglob("generate_personal_voice_audio.py"))
        if not scripts:
            raise FileNotFoundError("voice_input_pack.zip veya betik /kaggle/input altında bulunamadı!")
        shutil.copytree(scripts[0].parent.parent, WORK_ROOT, dirs_exist_ok=True)
    assert (WORK_ROOT / "tool" / "generate_personal_voice_audio.py").exists()
    assert (WORK_ROOT / "assets" / "raw_imports" / "referans_sesim.wav").exists()


def ensure_dependencies() -> None:
    run(["nvidia-smi", "--query-gpu=name,memory.total", "--format=csv,noheader"], check=False)
    if shutil.which("ffmpeg") is None:
        run(["apt-get", "-qq", "update"], check=False)
        run(["apt-get", "-qq", "install", "-y", "ffmpeg"], check=False)
    run([sys.executable, "-m", "pip", "install", "-q", "--no-deps", "chatterbox-tts"])
    core_pkgs = [
        "resemble-perth", "conformer", "diffusers==0.29.0", "safetensors",
        "s3tokenizer", "omegaconf", "librosa", "soundfile", "einops",
        "pyloudnorm", "spylls", "pykakasi", "faster-whisper",
    ]
    run([sys.executable, "-m", "pip", "install", "-q", *core_pkgs], check=False)
    for attempt in range(4):
        try:
            import torch  # type: ignore
            from chatterbox.mtl_tts import ChatterboxMultilingualTTS  # type: ignore
            print(f"[OK] torch={{torch.__version__}} cuda={{torch.cuda.is_available()}} {{ChatterboxMultilingualTTS.__name__}}", flush=True)
            return
        except ModuleNotFoundError as exc:
            mod = (exc.name or "").split(".")[0]
            if mod in ("pkuseg", "spacy_pkuseg", "dicta_onnx", "pykakasi", "russian_text_stresser"):
                sys.modules[mod] = types.ModuleType(mod)
            elif mod:
                run([sys.executable, "-m", "pip", "install", "-q", mod], check=False)
            else:
                raise
        except Exception:
            run([sys.executable, "-m", "pip", "install", "-q", "transformers==4.46.3", "huggingface-hub<1.0"])


def main() -> int:
    os.environ["HF_HUB_DISABLE_TELEMETRY"] = "1"
    prepare_workspace()
    ensure_dependencies()

    sys.path.insert(0, str(WORK_ROOT / "tool"))
    gen = importlib.import_module("generate_personal_voice_audio")

    for cat in CATEGORIES:
        print(f"\\n=== BATCH {batch_id} · KATEGORI: {{cat}} ===", flush=True)
        sys.argv = [
            "generate_personal_voice_audio.py",
            "--category", cat,
            "--device", "cuda",
            "--exaggeration", str(EXAGGERATION),
            "--cfg-weight", str(CFG_WEIGHT),
            "--temperature", str(TEMPERATURE),
            "--repetition-penalty", str(REPETITION_PENALTY),
            "--output-dir", str(OUT_ROOT),
        ]
        rc = gen.main()
        if rc != 0:
            return rc

    count = 0
    with zipfile.ZipFile(ZIP_OUT, "w", compression=zipfile.ZIP_STORED) as zf:
        for f in sorted(OUT_ROOT.rglob("*.ogg")):
            zf.write(f, arcname=f.relative_to(OUT_ROOT).as_posix())
            count += 1
        mf = OUT_ROOT / "audio_manifest.json"
        if mf.exists():
            zf.write(mf, arcname="audio_manifest.json")
    print(f"[BATCH {batch_id} TAMAMLANDI] {{count}} .ogg -> {{ZIP_OUT}} ({{ZIP_OUT.stat().st_size / (1024*1024):.2f}} MB)", flush=True)
    shutil.rmtree(WORK_ROOT, ignore_errors=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
'''


def push_batch(batch_id: int) -> int:
    spec = BATCHES[batch_id]
    kdir = STUDIO_ROOT / f"kernel_batch_{batch_id}"
    kdir.mkdir(parents=True, exist_ok=True)
    slug = str(spec["slug"])
    meta = {
        "id": f"{KAGGLE_USER}/{slug}",
        "title": str(spec["title"]),
        "code_file": f"run_batch_{batch_id}.py",
        "language": "python",
        "kernel_type": "script",
        "is_private": True,
        "enable_gpu": True,
        "enable_tpu": False,
        "enable_internet": True,
        "machine_shape": "NvidiaTeslaT4",
        "dataset_sources": [DATASET_SLUG],
        "competition_sources": [],
        "kernel_sources": [],
        "model_sources": [],
    }
    (kdir / "kernel-metadata.json").write_text(
        json.dumps(meta, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    (kdir / f"run_batch_{batch_id}.py").write_text(
        render_batch_script(list(spec["categories"]), batch_id), encoding="utf-8"
    )
    res = run_kaggle(["kernels", "push", "-p", str(kdir)])
    return res.returncode


def pull_batch(batch_id: int) -> int:
    spec = BATCHES[batch_id]
    full_slug = f"{KAGGLE_USER}/{spec['slug']}"
    out_dir = STUDIO_ROOT / f"out_batch_{batch_id}"
    out_dir.mkdir(parents=True, exist_ok=True)
    res = run_kaggle(["kernels", "output", full_slug, "-p", str(out_dir)])
    if res.returncode != 0:
        return res.returncode
    # Çıktı zip'inden veya audio_tr klasöründen doğrudan docs/audio/tr içine birleştir
    copied = copy_audio_to_docs(out_dir)
    print(f"[BATCH {batch_id}] {copied} .ogg dosyası docs/audio/tr içine aktarıldı.")
    return 0


def copy_audio_to_docs(src_root: Path) -> int:
    import zipfile

    DOCS_AUDIO_TR.mkdir(parents=True, exist_ok=True)
    copied = 0
    for zpath in sorted(src_root.glob("kissadan_audio*.zip")):
        with zipfile.ZipFile(zpath, "r") as zf:
            for member in zf.namelist():
                if not member.endswith(".ogg"):
                    continue
                target = DOCS_AUDIO_TR / member
                target.parent.mkdir(parents=True, exist_ok=True)
                target.write_bytes(zf.read(member))
                copied += 1
    if copied == 0:
        audio_dir = src_root / "audio_tr"
        if audio_dir.exists():
            for ogg in sorted(audio_dir.rglob("*.ogg")):
                rel = ogg.relative_to(audio_dir)
                target = DOCS_AUDIO_TR / rel
                target.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(ogg, target)
                copied += 1
    return copied


def rebuild_docs_manifest() -> int:
    cmd = [
        sys.executable,
        str(PROJECT_ROOT / "tool" / "generate_personal_voice_audio.py"),
        "--rebuild-manifest",
        "--output-dir",
        str(DOCS_AUDIO_TR),
    ]
    res = subprocess.run(cmd, check=False)
    mf = DOCS_AUDIO_TR / "audio_manifest.json"
    if mf.exists():
        data = json.loads(mf.read_text(encoding="utf-8"))
        by_cat: dict[str, int] = {}
        for item in (data.get("items") or {}).values():
            c = str(item.get("category", "?"))
            by_cat[c] = by_cat.get(c, 0) + 1
        total_mb = sum(f.stat().st_size for f in DOCS_AUDIO_TR.rglob("*.ogg")) / (1024 * 1024)
        print(f"[MANIFEST] Toplam: {data.get('total_items', 0)}/311 ({total_mb:.2f} MB) -> {by_cat}")
    return res.returncode


def show_status() -> int:
    print(f"Sample ({SAMPLE_KERNEL_SLUG}):")
    st = run_kaggle(["kernels", "status", SAMPLE_KERNEL_SLUG], capture=True)
    print(" ", (st.stdout or st.stderr).strip())
    for bid, spec in BATCHES.items():
        slug = f"{KAGGLE_USER}/{spec['slug']}"
        res = run_kaggle(["kernels", "status", slug], capture=True)
        msg = (res.stdout or res.stderr).strip().splitlines()[0] if (res.stdout or res.stderr) else "?"
        print(f"Batch {bid} ({spec['categories']}, {spec['expected']} kayit): {msg}")
    rebuild_docs_manifest()
    return 0


def publish_git() -> int:
    rebuild_docs_manifest()
    # Yalnızca docs/audio/tr/ eklenir; gizli referans ses ve Kaggle araçları ASLA gönderilmez!
    subprocess.run(["git", "-C", str(PROJECT_ROOT), "add", "docs/audio/tr"], check=True)
    diff = subprocess.run(
        ["git", "-C", str(PROJECT_ROOT), "diff", "--cached", "--name-only"],
        capture_output=True,
        text=True,
        check=True,
    )
    changed = [line.strip() for line in diff.stdout.splitlines() if line.strip()]
    if not changed:
        print("[GIT] docs/audio/tr altında gönderilecek yeni değişiklik yok.")
        return 0
    ogg_count = sum(1 for c in changed if c.endswith(".ogg"))
    msg = f"feat(audio): add {ogg_count} Turkish personal narration ogg files and update manifest"
    subprocess.run(["git", "-C", str(PROJECT_ROOT), "commit", "-m", msg], check=True)
    subprocess.run(["git", "-C", str(PROJECT_ROOT), "push", "origin", "main"], check=True)
    print(f"[GIT OK] {len(changed)} dosya GitHub main dalına gönderildi.")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description="Kıssadan Öğren Kaggle 311-Kayıt Ses Orkestratörü")
    ap.add_argument("--status", action="store_true")
    ap.add_argument("--pull-sample", action="store_true")
    ap.add_argument("--push-batch", type=int, choices=[1, 2, 3, 4])
    ap.add_argument("--pull-batch", type=int, choices=[1, 2, 3, 4])
    ap.add_argument("--merge-all", action="store_true")
    ap.add_argument("--publish-git", action="store_true")
    args = ap.parse_args()

    if args.status:
        return show_status()
    if args.pull_sample:
        out_dir = STUDIO_ROOT / "out_voice_v3"
        out_dir.mkdir(parents=True, exist_ok=True)
        rc = run_kaggle(["kernels", "output", SAMPLE_KERNEL_SLUG, "-p", str(out_dir)]).returncode
        if rc == 0:
            n = copy_audio_to_docs(out_dir)
            print(f"[SAMPLE] {n} .ogg dosyası docs/audio/tr içine aktarıldı.")
            rebuild_docs_manifest()
        return rc
    if args.push_batch:
        return push_batch(args.push_batch)
    if args.pull_batch:
        rc = pull_batch(args.pull_batch)
        rebuild_docs_manifest()
        return rc
    if args.merge_all:
        total = 0
        for bid in (1, 2, 3, 4):
            d = STUDIO_ROOT / f"out_batch_{bid}"
            if d.exists():
                total += copy_audio_to_docs(d)
        print(f"[MERGE] {total} dosya kontrol edildi.")
        return rebuild_docs_manifest()
    if args.publish_git:
        return publish_git()
    ap.print_help()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
