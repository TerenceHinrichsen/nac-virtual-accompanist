#!/usr/bin/env python3
"""
NAC Virtual Accompanist — Music Pipeline

Converts MIDI files to OGG audio using FluidSynth and a pipe organ SoundFont.

Directory structure expected:
  midi/
    hymn_001_intro.mid
    hymn_001_verse.mid
    hymn_001_postlude.mid
    hymn_002_intro.mid
    ...

Output:
  ../assets/audio/
    hymn_001_intro.ogg
    hymn_001_verse.ogg
    ...

Usage:
  python3 render_hymns.py --soundfont path/to/organ.sf2 --midi-dir ./midi --output-dir ../assets/audio
"""

import argparse
import glob
import os
import subprocess
import sys


def render_midi_to_mp3(midi_path: str, output_path: str, soundfont: str, gain: float = 1.0) -> bool:
    """Render a single MIDI file to MP3 via FluidSynth + FFmpeg."""
    wav_path = output_path.replace(".mp3", ".wav")

    # MIDI → WAV via FluidSynth
    # -F and -r must come before soundfont and midi file
    cmd_synth = [
        "fluidsynth",
        "-ni",          # non-interactive
        "-g", str(gain),
        "-F", wav_path,
        "-r", "44100",  # sample rate
        soundfont,
        midi_path,
    ]

    try:
        subprocess.run(cmd_synth, check=True, capture_output=True)
    except subprocess.CalledProcessError as e:
        print(f"  ERROR (FluidSynth): {e.stderr.decode()}")
        return False

    # WAV → MP3 via FFmpeg
    cmd_ffmpeg = [
        "ffmpeg",
        "-y",           # overwrite
        "-i", wav_path,
        "-c:a", "libmp3lame",
        "-q:a", "4",    # VBR quality ~165kbps
        output_path,
    ]

    try:
        subprocess.run(cmd_ffmpeg, check=True, capture_output=True)
    except subprocess.CalledProcessError as e:
        print(f"  ERROR (FFmpeg): {e.stderr.decode()}")
        return False

    # Clean up intermediate WAV
    os.remove(wav_path)
    return True


def main():
    parser = argparse.ArgumentParser(description="Render MIDI hymns to OGG audio")
    parser.add_argument("--soundfont", required=True, help="Path to .sf2 SoundFont file")
    parser.add_argument("--midi-dir", default="./midi", help="Directory containing MIDI files")
    parser.add_argument("--output-dir", default="../assets/audio", help="Output directory for OGG files")
    parser.add_argument("--gain", type=float, default=1.0, help="FluidSynth gain (volume)")
    args = parser.parse_args()

    if not os.path.exists(args.soundfont):
        print(f"SoundFont not found: {args.soundfont}")
        sys.exit(1)

    os.makedirs(args.output_dir, exist_ok=True)

    midi_files = sorted(glob.glob(os.path.join(args.midi_dir, "hymn_*.mid")))
    if not midi_files:
        print(f"No MIDI files found in {args.midi_dir}")
        print("Expected naming: hymn_001_intro.mid, hymn_001_verse.mid, hymn_001_postlude.mid")
        sys.exit(1)

    print(f"Found {len(midi_files)} MIDI files")
    print(f"SoundFont: {args.soundfont}")
    print(f"Output: {args.output_dir}")
    print()

    success = 0
    failed = 0

    for midi_path in midi_files:
        filename = os.path.basename(midi_path)
        mp3_filename = filename.replace(".mid", ".mp3")
        mp3_path = os.path.join(args.output_dir, mp3_filename)

        print(f"  Rendering {filename}...", end=" ", flush=True)

        if render_midi_to_mp3(midi_path, mp3_path, args.soundfont, args.gain):
            size_kb = os.path.getsize(mp3_path) / 1024
            print(f"OK ({size_kb:.0f} KB)")
            success += 1
        else:
            print("FAILED")
            failed += 1

    print(f"\nDone: {success} rendered, {failed} failed")


if __name__ == "__main__":
    main()
