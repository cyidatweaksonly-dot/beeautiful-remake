"""Render the original themes with Python, NumPy and FFmpeg/libvorbis."""

from functools import lru_cache
from math import sqrt, tau
from pathlib import Path
import subprocess

import numpy as np
from numpy import exp, sin

from score import CAVERN, CHORDS, GROVE, HIVE, HOLLOW, LUNA, MEADOW, POND, PRISMWING, WEAVER


RATE = 48000
OUTPUT = Path(__file__).resolve().parents[2] / "audio"
BOSSES = (LUNA, PRISMWING, WEAVER)


def pitch(note):
    return 12 * (int(note[-1]) + 1) + "C D EF G A B".index(note[0]) + note.count("#")


def notes(pattern):
    """Yield the start, duration and symbol of each articulated note in a bar."""
    assert len(pattern) == 16, pattern
    for i, key in enumerate(pattern):
        if key not in ".-":
            end = i + 1
            while end < 16 and pattern[end] == "-":
                end += 1
            yield i, end - i, key


@lru_cache(maxsize=512)
def tone(voice, midi, length):
    attack = {"pad": .095, "flute": .022, "strings": .015}.get(voice, .004)
    release = {"pad": .33, "mallet": .21, "chime": .24, "bass": .022}.get(voice, .06)
    t = np.arange(round((length + release) * RATE)) / RATE
    hz = 440 * 2 ** ((midi - 69) / 12)
    p = tau * hz * t
    # The longer lead notes open into vibrato; keep bass and bells in tune.
    if voice in ("reed", "brass", "flute", "strings"):
        p += hz * (.00065 * sin(tau * 5.4 * t) * np.clip(6*t - .6, 0, 1)
                   + .002 * exp(-85*t))
    if voice == "bass":
        wave = sin(p + .72 * sin(p) * exp(-19*t)) + .35*sin(2*p) + .12*sin(3*p)
        wave *= .65 + .35 * exp(-7*t)
    elif voice == "pluck":
        wave = np.tanh(1.7*sin(p) + .6*sin(2*p) + .5*sin(4*p)*exp(-10*t))
        wave *= .48 + .52 * exp(-10*t)
    elif voice == "mallet":
        wave = (sin(p + 1.45*exp(-19*t)*sin(2*p)) + .24*sin(4.01*p)*exp(-16*t)) * exp(-3.2*t)
    elif voice == "chime":
        wave = (sin(p) + .34*sin(2.003*p) + .19*sin(5.01*p)*exp(-14*t)) * exp(-6*t)
    elif voice == "keys":
        wave = sin(p + .86 * exp(-6*t) * sin(2*p)) * exp(-3.3*t)
    elif voice == "pad":
        wave = .52*sin(.997*p) + .48*sin(1.003*p) + .24*sin(2*p) + .1*sin(3*p)
    elif voice == "flute":
        wave = sin(p + .4*exp(-9*t)*sin(p)) + .23*sin(2*p) + .08*sin(3*p)
    elif voice == "reed":
        wave = sin(p) + .28*sin(3*p) + .12*sin(5*p) + .32*exp(-8*t)*sin(2*p)
    elif voice == "strings":
        wave = sum((sin(n*p) + .48*sin(n*1.004*p)) / n for n in range(1, 7)) * .63
    elif voice == "brass":
        wave = np.tanh(1.5*sin(p + .48*sin(p)) + .37*sin(2.007*p) + .29*sin(3*p))
    else:
        raise ValueError(voice)
    envelope = np.minimum(1, t / attack) * np.clip((length + release - t) / release, 0, 1)**2
    return (wave * envelope).astype(np.float32)


