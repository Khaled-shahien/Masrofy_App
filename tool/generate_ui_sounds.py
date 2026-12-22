"""Generates the interface sounds in assets/sounds/ (original, no samples).

Soft sine tones with a fast attack and exponential decay, 22.05 kHz 16-bit
mono. Run from the repository root: python tool/generate_ui_sounds.py
"""

import math
import struct
import wave

RATE = 22050

# name: [(start seconds, frequency Hz, decay seconds, level)]
SOUNDS = {
    "success": [(0.00, 659.25, 0.10, 0.30), (0.07, 987.77, 0.16, 0.30)],
    "celebration": [
        (0.00, 523.25, 0.14, 0.26),
        (0.09, 659.25, 0.14, 0.26),
        (0.18, 783.99, 0.16, 0.26),
        (0.27, 1046.50, 0.30, 0.30),
    ],
    "removal": [(0.00, 440.00, 0.08, 0.26), (0.06, 329.63, 0.12, 0.26)],
    "error": [(0.00, 220.00, 0.09, 0.32), (0.11, 207.65, 0.12, 0.32)],
}


def sample(t, notes):
    total = 0.0
    for start, frequency, decay, level in notes:
        dt = t - start
        if dt < 0:
            continue
        attack = min(dt / 0.006, 1.0)
        tone = math.sin(2 * math.pi * frequency * dt)
        tone += 0.18 * math.sin(4 * math.pi * frequency * dt)
        total += level * attack * math.exp(-dt / decay) * tone
    return total


for name, notes in SOUNDS.items():
    length = max(start + decay * 4 for start, _, decay, _ in notes)
    count = int(length * RATE)
    fade = int(0.02 * RATE)
    frames = bytearray()
    for i in range(count):
        value = sample(i / RATE, notes) * min((count - i) / fade, 1.0)
        frames += struct.pack("<h", int(max(-1.0, min(1.0, value)) * 32767))
    with wave.open(f"assets/sounds/{name}.wav", "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(bytes(frames))
    print(f"{name}: {count / RATE:.2f}s, {len(frames)} bytes")
