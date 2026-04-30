<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.10+-02569B?logo=flutter&logoColor=white" />
  <img src="https://img.shields.io/badge/Dart-3.10+-0175C2?logo=dart&logoColor=white" />
  <img src="https://img.shields.io/badge/FastAPI-0.100+-009688?logo=fastapi&logoColor=white" />
  <img src="https://img.shields.io/badge/Demucs-4.0+-FF6F00?logo=pytorch&logoColor=white" />
  <img src="https://img.shields.io/badge/License-MIT-yellow.svg" />
</p>

# 🔥 SoundForge

**AI-Powered Audio Stem Separation Studio — Built with Flutter**

SoundForge is a full-stack mobile application that lets musicians, producers, and audio enthusiasts upload any song, isolate individual instrument stems (vocals, drums, bass, guitar, piano) using Meta's [Demucs](https://github.com/facebookresearch/demucs) deep learning model, and then mix, analyze, and export them in a beautiful studio interface.

---

## ✨ Features

### 🎛️ Stem Separation
- **4-Stem Mode** — Isolates Vocals, Drums, Bass, and Other (`htdemucs_ft`)
- **6-Stem Mode** — Isolates Vocals, Drums, Bass, Guitar, Piano, and Other (`htdemucs_6s`)
- Upload any audio file (MP3, WAV, FLAC, M4A) and receive separated stems in seconds

### 🎚️ Multi-Track Studio Mixer
- **Individual Volume Control** — Per-stem volume sliders with real-time adjustment
- **Mute & Solo** — Instantly mute any stem or solo a single instrument
- **Waveform Visualization** — Real-time waveform display for each stem track
- **Synchronized Playback** — Rock-solid multi-track sync with drift correction (<30ms tolerance)
- **Serialized Transport** — Command queue prevents play/pause/seek race conditions

### 🎵 Music Analysis (Auto-Detected)
- **BPM Detection** — Automatic tempo analysis via `librosa`
- **Key Detection** — Chromagram-based musical key identification
- **Chord Detection** — Beat-aligned chord transcription (Major/Minor)
- **Synced Lyrics** — Fetches time-synced `.lrc` lyrics from the web (Genius, Musixmatch)
- **Section Detection** — AI-segmented song structure (Intro, Verse, Chorus, Bridge, Outro)

### 🎹 Studio Tools
- **Pitch Shifting** — Real-time pitch transposition (±12 semitones) powered by `torchaudio`
- **Playback Speed** — Adjustable playback rate for practice and analysis
- **Metronome** — Built-in click track synced to detected BPM and playback speed
- **A/B Looping** — Set custom loop points or tap a section pill to loop a specific section
- **Export Mix** — Server-side stem mixing with normalization, exported as MP3

### 📖 Lyrics & Chord Views
- **Synced Lyrics View** — Karaoke-style word highlighting in real-time
- **Chord Grid** — Beat-aligned chord chart with measure markers
- **Combined View** — Lyrics + chords overlaid for practice
- **Editable** — Tap any lyric line or chord to edit in-place; changes sync to server

### 📱 Offline & Library
- **Song Library** — Browse and manage all processed songs
- **Offline Mode** — Download stems locally for offline playback
- **Cloud/Offline Indicators** — Visual status badges per song
- **Swipe-to-Delete** — Gesture-based song removal
- **Configurable Server URL** — Connect to local, remote, or ngrok-tunneled backends

---

## 🏗️ Architecture

SoundForge follows a **clean architecture** pattern with clear separation of concerns:

```
┌─────────────────────────────────────────────────────┐
│                   Flutter Frontend                   │
│  ┌───────────────────────────────────────────────┐  │
│  │              Presentation Layer               │  │
│  │  Screens: Library → Studio → Stem Player      │  │
│  │  Providers: Riverpod StateNotifiers           │  │
│  │  Widgets: Shared components, Studio widgets   │  │
│  ├───────────────────────────────────────────────┤  │
│  │                 Data Layer                    │  │
│  │  Models: Song, LyricWord, Chord, Section      │  │
│  │  Repository: SongRepository (Dio HTTP)        │  │
│  │  Services: StemMixerService, DownloadService   │  │
│  ├───────────────────────────────────────────────┤  │
│  │                 Core Layer                    │  │
│  │  Theme: Warm Ember (AppColors, AppTheme)       │  │
│  │  Constants: API endpoints & headers           │  │
│  │  Utils: Helpers (key transposition, etc.)      │  │
│  └───────────────────────────────────────────────┘  │
└──────────────────────┬──────────────────────────────┘
                       │ REST API (Dio)
                       ▼
┌─────────────────────────────────────────────────────┐
│                  FastAPI Backend                      │
│  ┌─────────────┐ ┌──────────────┐ ┌──────────────┐  │
│  │  Separator   │ │   Analyzer   │ │   Database   │  │
│  │  (Demucs)    │ │  (Librosa +  │ │  (SQLAlchemy │  │
│  │  htdemucs_ft │ │  syncedlyrics│ │  + SQLite)   │  │
│  │  htdemucs_6s │ │  + chromagram│ │              │  │
│  └─────────────┘ └──────────────┘ └──────────────┘  │
└─────────────────────────────────────────────────────┘
```

