# NAC Virtual Accompanist

A mobile app that provides digital hymn accompaniment for New Apostolic Church (NAC) congregations in Southern Africa, removing the dependency on having a live organist at every service.

## Why This Exists

Many NAC congregations struggle to find available organists for every service. When no organist is present, hymn singing suffers or services must adapt around the limitation. This app gives any worship leader the ability to run full hymn accompaniment from a phone or tablet — complete with intros, configurable verses, and postludes — so that congregational singing can continue as normal regardless of organist availability.

## What It Does

- **Service Planning** — Create and save service orders ahead of time, selecting hymns and configuring how many verses to sing, whether to include intros and postludes
- **Smart Playback** — Automatically advances through a hymn's sections (intro, verses, postlude) and pauses between hymns so the worship leader stays in control
- **Hymn Browsing** — Search the full hymn catalog by number or title in both English and Afrikaans, with preview playback
- **Drag-and-Drop Reordering** — Rearrange the hymn order within a service easily
- **Persistent Storage** — Saved services are stored locally on the device for reuse

## Current Status: Proof of Concept

This is an early-stage POC with 12 sample hymns. The audio files are generated from MIDI sources using FluidSynth and FFmpeg (see `tools/`).

## Goals and Roadmap

1. **Complete the hymn catalog** — Add all hymns from the NAC hymnal with properly recorded or rendered accompaniments
2. **Improve audio quality** — Move from synthesised MIDI to higher-quality organ samples or real recordings
3. **Tempo and key control** — Allow worship leaders to adjust playback speed and transposition
4. **Offline-first** — Ensure the app works fully offline once hymns are downloaded
5. **Distribution** — Publish to the App Store and Google Play for easy access by congregations
6. **Congregation-wide service sharing** — Allow a prepared service order to be shared with other devices

## Tech Stack

- **Flutter** (Dart) — Cross-platform mobile framework (iOS and Android)
- **Riverpod** — State management
- **just_audio** — Audio playback engine
- **Hive** — Lightweight local database for service persistence
- **Python tooling** — MIDI splitting, audio rendering via FluidSynth + FFmpeg

## Project Structure

```
lib/
  models/        # Hymn and Service data models
  providers/     # Riverpod state management (hymn catalog, services, player)
  screens/       # UI screens (home, service builder, player, hymn browser)
  app.dart       # App configuration and theme
  main.dart      # Entry point
assets/
  audio/         # MP3 hymn accompaniment files (intro, verse, postlude per hymn)
  data/          # hymns.json catalog
tools/
  render_hymns.py      # MIDI to MP3 conversion pipeline
  split_midi.py        # Split full MIDI files into sections
  generate_test_midi.py # Generate test MIDI files for development
```

## Getting Started

### Prerequisites

- Flutter SDK (^3.10.7)
- For audio tooling: Python 3, FluidSynth, FFmpeg

### Run the app

```bash
flutter pub get
flutter run
```

### Regenerate audio from MIDI

```bash
cd tools
python render_hymns.py
```
