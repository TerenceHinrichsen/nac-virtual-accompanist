#!/usr/bin/env python3
"""
NAC Virtual Accompanist — MIDI Section Splitter

Splits a single MIDI file into sections (intro, verse, postlude) based on
bar numbers or MIDI markers.

This script handles two approaches:
1. Marker-based: If the MIDI has text markers like "Intro", "Verse", "Postlude"
2. Bar-based: Specify bar ranges via a JSON config file

Usage (marker-based):
  python3 split_midi.py --input hymn_001.mid --output-dir ./midi --mode markers

Usage (bar-based with config):
  python3 split_midi.py --input hymn_001.mid --output-dir ./midi --mode bars --config hymn_sections.json

Config file format (hymn_sections.json):
{
  "hymn_001": {
    "intro": [1, 4],
    "verse": [5, 20],
    "postlude": [21, 24]
  }
}
"""

import argparse
import json
import os
import sys

try:
    import mido
except ImportError:
    print("mido library required: pip install mido")
    sys.exit(1)


def ticks_per_bar(mid: mido.MidiFile) -> int:
    """Calculate ticks per bar assuming 4/4 time."""
    return mid.ticks_per_beat * 4


def split_by_bars(mid: mido.MidiFile, bar_ranges: dict, output_dir: str, hymn_name: str):
    """Split a MIDI file by bar number ranges."""
    tpb = ticks_per_bar(mid)

    for section_name, (start_bar, end_bar) in bar_ranges.items():
        start_tick = (start_bar - 1) * tpb
        end_tick = end_bar * tpb

        new_mid = mido.MidiFile(ticks_per_beat=mid.ticks_per_beat)

        for track in mid.tracks:
            new_track = mido.MidiTrack()
            current_tick = 0

            for msg in track:
                current_tick += msg.time
                if start_tick <= current_tick < end_tick:
                    new_track.append(msg.copy())

            if new_track:
                new_mid.tracks.append(new_track)

        output_path = os.path.join(output_dir, f"{hymn_name}_{section_name}.mid")
        new_mid.save(output_path)
        print(f"  Saved {output_path}")


def split_by_markers(mid: mido.MidiFile, output_dir: str, hymn_name: str):
    """Split a MIDI file by text markers (Intro, Verse, Postlude)."""
    marker_map = {
        "intro": "intro",
        "introduction": "intro",
        "verse": "verse",
        "postlude": "postlude",
        "coda": "postlude",
    }

    # Find marker positions
    markers = []
    for track in mid.tracks:
        current_tick = 0
        for msg in track:
            current_tick += msg.time
            if msg.type == "marker" or (msg.type == "text" and msg.text.lower().strip() in marker_map):
                section = marker_map.get(msg.text.lower().strip())
                if section:
                    markers.append((current_tick, section))

    if not markers:
        print(f"  No markers found in {hymn_name}. Use --mode bars instead.")
        return

    markers.sort()
    # Add end marker
    total_ticks = max(sum(msg.time for msg in track) for track in mid.tracks)
    markers.append((total_ticks, "_end"))

    for i, (start_tick, section_name) in enumerate(markers[:-1]):
        end_tick = markers[i + 1][0]

        new_mid = mido.MidiFile(ticks_per_beat=mid.ticks_per_beat)

        for track in mid.tracks:
            new_track = mido.MidiTrack()
            current_tick = 0

            for msg in track:
                current_tick += msg.time
                if start_tick <= current_tick < end_tick:
                    new_track.append(msg.copy())

            if new_track:
                new_mid.tracks.append(new_track)

        output_path = os.path.join(output_dir, f"{hymn_name}_{section_name}.mid")
        new_mid.save(output_path)
        print(f"  Saved {output_path}")


def main():
    parser = argparse.ArgumentParser(description="Split MIDI hymns into sections")
    parser.add_argument("--input", required=True, help="Input MIDI file")
    parser.add_argument("--output-dir", default="./midi", help="Output directory")
    parser.add_argument("--mode", choices=["markers", "bars"], default="markers")
    parser.add_argument("--config", help="JSON config for bar-based splitting")
    parser.add_argument("--hymn-name", help="Override hymn name (default: from filename)")
    args = parser.parse_args()

    if not os.path.exists(args.input):
        print(f"Input file not found: {args.input}")
        sys.exit(1)

    os.makedirs(args.output_dir, exist_ok=True)

    hymn_name = args.hymn_name or os.path.splitext(os.path.basename(args.input))[0]
    mid = mido.MidiFile(args.input)

    print(f"Processing: {args.input}")
    print(f"  Tracks: {len(mid.tracks)}, Ticks/beat: {mid.ticks_per_beat}")

    if args.mode == "markers":
        split_by_markers(mid, args.output_dir, hymn_name)
    elif args.mode == "bars":
        if not args.config:
            print("Bar mode requires --config")
            sys.exit(1)
        with open(args.config) as f:
            config = json.load(f)
        if hymn_name not in config:
            print(f"No config entry for {hymn_name}")
            sys.exit(1)
        split_by_bars(mid, config[hymn_name], args.output_dir, hymn_name)


if __name__ == "__main__":
    main()
