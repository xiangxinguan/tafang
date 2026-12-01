import numpy as np

from dsp import add, fade, loop, marimba, noise, pluck, seconds, sweep


def home_music():
    chords = [
        (48, 55, 60, 64), (45, 52, 57, 60), (41, 48, 53, 57), (43, 50, 55, 59),
        (48, 55, 60, 64), (45, 52, 57, 60), (41, 48, 53, 57), (43, 50, 55, 59),
        (40, 47, 52, 55), (45, 52, 57, 60), (38, 45, 50, 53), (43, 50, 55, 59),
    ]
    melody = [
        (72, 76, 79), (76, 74, 72), (69, 72, 77), (74, 71, 67),
        (72, 76, 79), (81, 79, 76), (77, 76, 72), (74, 76, 71),
        (71, 76, 79), (81, 76, 72), (74, 77, 69), (71, 74, 67),
    ]
    beat = .62
    track = np.zeros_like(seconds(len(chords) * 4 * beat + .10))
    for bar, (chord, phrase) in enumerate(zip(chords, melody)):
        start = bar * 4 * beat
        for note_index in range(4):
            add(track, start + .12 + note_index * beat, pluck(chord[note_index]), .28 if note_index else .43)
        for note, at in zip(phrase, (.35, 1.5, 2.57)):
            time = start + at * beat
            add(track, time, marimba(note, .50), .64)
            add(track, time + .16, marimba(note, .38), .08)
    return loop(track, .10)


def bamboo_path():
    rng = np.random.default_rng(72)
    length, overlap = 35.0, .85
    t = seconds(length + overlap)
    gusts = .36 + .17 * np.sin(t * 1.13) + .11 * np.sin(t * 2.27 + 1) + .08 * np.sin(t * .44)
    track = noise(rng, length + overlap, 480, 4200) * gusts * .13
    track += noise(rng, length + overlap, 95, 480) * .024
    for at in np.arange(1.4, 33, 1.9):
        duration = rng.uniform(.19, .56)
        leaf = noise(rng, duration, 1200, 4600) * fade(seconds(duration), .068, .115)
        add(track, at + rng.uniform(0, .7), leaf, rng.uniform(.044, .093))
    for at, hz in [(3.9, 1560), (11.2, 1270), (19.5, 1720), (29.4, 1430)]:
        call = sweep(.18, hz, hz * 1.38) * fade(seconds(.18), .036, .095)
        answer = sweep(.13, hz * 1.43, hz * 1.09) * fade(seconds(.13), .023, .083)
        add(track, at, call, .13)
        add(track, at + .24, answer, .092)
        add(track, at + .095, call, .026)
    return loop(track, overlap)
