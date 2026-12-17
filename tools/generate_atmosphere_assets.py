"""Generate the market visitors and original, seamless ambient loops."""

from array import array
from math import exp, pi, sin
from pathlib import Path
from random import Random
import wave

from PIL import Image

from generate_neighborhood_cast import Person, SIZE, draw_person


ROOT = Path(__file__).resolve().parents[1] / "assets"
RATE = 22050
SECONDS = 10
LENGTH = RATE * SECONDS


def generate_visitors():
    visitors = (
        Person("visitor_a", "#3b343c", "#d39a81", "#986755", "#edd3a0", "#54636b", "bag"),
        Person("visitor_b", "#4e4440", "#8f9a62", "#5c6c4e", "#d8b977", "#555168", "cap"),
        Person("visitor_c", "#48434d", "#8d839f", "#656079", "#dfbe96", "#685053", "ponytail"),
    )
    atlas = Image.new("RGBA", (SIZE * 6, SIZE * 4 * len(visitors)))
    for index, person in enumerate(visitors):
        for row, facing in enumerate(("down", "left", "right", "up")):
            for frame in range(6):
                atlas.paste(
                    draw_person(person, facing, frame, walking=True),
                    (frame * SIZE, (index * 4 + row) * SIZE),
                )
    atlas.save(ROOT / "characters" / "cast" / "market_visitors.png")


def filtered_noise(rng, inertia):
    samples = [rng.uniform(-1, 1) for _ in range(LENGTH)]
    previous = 0.0
    # Warm up with the tail so the filter follows the loop across the cut.
    for sample in samples[-RATE:]:
        previous = previous * inertia + sample * (1 - inertia)
    for index, sample in enumerate(samples):
        previous = previous * inertia + sample * (1 - inertia)
        samples[index] = previous
    return samples


def scatter(layer, rng, count, span, voice):
    for _ in range(count):
        start = rng.randrange(LENGTH)
        duration = rng.uniform(*span)
        voice_gain = rng.uniform(0.50, 1)
        frequency = rng.uniform(0.75, 1.3)
        frames = int(duration * RATE)
        for index in range(frames):
            progress = index / frames
            time = index / RATE
            envelope = sin(pi * progress) ** 1.3
            layer[(start + index) % LENGTH] += (
                voice(time, progress, frequency) * envelope * voice_gain
            )


def write_loop(name, layer):
    path = ROOT / "audio" / "sfx" / ("outdoor_" + name + ".wav")
    audio = array("h", (round(max(-0.95, min(0.95, level)) * 32767) for level in layer))
    with wave.open(str(path), "wb") as stream:
        stream.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        stream.writeframes(audio.tobytes())


def generate_audio():
    rng = Random(710493)
    fine = filtered_noise(rng, 0.38)
    breeze = filtered_noise(rng, 0.988)
    rain = [
        0.21 * a + b * (0.42 + 0.12 * sin(2 * pi * i / LENGTH))
        for i, (a, b) in enumerate(zip(fine, breeze))
    ]
    scatter(rain, rng, 152, (0.025, 0.09),
            lambda t, p, f: 0.16 * exp(-3 * p) * sin(2 * pi * f * (1420 * t - 2300 * t * t)))
    write_loop("rain", rain)

    market = [value * 0.54 for value in breeze]
    # Small overlapping inflections and basket sounds suggest a crowd without audible dialogue.
    scatter(market, rng, 43, (0.19, 0.85),
            lambda t, p, f: 0.049 * sin(2 * pi * (f * 143 * t + 2.1 * sin(pi * p)))
            * (1 + 0.55 * sin(2 * pi * 640 * f * t)) * sin(25 * t) ** 2)
    scatter(market, rng, 20, (0.028, 0.10),
            lambda t, p, f: 0.14 * exp(-5 * p) * (sin(2 * pi * 700 * f * t) + 0.4 * sin(2 * pi * 1310 * f * t)))
    write_loop("market", market)

    evening = [value * 0.36 for value in breeze]
    scatter(evening, rng, 34, (0.10, 0.34),
            lambda t, p, f: 0.12 * sin(2 * pi * 74 * t) ** 4
            * (sin(2 * pi * 2820 * f * t) + 0.36 * sin(2 * pi * 3060 * f * t)))
    write_loop("evening", evening)

    river = [
        a * (0.17 + 0.11 * sin(6 * pi * i / LENGTH)) + b * 0.73
        for i, (a, b) in enumerate(zip(fine, breeze))
    ]
    scatter(river, rng, 20, (0.14, 0.50),
            lambda t, p, f: 0.065 * sin(2 * pi * f * (410 * t - 190 * t * t)))
    write_loop("river", river)


if __name__ == "__main__":
    generate_visitors()
    generate_audio()
