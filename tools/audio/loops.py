import numpy as np

from dsp import add, fade, loop, noise, seconds, sweep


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
