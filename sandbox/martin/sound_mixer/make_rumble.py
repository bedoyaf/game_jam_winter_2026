"""Synthesises a seamless rumble loop for the basement's shaking (rumble.wav).

Three layers, mono 44.1 kHz:
  - deep rumble: brown noise, low-passed to ~110 Hz, slowly swelling
  - body: a 41 Hz tone, softly saturated so small speakers hear its overtones
  - rattle: sparse short ticks of filtered noise (wood and jars knocking),
    denser when the swell is strong
The swells use frequencies that are whole multiples of 1/LENGTH, and the
noise tail is crossfaded into the start, so the loop has no seam.

Usage: python3 make_rumble.py out.wav [seed]
"""
import sys
import wave

import numpy as np

RATE = 44100
LENGTH = 16.0  # seconds in the loop
FADE = 2.0  # seconds of crossfade at the seam


def one_pole_lowpass(x: np.ndarray, hz: float) -> np.ndarray:
    a = np.exp(-2.0 * np.pi * hz / RATE)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc = (1.0 - a) * x[i] + a * acc
        y[i] = acc
    return y


def main() -> None:
    out = sys.argv[1]
    rng = np.random.default_rng(int(sys.argv[2]) if len(sys.argv) > 2 else 7)
    n = int(LENGTH * RATE)
    total = n + int(FADE * RATE)
    t = np.arange(total) / RATE

    # Slow swell, periodic over LENGTH.
    base = 1.0 / LENGTH
    swell = 0.6 + 0.25 * np.sin(2 * np.pi * 2 * base * t + 0.3) + 0.15 * np.sin(2 * np.pi * 5 * base * t + 1.7)
    swell = np.clip(swell, 0.15, 1.0)

    # Deep rumble: leaky-integrated white noise, then two low-passes.
    white = rng.standard_normal(total)
    brown = one_pole_lowpass(white, 20.0)
    deep = one_pole_lowpass(one_pole_lowpass(brown, 110.0), 110.0)
    deep /= np.max(np.abs(deep))

    # Body: 41 Hz tone with a slight wobble, softly saturated.
    phase = 41.0 * t + 0.4 * np.sin(2 * np.pi * 3 * base * t)  # 41 * LENGTH whole cycles
    body = 0.3 * np.tanh(3.5 * np.sin(2 * np.pi * phase))

    # Rattle: sparse ticks of band-passed noise with a fast decay.
    rattle = np.zeros(total)
    tick_len = int(0.04 * RATE)
    env = np.exp(-np.arange(tick_len) / (0.008 * RATE))
    pos = 0
    while pos < total - tick_len:
        density = swell[pos]
        pos += int(rng.uniform(0.03, 0.35) / density * RATE)
        if pos >= total - tick_len:
            break
        burst = rng.standard_normal(tick_len) * env * rng.uniform(0.3, 1.0)
        rattle[pos:pos + tick_len] += burst
    band = one_pole_lowpass(rattle, 3500.0) - one_pole_lowpass(rattle, 900.0)
    band /= np.max(np.abs(band))

    mix = swell * (0.75 * deep + body) + 0.6 * swell ** 2 * band

    # Seamless loop: crossfade the extra tail into the start (equal power).
    f = int(FADE * RATE)
    k = np.linspace(0.0, np.pi / 2, f)
    loop = mix[:n].copy()
    loop[:f] = mix[:f] * np.sin(k) + mix[n:n + f] * np.cos(k)

    loop *= 0.7 / np.max(np.abs(loop))  # peak about -3 dB
    pcm = (loop * 32767).astype(np.int16)
    with wave.open(out, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(pcm.tobytes())


if __name__ == "__main__":
    main()