def percussion():
    t = np.arange(RATE) / RATE
    noise = np.random.default_rng(2015).normal(size=RATE)
    air = (noise + np.roll(noise, 1) - np.roll(noise, 3) - np.roll(noise, 4)) * .37
    kick = sin(tau*(51*t + 2.8*(1-exp(-55*t)))) * exp(-12*t) + .13*air*exp(-300*t)
    snare = sin(tau*(176*t + .6*(1-exp(-80*t)))) * exp(-21*t)
    snare += (.42*air + .21*noise) * (exp(-18*t) + .5*exp(-80*abs(t-.022)))
    tom = sin(tau*(100*t + 1.9*(1-exp(-31*t)))) * exp(-12*t)
    return {
        "kick": kick[:RATE//2], "snare": snare[:RATE//2], "tom": tom[:RATE//2],
        "hat": (air*exp(-63*t))[:RATE//6], "open": (air*exp(-16*t))[:RATE//2],
        "crash": (air + .33*noise) * exp(-4.8*t),
    }


DRUMS = percussion()


def render(song):
    # Fix the clock to the wave's duration, with separate loops for bosses.
    sections = dict(zip("ABC", song.melody.strip().split("\n\n"), strict=True))
    step = song.seconds / (len(song.form) * 8 * 16)
    frames = round(RATE * song.seconds)
    dry = np.zeros((frames, 2), dtype=np.float32)
    melodic = np.zeros_like(dry)
    swing = .17 if song is POND else 0

    def mix(bus, sample, tick, gain, pan=0):
        start = round((tick + swing * (tick % 2)) * step * RATE)
        data = sample[:, None] * np.array([sqrt(1-pan), sqrt(1+pan)], np.float32) * gain
        count = min(len(data), frames - start)
        bus[start:start+count] += data[:count]
        # Wrap ringing notes across the loop point.
        if count < len(data):
            bus[:len(data)-count] += data[count:]

    def play(voice, note, tick, length, gain, pan=0):
        bus = dry if voice in ("bass", "pluck") else melodic
        mix(bus, tone(voice, note, length * step), tick, gain, pan)

    for part, section in enumerate(song.form):
        bars = sections[section].splitlines()
        assert len(bars) == 8
        final = part == len(song.form) - 1
        for bar, line in enumerate(bars):
            chord, *tune = line.split()
            root, *keys = map(pitch, CHORDS[chord].split())
            start = (8*part + bar) * 16
            quiet = section == "C" and bar < 4
            half_time = quiet or (song is GROVE and section == "A")
            heavy = song is HIVE or song in BOSSES

            # Change soloist in the bridge. Double the returning hook below
            # the melody with a voice from the current chord.
            voice = "keys" if quiet else song.lead
            for i, length, note in notes(tune):
                key = pitch(note)
                gain = .65 if voice == "mallet" else .47
                play(voice, key, start+i, length*.9, gain * (1 if i % 4 == 0 else .9), -.08)
                if final and length >= 2:
                    below = max(n for n in keys + [root+12] if n <= key-3)
                    play("strings" if heavy else "flute", below, start+i, length*.83, .19, .33)

            bass_line = "r-------f---o---" if quiet else song.bass
            for i, length, note in notes(bass_line):
                key = root + {"r": 0, "o": 12, "f": 7}[note]
                play("pluck" if heavy else "bass", key, start+i, length*.84, .64 if note == "r" else .49)

            for j, key in enumerate(keys):
                pan = (-.62, .42, -.35, .62)[j]
                if section != "A" or song in (GROVE, LUNA) or final:
                    play("pad", key, start, 15.2, .15, pan)
                if not quiet:
                    for i in song.chords:
                        play("pluck" if song is HIVE else "keys", key, start+i, 1.5, .115, pan)
            if not quiet and (part > 0 or song in (POND, GROVE) or bar >= 4):
                for i, digit in enumerate(song.arpeggio * 2):
                    if digit != ".":
                        key = keys[int(digit)] + (0 if song is HIVE else 12)
                        play("chime", key, start+i, .95, .115 if i % 4 else .17, .52 if i % 3 else -.55)

            def drum(name, i, gain, pan=0):
                mix(dry, DRUMS[name], start+i, gain, pan)

            if bar == 0 and not quiet:
                drum("crash", 0, .17, -.35)
            for i in ((0, 11) if quiet else song.kicks):
                drum("kick", i, 1.24 if i % 4 == 0 else .98)
            for i in ((8,) if half_time else (4, 12)):
                drum("snare", i, .70 if heavy else .56, .04)
            for i in range(0, 16, 4 if quiet else 2):
                drum("open" if i == 14 else "hat", i, .112 if i % 4 else .072, -.34)
            if song is POND or final:
                for i in (3, 7, 9, 13, 15):
                    drum("hat", i, .056, .48)
            if bar == 7:
                drum("snare", 10, .38)
                drum("tom", 13, .56, -.32)
                drum("tom", 14, .65, .32)
                drum("snare", 15, .52)
            elif bar == 3:
                drum("snare", 15, .32, .23)

    # Short stereo reflections and a dotted-eighth echo, away from the drums.
    mixdown = dry + melodic
    for delay, gain in ((.029, .105), (.047, .08), (.079, .053), (step*3, .16), (step*6, .075)):
        mixdown += gain * np.roll(melodic[:, ::-1], round(delay * RATE), axis=0)
    mixdown -= mixdown.mean(axis=0, dtype=np.float64)
    # Leave headroom for the weapon sounds. Bring the music up for boss fights.
    level = .76 if song in BOSSES else .64
    mixdown = level * np.tanh(mixdown * .25 / np.sqrt(np.mean(mixdown**2)))
    fade = round(RATE * (.004 if song in BOSSES else .28))
    mixdown[:192] *= np.linspace(0, 1, 192)[:, None]
    mixdown[-fade:] *= np.linspace(1, 0, fade)[:, None]
    return mixdown


def build(songs=(MEADOW, POND, HIVE, GROVE, CAVERN, HOLLOW, *BOSSES)):
    OUTPUT.mkdir(exist_ok=True)
    for song in songs:
        path = OUTPUT / (song.title.lower().replace(" ", "_") + ".ogg")
        print(f"{song.title}: {song.seconds}s", flush=True)
        subprocess.run([
            "ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "2",
            "-i", "pipe:0", "-bitexact", "-c:a", "libvorbis", "-q:a", "5",
            "-metadata", f"title={song.title}", "-metadata", "album=Beeautiful", path,
        ], input=render(song).astype("<f4").tobytes(), check=True)


if __name__ == "__main__":
    build()
