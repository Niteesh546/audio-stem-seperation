# 🎵 Flutter Migration Plan — Audio Stem Separation App

## 1. Current Project Analysis

### Architecture Overview
```mermaid
graph LR
    subgraph "Current Frontend (React + Capacitor)"
        A[App.jsx - 591 lines monolith] --> B[useAudioMixer.js - Web Audio API]
        A --> C[downloadManager.js - Capacitor FS]
        A --> D[Tailwind + Framer Motion]
    end
    subgraph "Backend (FastAPI - Unchanged)"
        E[main.py - REST API]
        F[separator.py - Demucs ML]
        G[analyzer.py - Librosa + Lyrics]
        H[database.py - SQLite]
    end
    A -- HTTP/JSON --> E
```

### Current Screens & Features

| Screen | Features |
|--------|----------|
| **Home / Library** | Song list, upload audio, 4/6 stem selection, offline/cloud status, delete, download, server URL config |
| **Studio** | Stem mixer with mute/solo/waveforms, lyrics karaoke view, chord grid, section pills, playback controls, pitch shift, speed, metronome, looping, export |
| **Stem Player** | Yeezy-style 4-directional touch mixer overlay |

### Backend API Endpoints (No changes needed)

| Method | Endpoint | Purpose |
|--------|----------|---------|
| `GET` | `/songs` | List all songs |
| `POST` | `/process` | Upload + separate + analyze |
| `PUT` | `/songs/{id}` | Update lyrics/chords |
| `DELETE` | `/songs/{id}` | Delete song |
| `GET` | `/shift` | Pitch shift stems |

---

## 2. New Design System — "Warm Ember" Theme 🔥

> **No more black & blue.** The new identity uses warm ambers, terracotta, and cream — like a vintage recording studio bathed in golden hour light.

### Color Palette

| Token | Hex | Usage |
|-------|-----|-------|
| `surface.primary` | `#1A1410` | Main background (warm dark chocolate) |
| `surface.card` | `#2A2118` | Cards, panels |
| `surface.elevated` | `#3D3028` | Elevated surfaces, bottom sheets |
| `accent.primary` | `#E8944A` | Primary actions, active states (warm amber) |
| `accent.secondary` | `#C75B3A` | Secondary highlights (terracotta) |
| `accent.tertiary` | `#E2C87E` | Gold accents, badges |
| `text.primary` | `#F5EDE4` | Primary text (warm cream) |
| `text.secondary` | `#A89585` | Muted text |
| `text.disabled` | `#6B5C50` | Disabled / placeholder |
| `stem.vocals` | `#E87D6A` | Coral-red |
| `stem.drums` | `#6AC1E8` | Sky blue |
| `stem.bass` | `#E8C84A` | Golden yellow |
| `stem.guitar` | `#7AE87D` | Fresh green |
| `stem.piano` | `#C87AE8` | Soft purple |
| `stem.other` | `#E8A87A` | Peach |
| `status.success` | `#7AE89D` | Online/saved |
| `status.error` | `#E85D5D` | Error/delete |
| `status.warning` | `#E8C44A` | Warning |

### Typography
- **Primary Font**: `Google Fonts: Outfit` (modern geometric sans-serif)
- **Monospace**: `JetBrains Mono` (timecodes, BPM)
- **Headings**: Bold 700, tight letter-spacing
- **Body**: Regular 400–500

### Shape System
- Cards: `borderRadius: 24`
- Buttons: `borderRadius: 16`
- Chips/Pills: `borderRadius: 100` (fully rounded)
- Bottom Sheet: `topLeft/topRight: 32`

### Signature Visual Effects
1. **Warm Glow**: Subtle amber radial gradient behind hero elements
2. **Glassmorphism**: Frosted glass cards with `BackdropFilter` blur
3. **Grain Texture**: Subtle noise overlay for analog warmth
4. **Floating Particles**: Animated ember particles on Studio screen

---

## 3. Screen-by-Screen UI & Animation Spec

### Screen 1: Library (Home)

