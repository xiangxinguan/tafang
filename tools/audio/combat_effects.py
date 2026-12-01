import numpy as np

from dsp import fade, marimba, mix, noise, resonator, seconds, sweep


def effects():
    rng = np.random.default_rng(273)

    def grain(length, low, high, attack=.012, release=.08):
        return noise(rng, length, low, high) * fade(seconds(length), attack, release)

    def chirp(length, start, end):
        return sweep(length, start, end) * fade(seconds(length), .009, .039)

    def knock(length, hz):
        return resonator(length, hz, [(1, 1), (1.58, .31), (2.67, .14)], 29)

    def drum(length, hz, decay):
        # The second and third modes carry the weight on small speakers.
        return resonator(length, hz, [(1, .72), (2, .69), (3, .31), (4.2, .12)], decay)

    return {
        "coconut_launch": (mix(.225, (.017, chirp(.19, 176, 460), .67),
                               (0, grain(.21, 260, 2800, .025), .34)), .43),
        "coconut_impact": (mix(.38, (0, drum(.33, 78, 12), 1.28),
                                (.024, grain(.15, 1250, 6700, .006), .44),
                                (.064, knock(.092, 620), .48), (.116, knock(.11, 411), .31)), .60),
        "net_launch": (mix(.20, (0, chirp(.11, 664, 206), .54),
                           (.007, grain(.18, 680, 4900, .008), .55)), .38),
        "net_impact": (mix(.27, (0, grain(.21, 220, 3500, .031, .17), .85),
                            (.038, knock(.12, 204), .34)), .36),
        "crossbow_launch": (mix(.205, (0, resonator(.195, 241, [(1, 1), (2.01, .48), (3.07, .20)], 16), .83),
                                 (0, grain(.085, 1550, 5900, .005, .056), .58)), .46),
        "crossbow_impact": (mix(.16, (0, knock(.115, 922), 1),
                                 (.013, grain(.093, 1850, 7600, .004, .06), .56),
                                 (.027, chirp(.072, 1630, 670), .34)), .46),
        "drum_launch": (mix(.27, (0, drum(.27, 96, 16), 1),
                            (0, grain(.068, 520, 2500, .004, .053), .27)), .52),
        "drum_impact": (mix(.15, (0, chirp(.115, 820, 2260), 1),
                            (.015, grain(.083, 1850, 7100, .009, .053), .61)), .38),
        "king_swing": (mix(.42, (0, grain(.30, 410, 4500, .059, .166), .57),
                           (.12, knock(.25, 174), .97),
                           (.145, resonator(.16, 775, [(1, 1), (2.43, .20), (3.15, .12)], 46), .40)), .59),
        "weasel_spawn": (mix(.14, (0, chirp(.067, 1870, 3520), 1),
                              (.063, chirp(.051, 2990, 2290), .65),
                              (0, grain(.13, 850, 4000, .017), .32)), .20),
        "beetle_spawn": (mix(.275, (0, knock(.085, 640), 1), (.062, knock(.082, 534), .69),
                              (.123, knock(.074, 730), .82), (.183, knock(.076, 604), .53)), .20),
        "beetle_hit": (mix(.115, (0, knock(.111, 1030), 1),
                            (0, grain(.057, 2000, 6100, .006, .045), .34)), .24),
        "raccoon_spawn": (mix(.28, (0, grain(.24, 620, 4100, .017, .13), .43),
                               (.043, knock(.105, 254), 1), (.097, knock(.119, 310), .66),
                               (.161, knock(.102, 215), .48)), .24),
        "fox_spawn": (mix(.26, (0, grain(.255, 1370, 6100, .043, .144), 1),
                          (.058, grain(.118, 790, 3200, .012), .53)), .25),
        "bear_entry": (mix(.53, (0, drum(.42, 70, 8), 1),
                           (0, grain(.20, 188, 1560, .008, .14), .19),
                           (.13, grain(.39, 110, 980, .06, .20), .67),
                           (.15, chirp(.21, 158, 116), .24)), .76),
        "bear_step": (mix(.31, (0, drum(.30, 73, 16), 1),
                          (.013, grain(.18, 154, 1170, .016, .12), .34)), .36),
        "unlock": (mix(.73, (0, marimba(79, .31), .78), (.09, marimba(83, .32), .85),
                       (.18, marimba(86, .37), 1), (.31, marimba(91, .37), .85)), .57),
    }
