import numpy as np

from dsp import fade, marimba, mix, noise, resonator, seconds, sweep


def effects():
    rng = np.random.default_rng(154)

    def rustle(length, low, high, attack=.008):
        t = seconds(length)
        return noise(rng, length, low, high) * fade(t, attack, length * .45)

    def wood(hz, length=.11, snap=.15):
        body = resonator(length, hz, [(1, 1), (1.63, .29), (2.72, .18)], 31)
        dust = rustle(length, 1100, 4600) * np.exp(-seconds(length) * 75)
        return body + snap * dust

    def chirp(length, start, end):
        return sweep(length, start, end) * fade(seconds(length), .014, length * .42)

    def shell(hz):
        return resonator(.14, hz, [(1, 1), (1.54, .34), (2.19, .22)], 24)

    def notes(pitches, spacing, length=.27):
        return mix((len(pitches) - 1) * spacing + length,
                   *((i * spacing, marimba(pitch, length), 1 - .08 * (i % 2))
                     for i, pitch in enumerate(pitches)))

    winter = noise(np.random.default_rng(48), 4, 330, 1750) * fade(seconds(4), .05, .5)
    return {
        "snow_chime": (mix(4, (0, winter, .072), (0, marimba(90, .6), .84),
                            (.095, marimba(97, .62), .58)), .47),
        "dart_launch": (mix(.13, (0, rustle(.13, 1350, 7900, .026), .72),
                            (.015, chirp(.09, 2400, 490), .23)), .31),
        "dart_impact": (wood(510, .076, .24), .35),
        "mouse_spawn": (mix(.21, (.031, chirp(.066, 1850, 2820), .54),
                            (.11, chirp(.055, 2340, 1830), .33), (0, rustle(.21, 840, 3800), .15)), .16),
        "mouse_hit": (wood(188, .064, .035), .11),
        "mouse_defeat": (mix(.23, (0, chirp(.15, 660, 294), .52),
                             (.038, chirp(.18, 1315, 624), .14)), .20),
        "banana_taken": (mix(.39, (0, rustle(.24, 670, 6300), .53),
                             (.055, marimba(76, .23), .87), (.155, marimba(70, .23), 1)), .67),
        "banana_escaped": (mix(.37, (0, wood(152, .24, .2), 1),
                               (.09, chirp(.24, 380, 138), .48)), .66),
        "banana_returning": (mix(.27, (0, rustle(.27, 450, 4500, .04), .44),
                                  (.02, chirp(.24, 247, 1380), .46)), .44),
        "banana_delivered": (mix(.32, (0, marimba(91, .26), 1),
                                  (.056, marimba(96, .24), .58)), .66),
        "reward": (mix(.17, (0, shell(978), 1), (.023, shell(1359), .44)), .29),
        "module_lockbox": (mix(.26, (0, wood(485), 1), (.063, shell(785), .55)), .46),
        "module_bell": (mix(.31, (0, shell(918), 1), (.067, marimba(86, .23), .65)), .49),
        "module_cart": (mix(.32, (0, wood(286, .12), 1), (.065, shell(716), .52),
                           (.117, marimba(82, .18), .73)), .47),
        "star_rank": (notes([79, 83, 88], .075, .27), .44),
        "guide_step": (mix(.25, (0, wood(392, .09), .4), (.047, marimba(84, .19), 1)), .31),
        "bear_charge": (mix(.66, (0, chirp(.60, 79, 53), .4),
                            (.04, chirp(.53, 159, 114), .71),
                            (.028, rustle(.60, 102, 910, .11), .55)), .61),
        "tap": (wood(425, .065, .18), .26),
        "place": (wood(236, .18, .24), .48),
        "upgrade": (notes([67, 71, 74], .069), .45),
        "sell": (mix(.26, (0, shell(893), 1), (.097, shell(764), .72)), .43),
        "unaffordable": (mix(.19, (0, wood(176, .14, .23), 1),
                              (.024, wood(140, .11, .1), .40)), .45),
        "wave_start": (mix(.26, (0, wood(431), .71), (.115, wood(577, .14), 1)), .52),
        "wave_end": (notes([78, 74], .074, .19), .28),
        "countdown": (wood(665, .06, .27), .22),
        "speed_1": (marimba(66, .14), .35),
        "speed_2": (marimba(81, .14), .35),
        "pause": (mix(.25, (0, rustle(.14, 430, 2200), .15),
                       (.071, wood(203, .17, .17), 1)), .48),
        "resume": (mix(.26, (0, wood(291, .10, .16), .72),
                        (.036, marimba(79, .22), .69)), .45),
        "victory": (mix(1.25, (0, notes([67, 71, 74, 79], .19, .43), 1),
                         (.57, marimba(67, .53), .43), (.74, marimba(71, .43), .36)), .59),
        "defeat": (notes([66, 62, 57], .34, .44), .45),
    }