---

## 📁 Project Structure

```
soundforge/
├── backend/                        # FastAPI server
│   ├── main.py                     # API routes & middleware
│   ├── separator.py                # Demucs stem separation engine
│   ├── analyzer.py                 # BPM, key, chord, lyrics, section analysis
│   ├── database.py                 # SQLAlchemy models & SQLite connection
│   ├── requirements.txt            # Python dependencies
│   └── static/                     # Served audio files
│       ├── uploads/                # Raw uploaded audio
│       ├── stems/                  # Separated stem audio (per song ID)
│       └── exports/                # Rendered mix exports
│
├── flutter_frontend/               # Flutter mobile app
│   ├── lib/
│   │   ├── main.dart               # App entry point & system chrome config
│   │   ├── app.dart                # MaterialApp with Warm Ember theme
│   │   │
│   │   ├── core/
│   │   │   ├── constants/
│   │   │   │   └── api_constants.dart      # Base URL, endpoints, ngrok headers
│   │   │   ├── theme/
│   │   │   │   ├── app_colors.dart         # Warm Ember color palette & stem colors
│   │   │   │   └── app_theme.dart          # Full ThemeData with Google Fonts (Outfit)
│   │   │   └── utils/
│   │   │       └── helpers.dart            # Key transposition, formatting utils
│   │   │
│   │   ├── data/
│   │   │   ├── models/
│   │   │   │   └── song.dart               # Song, LyricWord, Chord, Section models
│   │   │   ├── repositories/
│   │   │   │   └── song_repository.dart    # REST API client (Dio)
│   │   │   └── services/
│   │   │       ├── stem_mixer_service.dart  # Multi-track audio engine (just_audio)
│   │   │       └── download_service.dart   # Offline caching & file management
│   │   │
│   │   └── presentation/
│   │       ├── providers/
│   │       │   └── providers.dart          # Riverpod: Library, Studio, Mixer state
│   │       ├── screens/
│   │       │   ├── library/
│   │       │   │   └── library_screen.dart # Song library with upload, search, offline
│   │       │   ├── studio/
│   │       │   │   ├── studio_screen.dart  # Main studio with mixer/lyrics/chords tabs
│   │       │   │   └── widgets/
│   │       │   │       ├── stem_row.dart           # Individual stem track row
│   │       │   │       ├── playback_controls.dart  # Play/pause, seek bar, transport
│   │       │   │       ├── tool_panel.dart         # Pitch, speed, metronome, loop
│   │       │   │       ├── chord_grid.dart         # Beat-aligned chord chart
│   │       │   │       ├── lyrics_view.dart        # Synced karaoke lyrics
│   │       │   │       ├── section_pills.dart      # Tappable song section markers
│   │       │   │       ├── export_sheet.dart       # Stem selection & export modal
│   │       │   │       └── waveform_painter.dart   # Custom waveform canvas painter
│   │       │   └── stem_player/
│   │       │       └── stem_player_screen.dart     # Full-screen stem player
│   │       └── widgets/
│   │           └── shared_widgets.dart     # GlassCard, EmberParticles, modals
│   │
│   ├── pubspec.yaml                # Flutter dependencies
│   ├── android/                    # Android platform config
│   ├── ios/                        # iOS platform config
│   └── web/                        # Web platform config
│
└── README.md                       # This file
```

---

## 🎨 Design System — "Warm Ember"

SoundForge uses a custom dark theme inspired by golden-hour studio aesthetics:

