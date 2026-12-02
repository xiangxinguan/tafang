"""Stereo loop renderer for the orchard scores."""

from functools import lru_cache

import numpy as np

from dsp import RATE, fade, noise, resonator, seconds, sweep
from scores import Score


TIMBRES = {
    "wood": ([(1, 1), (4, .26), (8.9, .055)], 7.9, .64),
    "kalimba": ([(1, 1), (2, .21), (3.02, .16), (5.6, .08)], 6.45, .70),
    "hammer": ([(1, 1), (2, .41), (3, .18), (4.04, .10), (6.1, .04)], 8.4, .56),
    "string": ([(1, 1), (2, .36), (3, .29), (4, .10), (6, .07)], 6.4, .67),
    "pizz": ([(1, 1), (2, .37), (3, .20), (5, .12)], 8.1, .51),
    "celesta": ([(1, 1), (2.01, .32), (3.48, .19), (5, .07)], 5.3, .87),
    "vibes": ([(1, 1), (3.99, .17), (7.8, .044)], 4.9, .85),
    "bass": ([(1, 1), (2, .54), (3, .21), (4, .12), (5, .04)], 6.4, .50),
}

# Positions within a bar, expressed in eighth-note subdivisions.
ACCOMPANIMENT = {
    "bop": (1, 3, 5, 7),
    "stride": (0, 2, 5, 6),
    "lilt": (1, 2, 4, 5),
    "stones": (1, 3, 4, 6),
    "bridge": (1, 2, 5, 7),
    "float": (1, 3, 6),
    "night": (0, 3, 5, 6),
}


@lru_cache(maxsize=384)
def note(voice, pitch, gate_ms):
    hz = 440 * 2 ** ((pitch - 69) / 12)
    gate = gate_ms / 1_000
    if voice not in {"flute", "air"}:
        modes, decay, max_length = TIMBRES[voice]
        return resonator(min(gate + .21, max_length), hz, modes, decay)

    airy = voice == "air"
    t = seconds(gate + .115)
    onset = np.minimum(t / (.058 if airy else .032), 1)
    vibrato = np.minimum(t / .19, 1) * np.sin(2 * np.pi * 5.2 * t)
    phase = 2 * np.pi * hz * t + .065 * vibrato
    overtones = .18 * np.sin(phase * 2) + .065 * np.sin(phase * 3)
    rng = np.random.default_rng(73 * pitch + gate_ms)
    breath = .026 * noise(rng, gate + .115, 1_100, 4_300)
    return (.77 * np.sin(phase) + overtones + breath) * onset * fade(t, .012, .085)


def to_stereo(track, moment, samples, gain, pan=0.0):
    frame = round(moment * RATE) % len(track)
    samples = samples.astype(np.float32)[:, None]
    angle = (pan + 1) * np.pi / 4
    voiced = samples * np.asarray([np.cos(angle), np.sin(angle)], dtype=np.float32) * gain
    cutoff = min(len(track) - frame, len(voiced))
    track[frame:frame + cutoff] += voiced[:cutoff]
    if cutoff < len(voiced):
        track[:len(voiced) - cutoff] += voiced[cutoff:]


def percussion():
    rng = np.random.default_rng(601)
    tick = noise(rng, .088, 2_100, 5_100) * fade(seconds(.088), .009, .063)
    clave = resonator(.11, 890, [(1, 1), (2.57, .21), (3.54, .08)], 33)
    drum = sweep(.16, 148, 80) * np.exp(-seconds(.16) * 22) * fade(seconds(.16), .004, .036)
    return tick, clave, drum


def offset(score, step, unit):
    if step % 2:
        return (step - 1 + 2 * score.swing) * unit
    return step * unit