```
┌──────────────────────────────┐
│  🔥 SoundForge              │  ← App brand + warm glow
│  Your Studio Sessions        │
│  ● Connected                 │
├──────────────────────────────┤
│ ┌──────────────────────────┐ │
│ │  ✦ New Project           │ │  ← Glassmorphic upload card
│ │  [4 Stems] [6 Stems]     │ │     with floating ember particles
│ │  [ Select Audio File ]   │ │
│ └──────────────────────────┘ │
├──────────────────────────────┤
│ Song Card (staggered list)   │  ← Each card slides in with
│ ┌────┬───────────────┬────┐  │     spring animation
│ │ BPM│ Title     Key │ ⬇ 🗑│  │
│ │120 │ Song.mp3  Cm  │    │  │
│ └────┴───────────────┴────┘  │
│ Song Card ...                │
│ Song Card ...                │
└──────────────────────────────┘
```

**Animations:**
- **Page entry**: `FadeIn` + slight `SlideUp` (300ms, Curves.easeOutCubic)
- **Song cards**: Staggered `SlideInRight` with 50ms delay per item
- **Upload card**: Subtle `scale` pulse on the icon (breathe animation)
- **Pull-to-refresh**: Custom amber liquid refresh indicator
- **Delete**: `SlideOutLeft` + `SizeTransition` collapse
- **Upload progress**: Circular progress with ember glow ring

### Screen 2: Studio (Main Workspace)

```
┌──────────────────────────────┐
│ ← │ Song Title │ ⬇ ⚙        │  ← Frosted glass app bar
│     C Major  120 BPM         │
├──────────────────────────────┤
│ [Intro] [Verse] [Chorus] ... │  ← Horizontal scroll pills
├──────────────────────────────┤
│                              │
│  ┌─ Vocals ──── 🔊 ──────┐  │  ← Stem rows with live
│  │ ▁▃▅▇▆▄▂▁▃▅▇▆▄▂▁      │  │     waveform + progress
│  ├─ Drums ───── 🔊 ──────┤  │
│  │ ▁▃▅▇▆▄▂▁▃▅▇▆▄▂▁      │  │
│  ├─ Bass ────── 🔊 ──────┤  │
│  │ ▁▃▅▇▆▄▂▁▃▅▇▆▄▂▁      │  │
│  └────────────────────────┘  │
│                              │
│  OR: Lyrics karaoke view     │
│  OR: Chord grid view         │
│  OR: Combined view           │
├──────────────────────────────┤
│ ┌──────────────────────────┐ │  ← Bottom control sheet
│ │  0:42 ━━━━●━━━━━━ 3:20  │ │     with rounded top corners
│ │  📝  ◁  ▶  ▷  🎹        │ │
│ │ [Stem Player]    [Loop]  │ │
│ └──────────────────────────┘ │
└──────────────────────────────┘
```

**Animations:**
- **Tab switching** (mixer↔lyrics↔chords): `AnimatedSwitcher` with fade+slide
- **Stem mute**: Icon morphs 🔊→🔇 with color fade to muted gray
- **Waveform progress**: Custom painter with smooth amber fill
- **Play button**: Scale bounce on tap + rotating glow ring when playing
- **Section pills**: Active pill expands with spring + amber highlight
- **Lyrics karaoke**: Active word scales up 1.3x with glow shadow, past words fade
- **Chord grid**: Active beat cell pulses with amber glow + shadow
- **Tool panel**: `AnimatedContainer` height expand with staggered children
- **Pitch shift**: Number counter with `SlideTransition` up/down

### Screen 3: Stem Player (Yeezy-style Overlay)

```
┌──────────────────────────────┐
│                         ✕    │
│         STEM PLAYER          │
│                              │
│            VOCALS            │
│              ▲               │
│              │               │
│   DRUMS ◄── ● ──► OTHER     │  ← Touch-controlled radial
│              │               │     with glow fills
│              ▼               │
│            BASS              │
│                              │
│        TOUCH TO MIX          │
└──────────────────────────────┘
```

**Animations:**
- **Entry**: `ScaleTransition` from 0.95 + fade (200ms)
- **Volume arms**: Animated fill with `CustomPainter` + glow
- **Center orb**: Breathing scale animation when playing
- **Background**: Subtle radial gradient that shifts with touch positions

