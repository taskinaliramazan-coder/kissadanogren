"""Synthesize 4 royalty-free, crisp acoustic WAV micro-sounds for Tesbih."""

import math
import os
import struct
import wave

SAMPLE_RATE = 44100
OUT_DIR = os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
    "assets",
    "audio",
    "tesbih",
)


def write_wav(filename: str, samples: list[float]) -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, filename)
    peak = max((abs(s) for s in samples), default=1.0)
    scale = 0.88 / peak if peak > 0 else 1.0
    pcm = bytearray()
    for s in samples:
        val = max(-1.0, min(1.0, s * scale))
        pcm.extend(struct.pack("<h", int(round(val * 32767))))
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(bytes(pcm))
    print(f"WROTE {filename}: {len(samples)} samples ({len(samples)/SAMPLE_RATE*1000:.1f}ms, {os.path.getsize(path)} B)")


def synth_kuka_ahsap() -> list[float]:
    """Warm, dry wooden Kuka bead knock (~44ms)."""
    n = int(SAMPLE_RATE * 0.044)
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        attack = min(1.0, t / 0.0012)
        env_body = attack * math.exp(-t * 115.0)
        env_click = attack * math.exp(-t * 360.0)
        body = (
            0.55 * math.sin(2 * math.pi * 680.0 * t)
            + 0.32 * math.sin(2 * math.pi * 1420.0 * t + 0.4)
            + 0.16 * math.sin(2 * math.pi * 2380.0 * t)
        )
        transient = 0.28 * math.sin(2 * math.pi * 3450.0 * t)
        # Subtle micro-bounce of adjacent wooden bead at 9ms
        bounce = 0.0
        if t > 0.009:
            tb = t - 0.009
            bounce = 0.22 * math.exp(-tb * 180.0) * math.sin(2 * math.pi * 1180.0 * tb)
        out.append(body * env_body + transient * env_click + bounce)
    return out


def synth_kehribar() -> list[float]:
    """Silky, bright amber-resin bead clink (~40ms)."""
    n = int(SAMPLE_RATE * 0.040)
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        attack = min(1.0, t / 0.0009)
        env1 = attack * math.exp(-t * 125.0)
        env2 = attack * math.exp(-t * 240.0)
        tone = (
            0.52 * math.sin(2 * math.pi * 1340.0 * t)
            + 0.34 * math.sin(2 * math.pi * 2680.0 * t + 0.2)
            + 0.18 * math.sin(2 * math.pi * 4120.0 * t)
        )
        shimmer = 0.18 * math.sin(2 * math.pi * 5380.0 * t)
        out.append(tone * env1 + shimmer * env2)
    return out


def synth_yumusak_tik() -> list[float]:
    """Gentle muted tactile tick (~30ms)."""
    n = int(SAMPLE_RATE * 0.030)
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        attack = min(1.0, t / 0.0020)
        env = attack * math.exp(-t * 165.0)
        tone = (
            0.68 * math.sin(2 * math.pi * 490.0 * t)
            + 0.28 * math.sin(2 * math.pi * 980.0 * t)
            + 0.09 * math.sin(2 * math.pi * 1620.0 * t)
        )
        out.append(tone * env)
    return out


def synth_hedef_tinisi() -> list[float]:
    """Serene acoustic 2-note chime for 33/99 milestone (~360ms)."""
    n = int(SAMPLE_RATE * 0.360)
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        a1 = min(1.0, t / 0.004)
        e1 = a1 * math.exp(-t * 10.5)
        n1 = (
            0.55 * math.sin(2 * math.pi * 523.25 * t)
            + 0.25 * math.sin(2 * math.pi * 1046.50 * t)
            + 0.10 * math.sin(2 * math.pi * 1569.75 * t)
        ) * e1
        n2 = 0.0
        if t >= 0.095:
            t2 = t - 0.095
            a2 = min(1.0, t2 / 0.004)
            e2 = a2 * math.exp(-t2 * 9.5)
            n2 = (
                0.58 * math.sin(2 * math.pi * 659.25 * t2)
                + 0.24 * math.sin(2 * math.pi * 1318.50 * t2)
                + 0.10 * math.sin(2 * math.pi * 1977.75 * t2)
            ) * e2
        # Smooth tail fade-out last 18ms
        tail = 1.0 if i < n - 800 else max(0.0, (n - i) / 800.0)
        out.append((n1 + n2) * tail)
    return out


def main() -> None:
    write_wav("kuka_ahsap.wav", synth_kuka_ahsap())
    write_wav("kehribar.wav", synth_kehribar())
    write_wav("yumusak_tik.wav", synth_yumusak_tik())
    write_wav("hedef_tinisi.wav", synth_hedef_tinisi())


if __name__ == "__main__":
    main()
