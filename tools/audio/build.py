"""Rebuild the game audio with NumPy and the local FFmpeg."""

import argparse
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

from combat_effects import effects as advanced_effects
from dsp import write
from effects import effects
from field_loops import bear_tension, scenery
from loops import bamboo_path
from score_render import render
from scores import SCORES


def encode_loop(ffmpeg, output, directory, name, samples, peak):
    wav = Path(directory) / f"{name}.wav"
    write(wav, samples, peak)
    subprocess.run([
        ffmpeg, "-v", "error", "-y", "-i", str(wav),
        "-c:a", "libvorbis", "-q:a", "5", str(output / f"{name}.ogg"),
    ], check=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--ffmpeg", default="ffmpeg", help="FFmpeg executable")
    parser.add_argument("--music-only", action="store_true", help="Rebuild only the seven background scores")
    args = parser.parse_args()
    output = Path(__file__).resolve().parents[2] / "game" / "assets" / "audio"
    output.mkdir(parents=True, exist_ok=True)
    if not args.music_only:
        for name, (samples, peak) in (effects() | advanced_effects()).items():
            write(output / f"{name}.wav", samples, peak)
    with TemporaryDirectory() as directory:
        for score in SCORES:
            peak = .45 if score.lead in {"flute", "air"} else .57
            encode_loop(args.ffmpeg, output, directory, score.file, render(score), peak)
        if not args.music_only:
            for name, samples, peak in (
                ("bamboo_path", bamboo_path(), .38),
                *scenery(),
                ("bear_tension", bear_tension(), .52),
            ):
                encode_loop(args.ffmpeg, output, directory, name, samples, peak)


if __name__ == "__main__":
    main()