### Screen 4: Modals & Popups

| Modal | Animation |
|-------|-----------|
| **Export Sheet** | `showModalBottomSheet` with spring curve, stems toggle with scale |
| **Edit Lyric/Chord** | Center dialog with `ScaleTransition` 0.9→1.0 |
| **Delete Confirm** | Slide up bottom sheet, red danger gradient header |
| **Server URL** | Slide up bottom sheet with text field auto-focus |
| **Loading Overlay** | Lottie animation of audio waves + progress ring |

---

## 4. Flutter Architecture

```
lib/
├── main.dart
├── app.dart                          # MaterialApp, routes, theme
│
├── core/
│   ├── theme/
│   │   ├── app_colors.dart           # Warm Ember palette
│   │   ├── app_typography.dart       # Outfit + JetBrains Mono
│   │   └── app_theme.dart            # ThemeData assembly
│   ├── constants/
│   │   └── api_constants.dart        # API URL, endpoints
│   └── utils/
│       ├── time_formatter.dart       # formatTime, transposeKey
│       └── haptic_util.dart          # HapticFeedback wrapper
│
├── data/
│   ├── models/
│   │   ├── song.dart                 # Song model (JSON serializable)
│   │   ├── stem.dart                 # Stem model
│   │   ├── lyric_word.dart           # {text, start, end}
│   │   ├── chord.dart                # {time, chord}
│   │   └── section.dart              # {label, start, end}
│   ├── repositories/
│   │   ├── song_repository.dart      # API calls (dio/http)
│   │   └── offline_repository.dart   # Local storage (sqflite/hive)
│   └── services/
│       ├── audio_service.dart        # just_audio + audio_session
│       ├── stem_mixer_service.dart   # Multi-track mixing logic
│       └── download_service.dart     # File download + caching
│
├── presentation/
│   ├── providers/                    # Riverpod providers
│   │   ├── library_provider.dart
│   │   ├── studio_provider.dart
│   │   └── audio_provider.dart
│   ├── screens/
│   │   ├── library/
│   │   │   ├── library_screen.dart
│   │   │   └── widgets/
│   │   │       ├── upload_card.dart
│   │   │       ├── song_tile.dart
│   │   │       └── connection_badge.dart
│   │   ├── studio/
│   │   │   ├── studio_screen.dart
│   │   │   └── widgets/
│   │   │       ├── stem_row.dart
│   │   │       ├── waveform_painter.dart
│   │   │       ├── lyrics_view.dart
│   │   │       ├── chord_grid.dart
│   │   │       ├── section_pills.dart
│   │   │       ├── playback_controls.dart
│   │   │       └── tool_panel.dart
│   │   └── stem_player/
│   │       └── stem_player_screen.dart
│   └── widgets/                      # Shared widgets
│       ├── app_modal.dart
│       ├── glass_card.dart
│       ├── ember_particles.dart
│       └── animated_glow.dart
│
└── gen/                              # Auto-generated (build_runner)
```

### Key Flutter Packages

| Package | Purpose | Replaces |
|---------|---------|----------|
| `flutter_riverpod` | State management | React useState/hooks |
| `just_audio` | Audio playback | Web Audio API |
| `audio_session` | Audio focus/routing | — |
| `dio` | HTTP client | fetch() |
| `hive_flutter` | Local storage | Capacitor Preferences |
| `path_provider` | File paths | Capacitor Filesystem |
| `flutter_animate` | Declarative animations | Framer Motion |
| `google_fonts` | Typography | system-ui |
| `wakelock_plus` | Keep screen on | @capacitor/keep-awake |
| `file_picker` | Audio file selection | HTML input[file] |
| `share_plus` | Export/share files | — |
| `lottie` | Loading animations | CSS animations |
| `shimmer` | Loading skeleton | — |

### Audio Mixing Strategy

The current React app uses **Web Audio API** to mix stems in real-time. In Flutter:

1. **Primary**: Use `just_audio` with multiple `AudioPlayer` instances (one per stem), synchronized via `AudioSession`
2. **Volume**: Each player's `.setVolume()` for mute/solo
3. **Seek sync**: Seek all players simultaneously
4. **Export**: Use `ffmpeg_kit_flutter` to merge stems server-side or locally
5. **Waveform**: Pre-compute waveform data from audio bytes + paint with `CustomPainter`

