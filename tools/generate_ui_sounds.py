"""Render Pizza Shell UI cues with the Python standard library. No samples required."""
import math
import random
import sys
import wave
from array import array
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "src/assets/sounds"
RATE = 48000
TAU = math.tau


def render(name, seconds, signal, peak):
    samples = array("d", (signal(i / RATE) for i in range(round(seconds * RATE))))
    gain = peak * 32767 / max(map(abs, samples))
    pcm = array("h", (round(s * gain) for s in samples))
    pcm[0] = pcm[-1] = 0
    if sys.byteorder != "little":
        pcm.byteswap()
    path = ROOT / (name + ".wav")
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as output:
        output.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        output.writeframes(pcm.tobytes())


def tap(name, frequency, duration, peak, bend=0.15):
    # A small struck resonator with a brief filtered noise transient.
    rng = random.Random(name)
    noise = 0.0

    def sound(t):
        nonlocal noise
        noise = 0.65 * noise + 0.35 * rng.uniform(-1, 1)
        x = t / duration
        phase = TAU * frequency * (t + bend * duration * (1 - math.exp(-9 * x)) / 9)
        attack = 1 - math.exp(-t * 3000)
        tone = math.sin(phase) + 0.23 * math.sin(2.36 * phase) * math.exp(-8 * x)
        return attack * (tone * math.exp(-7 * x) + 0.38 * noise * math.exp(-t * 620))

    render(name, duration, sound, peak)


def chime(name, notes, step=0.068, tail=0.32, peak=0.14):
    def sound(t):
        total = 0.0
        for i, hz in enumerate(notes):
            age = t - i * step
            if 0 <= age < tail:
                phase = TAU * hz * age
                env = (1 - math.exp(-age * 320)) * math.exp(-7 * age / tail)
                total += env * (math.sin(phase) + 0.17 * math.sin(phase * 2.006))
        return total

    render(name, (len(notes) - 1) * step + tail, sound, peak)


def sweep(name, start, end, duration, peak):
    def sound(t):
        phase = TAU * (start * t + (end - start) * t * t / (2 * duration))
        return math.sin(math.pi * t / duration) ** 2 * (
            math.sin(phase) + 0.24 * math.sin(phase * 1.51)
        )

    render(name, duration, sound, peak)


def main():
    for name, hz, length, level in [
        ("clickbutton/click", 560, 0.048, 0.105),
        ("clickbutton/click2", 485, 0.051, 0.095),
        ("button/click", 660, 0.046, 0.085),
        ("iconbutton/click", 745, 0.040, 0.084),
        ("imagebox/click", 520, 0.062, 0.085),
        ("input/type", 490, 0.029, 0.042),
        ("draggable/tick", 990, 0.023, 0.036),
        ("dropdown/click", 625, 0.047, 0.088),
        ("dropdown/list", 825, 0.030, 0.054),
        ("timeselector/tick", 910, 0.033, 0.045),
        ("timeselector/click", 690, 0.044, 0.075),
        ("timeselector/switch", 540, 0.055, 0.080),
        ("fillbutton/button", 402, 0.088, 0.115),
    ]:
        tap("reusables/" + name, hz, length, level)
    tap("system/quick_click", 615, 0.042, 0.08)
    tap("start/type", 585, 0.034, 0.04)
    tap("start/pop_author", 710, 0.14, 0.105, 0.62)
    tap("network/switch", 588, 0.094, 0.095)
    tap("quickactions/usage", 645, 0.072, 0.09)
    tap("reusables/toggle/sfx", 765, 0.093, 0.115, -0.52)
    tap("reusables/switch/sfx", 525, 0.077, 0.098, 0.55)
    chime("reusables/inputfield/error", [392, 330], 0.052, 0.16, 0.095)
    chime("guide/barconfig/in", [587, 880], 0.033, 0.135, 0.10)
    chime("guide/barconfig/out", [880, 587], 0.033, 0.135, 0.10)
    chime("network/connect", [440, 659, 880])
    chime("network/disconnect", [659, 440])
    chime("network/power_on", [330, 494])
    chime("network/power_off", [494, 330])
    chime("network/error", [392, 311], 0.095, 0.28)
    chime("tutorial/tip", [659, 988])
    chime("tutorial/tip_guide", [494, 659, 988])
    chime("start/start", [220, 330, 494, 659], 0.11, 1.35, 0.18)
    chime("start/exit", [659, 494, 330], 0.09, 0.78, 0.15)
    sweep("reusables/fillbutton/charge_loop", 240, 620, 0.85, 0.075)
    sweep("reusables/fillbutton/charge_loop2", 310, 740, 0.75, 0.075)
    sweep("musicpopup/swoosh", 560, 245, 0.135, 0.074)
    sweep("start/transition_serp", 245, 440, 0.35, 0.085)
    sweep("start/wave", 165, 247, 1.5, 0.15)
    render("start/background", 4, lambda t: math.sin(math.pi * t / 4) ** 2 *
           sum(math.sin(TAU * hz * t) for hz in (110, 165, 220, 247)), 0.072)


if __name__ == "__main__":
    main()
