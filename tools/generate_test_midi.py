#!/usr/bin/env python3
"""
Generate simple test MIDI files for development.

Creates basic hymn-like MIDI files (intro, verse, postlude) using
simple chord progressions so we can test the app without real hymnal data.

Usage:
  pip install mido
  python3 generate_test_midi.py --output-dir ./midi --count 12
"""

import argparse
import os
import sys

try:
    import mido
    from mido import MidiFile, MidiTrack, Message, MetaMessage
except ImportError:
    print("mido library required: pip install mido")
    sys.exit(1)

# Simple hymn-like chord progressions (MIDI note numbers)
# Each chord is [bass, tenor, alto, soprano]
PROGRESSIONS = [
    # I - IV - V - I in C major
    [[48, 52, 55, 60], [48, 53, 57, 60], [47, 55, 59, 62], [48, 52, 55, 60]],
    # I - vi - IV - V in C major
    [[48, 52, 55, 60], [45, 52, 57, 60], [48, 53, 57, 60], [47, 55, 59, 62]],
    # I - V - vi - IV in G major
    [[43, 47, 50, 55], [47, 50, 54, 59], [45, 48, 52, 57], [43, 48, 52, 55]],
]

TEMPO = 500000  # 120 BPM in microseconds per beat


def create_section(ticks_per_beat: int, chords: list, repeats: int = 1, velocity: int = 80) -> MidiTrack:
    """Create a MIDI track with a chord progression."""
    track = MidiTrack()
    track.append(MetaMessage("set_tempo", tempo=TEMPO, time=0))

    beat_ticks = ticks_per_beat

    for _ in range(repeats):
        for chord in chords:
            # Play chord
            for i, note in enumerate(chord):
                track.append(Message("note_on", note=note, velocity=velocity, time=0 if i > 0 else 0, channel=0))

            # Hold for 2 beats
            track.append(Message("note_off", note=chord[0], velocity=0, time=beat_ticks * 2, channel=0))
            for note in chord[1:]:
                track.append(Message("note_off", note=note, velocity=0, time=0, channel=0))

    track.append(MetaMessage("end_of_track", time=0))
    return track


def create_hymn_midi(hymn_num: int, output_dir: str, progression_idx: int):
    """Create intro, verse, and postlude MIDI files for one hymn."""
    tpb = 480
    chords = PROGRESSIONS[progression_idx % len(PROGRESSIONS)]

    sections = {
        "intro": (chords[:2], 1, 70),      # Short intro, softer
        "verse": (chords, 2, 80),           # Full progression x2
        "postlude": (chords[2:], 1, 75),    # Short postlude
    }

    for section_name, (section_chords, repeats, velocity) in sections.items():
        mid = MidiFile(ticks_per_beat=tpb)
        track = create_section(tpb, section_chords, repeats, velocity)
        mid.tracks.append(track)

        filename = f"hymn_{hymn_num:03d}_{section_name}.mid"
        filepath = os.path.join(output_dir, filename)
        mid.save(filepath)

    print(f"  Created hymn_{hymn_num:03d} (intro, verse, postlude)")


def main():
    parser = argparse.ArgumentParser(description="Generate test MIDI hymn files")
    parser.add_argument("--output-dir", default="./midi", help="Output directory")
    parser.add_argument("--count", type=int, default=12, help="Number of hymns to generate")
    args = parser.parse_args()

    os.makedirs(args.output_dir, exist_ok=True)

    print(f"Generating {args.count} test hymns in {args.output_dir}/")
    for i in range(1, args.count + 1):
        create_hymn_midi(i, args.output_dir, i - 1)

    print(f"\nDone. {args.count * 3} MIDI files created.")
    print(f"Next: render to OGG with render_hymns.py")


if __name__ == "__main__":
    main()
