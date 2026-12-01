import numpy as np

from dsp import add, fade, loop, noise, pluck, resonator, seconds, sweep


def shallow_stream(rng, length, track):
    t = seconds(length)
    ripple = .49 + .19 * np.sin(t * 3.41) + .12 * np.sin(t * 7)
    track += .16 * ripple * noise(rng, length, 670, 5200)
    for at in np.arange(.8, length - .8, .77):
        hz = rng.uniform(1050, 2800)
        spray = sweep(.082, hz, hz * .51) * fade(seconds(.082), .009, .052)
        add(track, at + rng.uniform(0, .31), spray, rng.uniform(.013, .042))


def stone_pass(rng, length, track):
    for at in np.arange(1.4, length - 1, 2.1):
        shard = resonator(.14, rng.uniform(700, 1250), [(1, 1), (1.48, .26), (2.4, .08)], 39)
        dust = noise(rng, .25, 880, 4400) * fade(seconds(.25), .022, .16)
        time = at + rng.uniform(0, .6)
        add(track, time, dust, .051)
        add(track, time + .03, shard, .07)
        add(track, time + .105, shard, .027)
        add(track, time + .209, shard, .012)


def ravine_bridge(rng, length, track):
    t = seconds(length)
    track += (.13 + .027 * np.sin(t * 1.35)) * noise(rng, length, 154, 1760)
    track += .045 * (.8 + .2 * np.sin(t * 3.11)) * noise(rng, length, 950, 4850)
    for at in (2.9, 11.1, 19.0, 26.3, 32.8):
        creak = sweep(.38, 209, 164) * fade(seconds(.38), .064, .22)
        board = resonator(.18, 178, [(1, 1), (1.92, .33), (3.29, .17)], 20)
        add(track, at, creak, .07)
        add(track, at + .157, board, .11)


def mist_walk(rng, length, track):
    track += .057 * noise(rng, length, 94, 870)
    for at in (1.5, 6.1, 12.6, 20.9, 24.0, 31.7):
        hz = rng.uniform(570, 930)
        drop = sweep(.16, hz * 1.31, hz) * fade(seconds(.16), .006, .125)
        add(track, at, drop, .125)
        add(track, at + .19, drop, .024)


def moon_barn(rng, length, track):
    t = seconds(length)
    track += (.046 + .013 * np.sin(t * .79)) * noise(rng, length, 65, 550)
    syllable = sweep(.092, 2600, 2380) * fade(seconds(.092), .021, .046)
    for at in np.arange(.65, length - .8, 1.4):
        for i in range(int(rng.integers(2, 4))):
            add(track, at + .14 * i, syllable, rng.uniform(.013, .036))
    for at, note in [(2.2, 69), (8.6, 76), (14.3, 74), (21.5, 67), (29.1, 71), (33.1, 72)]:
        add(track, at, pluck(note), .071)
        add(track, at + .31, pluck(note), .016)


def scenery():
    length, overlap = 36.85, .85
    t = seconds(length)
    for index, (name, layer, leaf) in enumerate([
        ("shallow_stream", shallow_stream, .073),
        ("stone_pass", stone_pass, .093),
        ("ravine_bridge", ravine_bridge, .027),
        ("mist_walk", mist_walk, .018),
        ("moon_barn", moon_barn, .022),
    ]):
        rng = np.random.default_rng(591 + index)
        wind = .78 + .16 * np.sin(t * 1.49) + .14 * np.sin(t * .51)
        track = leaf * wind * noise(rng, length, 550, 2850)
        layer(rng, length, track)
        yield name, loop(track, overlap), .40


def bear_tension():
    length = 12.8
    track = np.zeros_like(seconds(length + .11))
    for bar in range(4):
        for beat, gain in [(0, 1), (.81, .68), (1.62, .85), (2.42, .54), (2.82, .57)]:
            drum = resonator(.32, 67, [(1, .68), (2, .73), (3, .36), (4, .09)], 13)
            add(track, bar * 3.2 + beat + .13, drum, gain)
    return loop(track, .11)