def melody(track, score, bar, unit, start, replay):
    steps = score.phrases[bar].split()
    if len(steps) != score.grid:
        raise ValueError(f"{score.file} bar {bar + 1}: wrong melody length")
    for index, token in enumerate(steps):
        if token in {".", "-"}:
            continue
        span = 1
        while index + span < len(steps) and steps[index + span] == "-":
            span += 1
        begin = start + offset(score, index, unit)
        duration_ms = round(unit * (span - .10) * 1_000)
        pitch = score.pitch(int(token))
        articulation = 1 if index in {0, score.grid // 2} else .85
        primary = note(score.lead, pitch, duration_ms)
        to_stereo(track, begin, primary, .69 * articulation, -.11)
        if replay and index % 3 == 0:
            reply = note(score.backing, pitch + 12, duration_ms)
            to_stereo(track, begin + .018, reply, .095, .37)


def arrangement(track, score, bar, clock, unit, rhythm, replay):
    tick, clave, drum = rhythm
    chord = score.chords[bar]
    next_chord = score.chords[(bar + 1) % len(score.chords)]
    root = score.pitch(chord) - 24
    next_root = score.pitch(next_chord) - 24
    fifth = score.pitch(chord + 4) - 24
    for pos, pitch, gain in [(0, root, .49), (score.grid // 2, fifth, .35)]:
        start = clock + offset(score, pos, unit)
        to_stereo(track, start, note("bass", pitch, 360), gain, .0)
    if score.rhythm in {"bop", "stride", "bridge", "stones"}:
        passing = fifth if next_root == root else next_root + (2 if next_root < root else -2)
        to_stereo(track, clock + offset(score, score.grid - 1, unit),
                  note("bass", passing, 145), .19)

    for index, pos in enumerate(ACCOMPANIMENT[score.rhythm]):
        voicing = chord + (0, 4, 2, 7)[index % 4]
        if score.rhythm in {"night", "float"}:
            voicing = chord + (4, 7, 2, 6)[index % 4]
        start = clock + offset(score, pos, unit)
        to_stereo(track, start, note(score.backing, score.pitch(voicing, -1), 285),
                  .255 if index % 3 == 0 else .196, -.37 if index % 2 == 0 else .30)
        if score.rhythm in {"bop", "bridge"} and index % 2 == 0:
            to_stereo(track, start + .027, note("string", score.pitch(chord + 2, -1), 205), .10, .32)

    if score.rhythm in {"float", "night"}:
        to_stereo(track, clock, drum, .10 if score.rhythm == "float" else .13, -.11)
        to_stereo(track, clock + unit * (score.grid // 2 + 1), tick, .029, .33)
        if bar % 2 == 1:
            to_stereo(track, clock + unit * 3, clave, .065, .20)
        return
    if score.rhythm == "lilt":
        to_stereo(track, clock, drum, .179)
        to_stereo(track, clock + 3 * unit, clave, .12, .32)
        for pos in (2, 5):
            to_stereo(track, clock + pos * unit, tick, .041, -.28 if pos == 2 else .29)
        return

    for pos, sound, gain, pan in (
        (0, drum, .18, 0), (2, clave, .105, .22), (4, drum, .11, 0), (6, clave, .095, -.25),
        (1, tick, .033, -.34), (3, tick, .045, .29), (5, tick, .036, -.24), (7, tick, .044, .31),
    ):
        if sound is clave and score.rhythm == "stones":
            gain *= 1.3
        if replay and sound is tick:
            gain *= 1.16
        to_stereo(track, clock + offset(score, pos, unit), sound, gain, pan)


def render(score: Score):
    unit = 30 / score.bpm
    bar_time = score.grid * unit
    bars = list(range(len(score.chords))) + list(range(len(score.chords) // 2))
    track = np.zeros((round(len(bars) * bar_time * RATE), 2), dtype=np.float32)
    rhythm = percussion()
    for index, phrase in enumerate(bars):
        clock = index * bar_time
        reprise = index >= len(score.chords)
        arrangement(track, score, phrase, clock, unit, rhythm, reprise)
        melody(track, score, phrase, unit, clock, reprise)

    # Cross-feed circular reflections so ambience and tails stay continuous at the seam.
    dry = track.copy()
    wet = .15 if score.rhythm in {"float", "night", "lilt"} else .105
    for delay, gain in ((.073, wet), (.137, wet * .57), (.219, wet * .34)):
        track += np.roll(dry[:, ::-1], round(delay * RATE), axis=0) * gain
    return np.tanh(track * 1.18)
