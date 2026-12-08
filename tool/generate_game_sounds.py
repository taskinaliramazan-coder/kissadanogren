"""Synthesize 100% royalty-free studio-warm acoustic WAV game SFX for Kissadan Ogren.

Outputs into assets/audio/games/:
- tabu_dogru.wav       : Warm crystalline ascending major chime (D5 -> F#5 -> A5 -> D6)
- tabu_yanlis.wav      : Clearly distinct gentle low descending marimba/wood double-tone (E3 -> B2)
- tabu_pas.wav         : Soft parchment swipe + tactile wooden click
- tabu_sure_bitti.wav  : Serene resonant double brass chime
- usturlap_tik.wav     : Crisp tactile brass astrolabe notch click
- oyun_kart_cevir.wav  : Gentle crisp card-flip whoosh
- oyun_zafer.wav       : Uplifting serene 4-note harp/chime completion arpeggio
- oyun_secim_tik.wav   : Soft tactile wooden UI tap
"""

import math
import struct
import wave
from pathlib import Path

SAMPLE_RATE = 44100
OUT_DIR = Path(r"D:\important\kissadan_ogren\assets\audio\games")


def write_wav(path: Path, samples: list[float]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    peak = max((abs(s) for s in samples), default=1.0)
    scale = 0.86 / max(peak, 1e-6)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        frames = bytearray()
        for s in samples:
            val = max(-1.0, min(1.0, s * scale))
            frames.extend(struct.pack("<h", int(val * 32767)))
        wf.writeframes(bytes(frames))
    print(f"Wrote {path.name} ({path.stat().st_size} bytes, {len(samples)/SAMPLE_RATE:.2f}s)")


def env_exp(t: float, attack: float, decay: float) -> float:
    if t < 0:
        return 0.0
    a = min(1.0, t / max(attack, 1e-5))
    return a * math.exp(-t / decay)


def gen_tabu_dogru() -> list[float]:
    """Warm crystalline ascending major chime (D5 -> F#5 -> A5 -> D6)."""
    dur = 0.44
    n = int(SAMPLE_RATE * dur)
    notes = [
        (0.000, 587.33, 0.14, 0.52),  # D5
        (0.055, 739.99, 0.15, 0.62),  # F#5
        (0.110, 880.00, 0.17, 0.74),  # A5
        (0.165, 1174.66, 0.22, 0.88), # D6
    ]
    out = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        s = 0.0
        for start, freq, decay, amp in notes:
            dt = t - start
            if dt >= 0:
                e = env_exp(dt, 0.004, decay)
                s += amp * e * (
                    0.74 * math.sin(2 * math.pi * freq * dt)
                    + 0.20 * math.sin(2 * math.pi * freq * 2.0 * dt)
                    + 0.06 * math.sin(2 * math.pi * freq * 3.0 * dt)
                )
        out[i] = s
    return out


def gen_tabu_yanlis() -> list[float]:
    """Unmistakably distinct gentle low muted wood/marimba double-tone (E3 -> B2)."""
    dur = 0.36
    n = int(SAMPLE_RATE * dur)
    out = [0.0] * n
    strikes = [
        (0.000, 174.61, 152.0, 0.085, 0.90),  # F3 -> slight drop
        (0.125, 130.81, 116.5, 0.115, 1.00),  # C3 -> low muted resolve
    ]
    for i in range(n):
        t = i / SAMPLE_RATE
        s = 0.0
        for start, f0, f1, decay, amp in strikes:
            dt = t - start
            if dt >= 0:
                # Subtle pitch dip gives warm marimba/wood character
                f = f0 + (f1 - f0) * min(1.0, dt / 0.11)
                e = env_exp(dt, 0.006, decay)
                e_ov = env_exp(dt, 0.003, decay * 0.42)
                s += amp * (
                    0.82 * e * math.sin(2 * math.pi * f * dt)
                    + 0.14 * e_ov * math.sin(2 * math.pi * f * 1.98 * dt)
                    + 0.05 * e_ov * math.sin(2 * math.pi * f * 3.02 * dt)
                )
        out[i] = s
    return out


def gen_tabu_pas() -> list[float]:
    """Light crisp parchment swipe + tactile wooden pass tap."""
    dur = 0.16
    n = int(SAMPLE_RATE * dur)
    out = [0.0] * n
    seed = 1234567
    prev = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        seed = (1103515245 * seed + 12345) & 0x7FFFFFFF
        raw_n = (seed / 0x3FFFFFFF) - 1.0
        # Gentle low-pass smoothing on noise
        prev = 0.72 * prev + 0.28 * raw_n
        e_rustle = env_exp(t, 0.012, 0.032)
        e_click = env_exp(t - 0.024, 0.0015, 0.015) if t >= 0.024 else 0.0
        click = (
            0.65 * math.sin(2 * math.pi * 620.0 * max(0.0, t - 0.024))
            + 0.35 * math.sin(2 * math.pi * 980.0 * max(0.0, t - 0.024))
        )
        out[i] = 0.24 * prev * e_rustle + 0.80 * click * e_click
    return out


def gen_tabu_sure_bitti() -> list[float]:
    """Gentle resonant double bell (two warm brass chimes)."""
    dur = 0.68
    n = int(SAMPLE_RATE * dur)
    out = [0.0] * n
    strikes = [(0.00, 783.99, 0.85), (0.24, 659.25, 1.00)]
    for i in range(n):
        t = i / SAMPLE_RATE
        s = 0.0
        for start, base_f, amp in strikes:
            dt = t - start
            if dt >= 0:
                e1 = env_exp(dt, 0.003, 0.20)
                e2 = env_exp(dt, 0.002, 0.085)
                s += amp * (
                    0.68 * e1 * math.sin(2 * math.pi * base_f * dt)
                    + 0.22 * e2 * math.sin(2 * math.pi * base_f * 2.0 * dt)
                    + 0.10 * e2 * math.sin(2 * math.pi * base_f * 2.756 * dt)
                )
        out[i] = s
    return out


def gen_usturlap_tik() -> list[float]:
    """Tactile brass astrolabe wheel notch click."""
    dur = 0.060
    n = int(SAMPLE_RATE * dur)
    out = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        e = env_exp(t, 0.0008, 0.010)
        out[i] = e * (
            0.55 * math.sin(2 * math.pi * 1380.0 * t)
            + 0.30 * math.sin(2 * math.pi * 2260.0 * t)
            + 0.15 * math.sin(2 * math.pi * 580.0 * t)
        )
    return out


def gen_kart_cevir() -> list[float]:
    """Crisp, whisper-soft parchment card flip sound."""
    dur = 0.14
    n = int(SAMPLE_RATE * dur)
    out = [0.0] * n
    seed = 9876543
    lp = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        seed = (1103515245 * seed + 12345) & 0x7FFFFFFF
        noise = (seed / 0x3FFFFFFF) - 1.0
        lp = 0.78 * lp + 0.22 * noise
        env = env_exp(t, 0.016, 0.028)
        pop = env_exp(t - 0.018, 0.002, 0.012) * math.sin(2 * math.pi * 520.0 * max(0.0, t - 0.018))
        out[i] = 0.45 * lp * env + 0.65 * pop
    return out


def gen_zafer() -> list[float]:
    """Serene uplifting 4-note major harp/chime completion arpeggio."""
    dur = 0.78
    n = int(SAMPLE_RATE * dur)
    notes = [
        (0.00, 523.25, 0.22, 0.55),  # C5
        (0.09, 659.25, 0.24, 0.65),  # E5
        (0.18, 783.99, 0.26, 0.75),  # G5
        (0.27, 1046.50, 0.36, 0.92), # C6
    ]
    out = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        s = 0.0
        for start, freq, decay, amp in notes:
            dt = t - start
            if dt >= 0:
                e = env_exp(dt, 0.005, decay)
                s += amp * e * (
                    0.76 * math.sin(2 * math.pi * freq * dt)
                    + 0.18 * math.sin(2 * math.pi * freq * 2.0 * dt)
                    + 0.06 * math.sin(2 * math.pi * freq * 3.0 * dt)
                )
        out[i] = s
    return out


def gen_secim_tik() -> list[float]:
    """Subtle warm wooden UI tap."""
    dur = 0.055
    n = int(SAMPLE_RATE * dur)
    out = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        e = env_exp(t, 0.001, 0.009)
        out[i] = e * (
            0.70 * math.sin(2 * math.pi * 760.0 * t)
            + 0.30 * math.sin(2 * math.pi * 1240.0 * t)
        )
    return out


def main() -> None:
    write_wav(OUT_DIR / "tabu_dogru.wav", gen_tabu_dogru())
    write_wav(OUT_DIR / "tabu_yanlis.wav", gen_tabu_yanlis())
    write_wav(OUT_DIR / "tabu_pas.wav", gen_tabu_pas())
    write_wav(OUT_DIR / "tabu_sure_bitti.wav", gen_tabu_sure_bitti())
    write_wav(OUT_DIR / "usturlap_tik.wav", gen_usturlap_tik())
    write_wav(OUT_DIR / "oyun_kart_cevir.wav", gen_kart_cevir())
    write_wav(OUT_DIR / "oyun_zafer.wav", gen_zafer())
    write_wav(OUT_DIR / "oyun_secim_tik.wav", gen_secim_tik())


if __name__ == "__main__":
    main()
