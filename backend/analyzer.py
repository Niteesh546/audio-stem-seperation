import librosa
import numpy as np
import logging
import warnings
import syncedlyrics
import re

warnings.filterwarnings("ignore")
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

class MusicAnalyzer:
    def __init__(self):
        # Removed Whisper loading to save RAM and startup time
        logger.info("MusicAnalyzer initialized. Lyrics powered by syncedlyrics (Web).")

    def analyze_song(self, file_path: str, vocals_path: str = None, song_title: str = ""):
        logger.info(f"Analyzing metadata for: {song_title}")
        
        y, sr = librosa.load(file_path)

        # 1. BPM
        tempo, _ = librosa.beat.beat_track(y=y, sr=sr)
        bpm = float(tempo[0]) if isinstance(tempo, np.ndarray) else float(tempo)
        
        # 2. Time Signature
        time_signature = 4 

        # 3. Key
        chroma = librosa.feature.chroma_cqt(y=y, sr=sr)
        key = self._detect_key(chroma)

        # 4. Chords
        chords = self._detect_chords(chroma, sr)

        # 5. LYRICS (Web Only - Faster)
        # Uses the extracted song title to find lyrics via syncedlyrics (Genius, Musixmatch, etc.)
        lyrics = self._fetch_lyrics(song_title)

        # 6. Smart Section Detection
        sections = self._detect_sections(y, sr)

        return {
            "bpm": round(bpm, 2),
            "key": key,
            "time_signature": time_signature,
            "chords": chords,
            "lyrics": lyrics,
            "sections": sections,
            "duration": librosa.get_duration(y=y, sr=sr)
        }

    def _fetch_lyrics(self, query):
        """
        Fetches .lrc string from web providers (Genius, Musixmatch) and parses it.
        """
        if not query or query == "Unknown":
            return []

        logger.info(f"Fetching synced lyrics for: {query}...")
        try:
            # syncedlyrics searches multiple providers including Genius and Musixmatch
            # to find the best time-synced (.lrc) match.
            lrc_str = syncedlyrics.search(query)
            
            if lrc_str:
                return self._parse_lrc(lrc_str)
            else:
                logger.warning("No synced lyrics found via API.")
                return []
        except Exception as e:
            logger.error(f"Lyrics fetch failed: {e}")
            return []

    def _parse_lrc(self, lrc_string):
        """
        Parses LRC format: "[00:12.50] Line of text" -> {text, start, end}
        """
        lines = []
        pattern = re.compile(r'\[(\d+):(\d+\.?\d*)\](.*)')
        
        for line in lrc_string.split('\n'):
            match = pattern.match(line)
            if match:
                minutes = int(match.group(1))
                seconds = float(match.group(2))
                text = match.group(3).strip()
                start_time = minutes * 60 + seconds
                
                if text: 
                    lines.append({
                        "text": text,
                        "start": round(start_time, 2),
                        "end": 0.0 
                    })
        
        for i in range(len(lines)):
            if i < len(lines) - 1:
                lines[i]["end"] = lines[i+1]["start"]
            else:
                lines[i]["end"] = lines[i]["start"] + 5.0
                
        return lines

    def _detect_sections(self, y, sr):
        chroma = librosa.feature.chroma_cqt(y=y, sr=sr)
        rms = librosa.feature.rms(y=y)[0] 
        chroma_stack = librosa.feature.stack_memory(chroma, n_steps=10, delay=3)
        rec = librosa.segment.recurrence_matrix(chroma_stack, mode='affinity', self=True)
        bounds = librosa.segment.agglomerative(rec, 10) 
        bound_times = librosa.frames_to_time(bounds, sr=sr)
        bound_times = np.sort(np.concatenate(([0], bound_times, [librosa.get_duration(y=y, sr=sr)])))
        
        min_duration = 15.0 
        refined_times = [0.0]
        
        for t in bound_times[1:]:
            if (t - refined_times[-1]) >= min_duration:
                refined_times.append(t)
            else:
                if t == bound_times[-1]:
                    refined_times[-1] = t

        sections = []
        avg_rms = np.mean(rms)
        
        for i in range(len(refined_times)-1):
            start = refined_times[i]
            end = refined_times[i+1]
            
            start_frame = librosa.time_to_frames(start, sr=sr)
            end_frame = librosa.time_to_frames(end, sr=sr)
            section_energy = np.mean(rms[start_frame:end_frame]) if start_frame < end_frame else 0
            
            if i == 0: label = "Intro"
            elif i == len(refined_times)-2: label = "Outro"
            elif section_energy > avg_rms * 1.15: label = "Chorus"
            elif section_energy < avg_rms * 0.85: label = "Verse"
            else: label = "Bridge"

            sections.append({
                "label": label,
                "start": round(start, 2),
                "end": round(end, 2)
            })
            
        return sections

    def _detect_key(self, chroma):
        pitch_classes = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B']
        chroma_sum = np.sum(chroma, axis=1)
        return f"{pitch_classes[np.argmax(chroma_sum)]} Major"

    def _detect_chords(self, chroma, sr):
        maj_template = [1, 0, 0, 0, 1, 0, 0, 1, 0, 0, 0, 0]
        min_template = [1, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 0]
        pitch_classes = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B']
        chords = []
        frames_per_seg = 30 
        for i in range(0, chroma.shape[1], frames_per_seg):
            segment = np.mean(chroma[:, i:i+frames_per_seg], axis=1)
            best_chord = "N.C."
            max_score = -1
            for root in range(12):
                maj_score = np.dot(segment, np.roll(maj_template, root))
                min_score = np.dot(segment, np.roll(min_template, root))
                if maj_score > max_score: max_score, best_chord = maj_score, pitch_classes[root]
                if min_score > max_score: max_score, best_chord = min_score, f"{pitch_classes[root]}m"
            chords.append({"time": round(librosa.frames_to_time(i, sr=sr), 2), "chord": best_chord})
        return chords

analyzer_instance = MusicAnalyzer()