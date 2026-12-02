import wave

import numpy as np


RATE = 44_100


def seconds(length):
    return np.arange(round(length * RATE)) / RATE


def fade(t, attack, release):
    return np.minimum(t / attack, 1) * np.minimum((t[-1] - t) / release, 1)


def sweep(length, start, end):
    t = seconds(length)
    phase = 2 * np.pi * (start * t + (end - start) * t**2 / (2 * length))
    return np.sin(phase)


def noise(rng, length, low, high):
    t = seconds(length)
    frequency = np.fft.rfftfreq(len(t), 1 / RATE)
    band = (1 - np.exp(-(frequency / low)**2)) * np.exp(-(frequency / high)**4)
    samples = np.fft.irfft(np.fft.rfft(rng.normal(size=len(t))) * band, n=len(t))
    return samples / np.std(samples)


def resonator(length, hz, modes, decay):
    t = seconds(length)
    samples = np.zeros_like(t)
    for index, (multiple, gain) in enumerate(modes):
        samples += gain * np.sin(2 * np.pi * hz * multiple * t) * np.exp(-t * decay * (1 + .45 * index))
    return samples * fade(t, .003, .026)


def marimba(midi, length=.38):
    hz = 440 * 2**((midi - 69) / 12)
    return resonator(length, hz, [(1, 1), (4, .31), (9.2, .1)], 10)


def pluck(midi):
    hz = 440 * 2**((midi - 69) / 12)
    return resonator(.52, hz, [(1, 1), (2, .32), (3, .17), (5, .08)], 7)


def add(track, at, samples, gain=1):
    index = round(at * RATE)
    track[index:index + len(samples)] += gain * samples


def mix(length, *parts):
    track = np.zeros_like(seconds(length))
    for at, samples, gain in parts:
        add(track, at, samples, gain)
    return track


def loop(samples, overlap):
    size = round(overlap * RATE)
    weight = .5 - .5 * np.cos(np.linspace(0, np.pi, size))
    samples[:size] = samples[-size:] * (1 - weight) + samples[:size] * weight
    return samples[:-size]


def write(path, samples, peak):
    pcm = np.rint(samples * (peak * 32767 / np.max(np.abs(samples)))).astype("<i2")
    with wave.open(str(path), "wb") as output:
        channels = 1 if pcm.ndim == 1 else pcm.shape[1]
        output.setparams((channels, 2, RATE, len(pcm), "NONE", "not compressed"))
        output.writeframes(pcm.tobytes())
