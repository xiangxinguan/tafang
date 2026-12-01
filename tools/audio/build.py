"""Rebuild the game audio with NumPy and the local FFmpeg."""

import argparse
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

from combat_effects import effects as advanced_effects
from dsp import write
from effects import effects
from field_loops import bear_tension, scenery
from loops import bamboo_path, home_music


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--ffmpeg", default="ffmpeg", help="FFmpeg executable")
    args = parser.parse_args()
    output = Path(__file__).resolve().parents[2] / "game" / "assets" / "audio"
    output.mkdir(parents=True, exist_ok=True)
    for name, (samples, peak) in (effects() | advanced_effects()).items():
        write(output / f"{name}.wav", samples, peak)
    with TemporaryDirectory() as directory:
        for name, samples, peak in (
            ("home_music", home_music(), .53),
            ("bamboo_path", bamboo_path(), .38),
            *scenery(),
            ("bear_tension", bear_tension(), .52),
        ):
            wav = Path(directory) / f"{name}.wav"
            write(wav, samples, peak)
            subprocess.run([
                args.ffmpeg, "-v", "error", "-y", "-i", str(wav),
                "-c:a", "libvorbis", "-q:a", "5", str(output / f"{name}.ogg"),
            ], check=True)


if __name__ == "__main__":
    main()