---

## 5. Phased Implementation Plan

### Phase 1: Foundation (Days 1–2)
- [ ] Create Flutter project: `flutter create --org com.soundforge sound_forge`
- [ ] Set up theme system (`app_colors.dart`, `app_typography.dart`, `app_theme.dart`)
- [ ] Add all packages to `pubspec.yaml`
- [ ] Create data models with JSON serialization
- [ ] Set up `dio` HTTP client with base URL config
- [ ] Implement `SongRepository` (all API calls)
- [ ] Set up Riverpod providers skeleton

### Phase 2: Library Screen (Days 3–4)
- [ ] Build Library screen with Warm Ember theme
- [ ] Upload card with glassmorphism + file picker
- [ ] Song list with staggered animations
- [ ] Offline/cloud status badges
- [ ] Pull-to-refresh
- [ ] Delete with swipe-to-dismiss
- [ ] Server URL configuration bottom sheet
- [ ] Upload progress with animated ring

### Phase 3: Audio Engine (Days 5–6)
- [ ] Implement `StemMixerService` with `just_audio`
- [ ] Multi-player synchronization
- [ ] Mute/solo/volume control
- [ ] Seek synchronization
- [ ] Speed control
- [ ] Loop points (A-B loop)
- [ ] Waveform extraction + `CustomPainter`

### Phase 4: Studio Screen (Days 7–9)
- [ ] Studio screen layout with bottom playback sheet
- [ ] Stem mixer rows with waveforms
- [ ] Section pills (horizontal scroll)
- [ ] Lyrics karaoke view with auto-scroll
- [ ] Chord grid with beat highlighting
- [ ] Combined lyrics+chords view
- [ ] Tool panel (speed, pitch, metronome)
- [ ] Pitch shift (API call + reload stems)
- [ ] Export bottom sheet

### Phase 5: Stem Player + Polish (Days 10–11)
- [ ] Yeezy-style stem player overlay
- [ ] Touch-controlled radial volume
- [ ] All modal dialogs (edit lyric, edit chord, delete, export)
- [ ] Offline download manager (Hive + path_provider)
- [ ] Loading states with Lottie/shimmer

### Phase 6: Animations & Polish (Days 12–13)
- [ ] Page transition animations
- [ ] Micro-interactions (button taps, toggles)
- [ ] Ember particle effect on studio screen
- [ ] Haptic feedback integration
- [ ] Error handling + connectivity states
- [ ] Performance optimization

### Phase 7: Platform Build (Day 14)
- [ ] Android build + test
- [ ] iOS build + test (if applicable)
- [ ] App icon + splash screen with Warm Ember branding

---

## 6. Migration Mapping — React → Flutter

| React Concept | Flutter Equivalent |
|---------------|-------------------|
| `useState` | `StateNotifier` / `ref.watch()` |
| `useEffect` | `ref.listen()` / `initState` |
| `useRef` | Instance variables in State class |
| `useMemo` | `select()` in Riverpod |
| `useCallback` | Regular methods (no re-render concern) |
| `framer-motion` | `flutter_animate` / `AnimationController` |
| `clsx` conditional classes | Ternary in widget tree |
| `Tailwind CSS` | `Theme.of(context)` + custom tokens |
| `Canvas` (waveform) | `CustomPainter` |
| `fetch()` | `dio` |
| `localStorage` | `Hive` / `SharedPreferences` |
| `Capacitor Filesystem` | `path_provider` + `dart:io` |
| `AnimatePresence` | `AnimatedSwitcher` |
| `motion.div` | `AnimatedContainer` / `flutter_animate` |

---

> [!IMPORTANT]
> **Backend stays 100% unchanged.** The Flutter app is a pure frontend replacement consuming the same REST API. Only the client-side audio mixing approach changes (Web Audio API → just_audio multi-player).

> [!TIP]
> **Quick Win**: Start with Phase 1+2 to get a visible, themed Library screen running fast. This validates the design direction before investing in the complex audio engine.