| Token               | Hex         | Usage                              |
|---------------------|-------------|-------------------------------------|
| `background`        | `#1A1410`   | App scaffold                       |
| `card`              | `#2A2118`   | Cards, tiles, modals               |
| `elevated`          | `#3D3028`   | Elevated surfaces, bottom sheets   |
| `accent`            | `#E8944A`   | Primary accent, buttons, highlights|
| `accentSecondary`   | `#C75B3A`   | Gradient endpoints, icons          |
| `accentTertiary`    | `#E2C87E`   | Gold accents, special indicators   |
| `textPrimary`       | `#F5EDE4`   | Headings, primary text             |
| `textSecondary`     | `#A89585`   | Body text, descriptions            |

**Stem Colors:**

| Stem     | Color       |
|----------|-------------|
| Vocals   | `#E87D6A`   |
| Drums    | `#6AC1E8`   |
| Bass     | `#E8C84A`   |
| Guitar   | `#7AE87D`   |
| Piano    | `#C87AE8`   |
| Other    | `#E8A87A`   |

**Typography:** [Google Fonts — Outfit](https://fonts.google.com/specimen/Outfit) (weights 400–900)

---

## ⚙️ Tech Stack

### Flutter Frontend

| Category           | Package                  | Purpose                                 |
|--------------------|--------------------------|-----------------------------------------|
| State Management   | `flutter_riverpod`       | Reactive state with StateNotifier       |
| Networking         | `dio`                    | HTTP client with interceptors           |
| Audio Engine       | `just_audio`             | Multi-player stem playback              |
| Audio Session      | `audio_session`          | System audio focus management           |
| UI & Animations    | `flutter_animate`        | Declarative micro-animations            |
| Typography         | `google_fonts`           | Outfit font family                      |
| Icons              | `iconsax`                | Modern icon set                         |
| Loading Effects    | `shimmer`                | Skeleton loading placeholders           |
| Local Storage      | `hive_flutter`           | Fast key-value storage                  |
| Preferences        | `shared_preferences`     | Persisted settings (API URL)            |
| File System        | `path_provider`          | App document/temp directories           |
| File Picker        | `file_picker`            | Native audio file selection             |
| Sharing            | `share_plus`             | OS share sheet integration              |
| Permissions        | `permission_handler`     | Storage/mic permission requests         |
| Wake Lock          | `wakelock_plus`          | Prevent screen sleep during playback    |
| Connectivity       | `connectivity_plus`      | Network status detection                |

### Python Backend

| Category           | Package                  | Purpose                                 |
|--------------------|--------------------------|-----------------------------------------|
| Web Framework      | `fastapi` + `uvicorn`    | Async REST API server                   |
| AI Separation      | `demucs`                 | Meta's Hybrid Transformer stem models   |
| Audio Processing   | `torch` + `torchaudio`   | Pitch shifting, waveform extraction     |
| Music Analysis     | `librosa`                | BPM, key, chord, section detection      |
| Lyrics             | `syncedlyrics`           | Synced lyrics from Genius/Musixmatch    |
| Database           | `sqlalchemy` + SQLite    | Song metadata persistence               |
| Audio I/O          | `soundfile`              | Audio file reading backend              |

---

## 🚀 Getting Started

### Prerequisites

- **Flutter** ≥ 3.10 ([Install Guide](https://docs.flutter.dev/get-started/install))
- **Python** ≥ 3.10
- **An Android/iOS device or emulator**
- **~4GB RAM** minimum for Demucs model inference

### 1. Clone the Repository

```bash
git clone https://github.com/your-username/soundforge.git
cd soundforge
```

### 2. Backend Setup

```bash
cd backend

# Create and activate virtual environment
python3 -m venv .venv
source .venv/bin/activate        # macOS/Linux
# .venv\Scripts\activate         # Windows

# Install dependencies
pip install -r requirements.txt

# Start the server
python main.py
# → Server runs at http://0.0.0.0:8000
```

> **Note:** The first audio upload will download the Demucs model (~300MB). Subsequent runs use the cached model.

### 3. (Optional) Expose via ngrok

If running the backend on a different machine than the mobile device:

```bash
ngrok http 8000
# Copy the generated HTTPS URL (e.g., https://abc123.ngrok-free.dev)
```

### 4. Flutter Frontend Setup

```bash
cd flutter_frontend

# Install dependencies
flutter pub get

# Connect a device or start an emulator
flutter devices

# Run the app
flutter run
```

### 5. Connect the App to Your Backend

On the Library screen, tap the **🔗 link icon** (top-right) and paste your server URL:
- Local: `http://<your-ip>:8000`
- ngrok: `https://your-subdomain.ngrok-free.dev`

The URL is persisted across app restarts.

---

## 📡 API Reference

All endpoints are served by the FastAPI backend at the configured base URL.

| Method   | Endpoint           | Description                              |
|----------|--------------------|------------------------------------------|
| `GET`    | `/songs`           | List all processed songs                 |
| `POST`   | `/process`         | Upload audio → separate + analyze        |
| `PUT`    | `/songs/{id}`      | Update song metadata (lyrics, chords)    |
| `DELETE` | `/songs/{id}`      | Delete a song and its stems              |
| `GET`    | `/shift`           | Pitch-shift stems by N semitones         |
| `GET`    | `/export`          | Render and download a mixed MP3          |
| `GET`    | `/waveform`        | Get normalized waveform data for a stem  |

### `POST /process`

Upload and process an audio file:

```
Content-Type: multipart/form-data

Fields:
  file        — Audio file (MP3, WAV, FLAC, M4A)
  stem_count  — 4 or 6
```

**Response:** Full `Song` JSON with stems, BPM, key, chords, lyrics, and sections.

### `GET /shift`

```
?song_id=<uuid>&semitones=<int>
```

Returns pitch-shifted stem URLs. Shifted stems are cached server-side.

### `GET /export`

```
?song_id=<uuid>&stems=vocals&stems=drums&semitones=0
```

Returns an MP3 file with the selected stems mixed and normalized.

---

## 🔊 Audio Engine Deep Dive

The `StemMixerService` is the heart of multi-track playback. Key design decisions:

1. **Serialized Command Queue** — All transport operations (play, pause, seek) go through `_runExclusive()` to prevent race conditions. Only one command executes at a time.

2. **Fire-and-Forget Play** — `player.play()` returns when playback *ends*, not when it *starts*. The service fires play without awaiting to avoid blocking.

3. **Live Seeking** — Seek during playback uses `just_audio`'s native live-seek without a pause-seek-play cycle, eliminating audible glitches.

4. **Position-Snap Drift Correction** — If any player drifts >30ms from the reference player, it's snapped back with a seek. No speed manipulation is used (avoids pitch artifacts).

5. **Seek Coalescing** — Rapid slider drags are coalesced: if a seek arrives while another is in-flight, only the latest target is applied after the current operation completes.

---

## 🖥️ Screens Overview

### Library Screen
The entry point of the app. Displays all processed songs with BPM badges, musical key chips, and cloud/offline status indicators. Features:
- Pull-to-refresh with animated transitions
- Upload card with 4-stem / 6-stem toggle
- Swipe-to-delete with confirmation dialog
- Connection badge showing online/offline status
- Server URL configuration modal

### Studio Screen
The main workspace that opens when you select a song. Contains:
- **App bar** — Song title, key, BPM, export button, settings toggle
- **Section pills** — Tappable song sections with loop-on-tap
- **Tab content** — Switches between Mixer, Lyrics, Chords, and Combined views
- **Tool panel** — Pitch shift (±12), speed control (0.5×–2.0×), metronome, A/B loop
- **Playback controls** — Floating bottom bar with play/pause, seek slider, time display
- **Ambient effects** — Ember particle animation and warm glow overlay

### Stem Player Screen
A focused full-screen player for individual stem control with simplified transport.

---

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/amazing-feature`
3. Commit your changes: `git commit -m 'Add amazing feature'`
4. Push to the branch: `git push origin feature/amazing-feature`
5. Open a Pull Request

---

## 📄 License

This project is licensed under the MIT License — see the [LICENSE](LICENSE) file for details.

---

## 🙏 Acknowledgments

- [Demucs](https://github.com/facebookresearch/demucs) by Meta Research — Hybrid Transformer for Music Source Separation
- [librosa](https://librosa.org/) — Audio analysis toolkit
- [syncedlyrics](https://github.com/moehmeni/syncedlyrics) — Synced lyrics fetcher
- [just_audio](https://pub.dev/packages/just_audio) — Feature-rich audio player for Flutter
- [Riverpod](https://riverpod.dev/) — Reactive state management for Flutter

---

<p align="center">
  Built with 🔥 and Flutter
</p>
