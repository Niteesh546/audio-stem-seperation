import React, { useState, useEffect, useRef, memo, useCallback, useMemo } from 'react';
import { useAudioMixer } from './hooks/useAudioMixer';
import { downloadManager } from './utils/downloadManager';
import { KeepAwake } from '@capacitor-community/keep-awake';
import { Haptics, ImpactStyle } from '@capacitor/haptics';
import { Play, Pause, Music, Mic2, Disc, Layers, Loader2, Volume2, VolumeX, Settings2, AlignLeft, Grid, Gauge, Zap, MoveVertical, Home, Piano, Guitar, Edit3, Trash2, LayoutGrid, ChevronRight, Repeat, Download, Cloud, CheckCircle, Link2, X, Gamepad2, Minimize2, Maximize2, ChevronUp, Wifi, WifiOff, RefreshCw } from 'lucide-react';
import clsx from 'clsx';
import { motion, AnimatePresence } from 'framer-motion';

// ⚠️ UPDATE NGROK URL
const API_URL = "https://lavern-shaglike-causally.ngrok-free.dev";

const normalizeApiUrl = (rawUrl) => {
  if (!rawUrl) return API_URL;
  let next = rawUrl.trim();
  if (!next.startsWith("http://") && !next.startsWith("https://")) {
    const lower = next.toLowerCase();
    const scheme = lower.includes("ngrok") ? "https://" : "http://";
    next = `${scheme}${next}`;
  }
  return next;
};

// --- UTILS ---
const formatTime = (s) => {
  const min = Math.floor(s / 60);
  const sec = Math.floor(s % 60);
  return `${min}:${sec < 10 ? '0' : ''}${sec}`;
};

const transposeKey = (originalKey, semitones) => {
  if (!originalKey) return "";
  const notes = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'];
  const parts = originalKey.split(' ');
  const root = parts[0];
  const suffix = parts.slice(1).join(' ');
  let index = notes.indexOf(root);
  if (index === -1) return originalKey;
  let newIndex = (index + semitones) % 12;
  if (newIndex < 0) newIndex += 12;
  return `${notes[newIndex]} ${suffix}`;
};

const triggerHaptic = async () => {
  try { await Haptics.impact({ style: ImpactStyle.Light }); } catch (e) { }
};

// --- COMPONENTS ---

// 1. YEEZY STYLE STEM PLAYER
const YeezyMixer = ({ stems, mixer, onClose }) => {
  const [volumes, setVolumes] = useState({});

  useEffect(() => {
    const initialVols = {};
    Object.keys(stems).forEach(key => initialVols[key] = 1.0);
    setVolumes(initialVols);
  }, [stems]);

  const handleSlide = (stemName, value) => {
    const newVol = Math.max(0, Math.min(1, value));
    setVolumes(prev => ({ ...prev, [stemName]: newVol }));
    mixer.setVolume(stemName, newVol);
    if (newVol === 0 || newVol === 1) triggerHaptic();
  };

  const map = useMemo(() => {
    const keys = Object.keys(stems);
    return {
      top: keys.find(k => k === 'vocals') || keys[0],
      bottom: keys.find(k => k === 'bass') || keys[1],
      left: keys.find(k => k === 'drums') || keys[2],
      right: keys.find(k => !['vocals', 'bass', 'drums'].includes(k)) || keys[3] || 'other'
    };
  }, [stems]);

  const colors = { top: '#f472b6', bottom: '#facc15', left: '#60a5fa', right: '#a78bfa' };

  const handleTouch = (e, direction) => {
    const rect = e.currentTarget.getBoundingClientRect();
    const touch = e.touches[0] || e.changedTouches[0];
    let pct = 0;

    if (direction === 'top') pct = 1 - ((touch.clientY - rect.top) / rect.height);
    if (direction === 'bottom') pct = (touch.clientY - rect.top) / rect.height;
    if (direction === 'left') pct = 1 - ((touch.clientX - rect.left) / rect.width);
    if (direction === 'right') pct = (touch.clientX - rect.left) / rect.width;

    handleSlide(map[direction], pct);
  };

  return (
    <motion.div
      initial={{ opacity: 0, scale: 0.95 }} animate={{ opacity: 1, scale: 1 }} exit={{ opacity: 0, scale: 1.05 }}
      className="fixed inset-0 z-[200] bg-black flex flex-col items-center justify-center overflow-hidden touch-none"
    >
      <div className="absolute inset-0 bg-[radial-gradient(circle_at_center,_var(--tw-gradient-stops))] from-gray-900 via-black to-black opacity-80 pointer-events-none" />

      <button onClick={onClose} className="absolute top-6 right-6 p-4 bg-white/5 rounded-full text-white/50 hover:text-white hover:bg-white/10 z-50 transition-all"><X size={24} /></button>

      <h2 className="absolute top-12 text-xs font-bold tracking-[0.8em] text-white/20 uppercase z-10 pointer-events-none">STEM PLAYER</h2>

      <div className="relative w-[360px] h-[360px]">
        {['top', 'bottom', 'left', 'right'].map(dir => {
          const stemName = map[dir];
          if (!stemName) return null;
          const vol = volumes[stemName] || 0;
          const color = colors[dir];

          const armBaseClass = "absolute bg-white/5 backdrop-blur-xl border border-white/10 shadow-2xl overflow-hidden cursor-pointer";
          const layoutStyles = {
            top: "top-0 left-1/2 -translate-x-1/2 w-20 h-[140px] rounded-b-none rounded-t-full origin-bottom",
            bottom: "bottom-0 left-1/2 -translate-x-1/2 w-20 h-[140px] rounded-t-none rounded-b-full origin-top",
            left: "left-0 top-1/2 -translate-y-1/2 h-20 w-[140px] rounded-r-none rounded-l-full origin-right",
            right: "right-0 top-1/2 -translate-y-1/2 h-20 w-[140px] rounded-l-none rounded-r-full origin-left"
          }[dir];

          return (
            <div
              key={dir}
              onTouchMove={(e) => handleTouch(e, dir)}
              onTouchStart={(e) => handleTouch(e, dir)}
              className={clsx(armBaseClass, layoutStyles)}
            >
              <motion.div
                className="absolute inset-0 w-full h-full"
                style={{
                  background: `linear-gradient(to ${dir === 'top' ? 'top' : dir === 'bottom' ? 'bottom' : dir === 'left' ? 'left' : 'right'}, ${color}20, ${color})`,
                  opacity: 0.3 + (vol * 0.7),
                  boxShadow: `0 0 ${vol * 40}px ${color}40`
                }}
                animate={{
                  [dir === 'top' || dir === 'bottom' ? 'height' : 'width']: `${vol * 100}%`,
                  [dir === 'top' ? 'bottom' : dir === 'bottom' ? 'top' : dir === 'left' ? 'right' : 'left']: 0
                }}
                transition={{ type: 'spring', stiffness: 400, damping: 25 }}
              />
              <span className={clsx(
                "absolute text-[10px] font-black text-white/80 uppercase tracking-widest pointer-events-none mix-blend-overlay z-20",
                dir === 'top' && "bottom-4 left-1/2 -translate-x-1/2",
                dir === 'bottom' && "top-4 left-1/2 -translate-x-1/2",
                dir === 'left' && "right-4 top-1/2 -translate-y-1/2 -rotate-90",
                dir === 'right' && "left-4 top-1/2 -translate-y-1/2 rotate-90",
              )}>
                {stemName}
              </span>
            </div>
          );
        })}

        <div className="absolute top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 w-24 h-24 z-30">
          <motion.div
            animate={{ scale: mixer.isPlaying ? [1, 1.1, 1] : 1 }}
            transition={{ repeat: Infinity, duration: 2, ease: "easeInOut" }}
            className="absolute inset-0 rounded-full border border-white/10 bg-black/80 backdrop-blur-xl shadow-[0_0_50px_rgba(255,255,255,0.1)]"
          />
          <button
            className="absolute inset-0 w-full h-full flex items-center justify-center rounded-full active:scale-90 transition-transform z-40 group"
            onClick={() => { triggerHaptic(); mixer.isPlaying ? mixer.pause() : mixer.play(); }}
          >
            {mixer.isPlaying ? (
              <Pause fill="white" size={32} className="text-white drop-shadow-[0_0_10px_rgba(255,255,255,0.8)]" />
            ) : (
              <Play fill="white" size={32} className="ml-1 text-white drop-shadow-[0_0_10px_rgba(255,255,255,0.8)]" />
            )}
          </button>
        </div>
      </div>

      <p className="absolute bottom-12 text-white/30 text-xs font-mono tracking-widest animate-pulse pointer-events-none">TOUCH TO MIX</p>
    </motion.div>
  );
};


const CustomModal = ({ title, message, inputValue, onConfirm, onCancel, isInput = false, isDanger = false }) => {
  const [val, setVal] = useState(inputValue || "");
  return (
    <div className="fixed inset-0 z-[300] flex items-center justify-center bg-black/80 backdrop-blur-sm p-6">
      <motion.div initial={{ scale: 0.9, opacity: 0 }} animate={{ scale: 1, opacity: 1 }} className="bg-studio-800 border border-white/10 w-full max-w-sm rounded-3xl p-6 shadow-2xl">
        <h3 className="text-xl font-bold text-white mb-2">{title}</h3>
        {message && <p className="text-gray-400 mb-6 text-sm">{message}</p>}
        {isInput && (<input autoFocus type="text" value={val} onChange={(e) => setVal(e.target.value)} className="w-full bg-black/50 border border-white/20 rounded-xl p-4 text-white mb-6 focus:outline-none focus:border-studio-accent" />)}
        <div className="flex gap-3">
          <button onClick={onCancel} className="flex-1 py-3 rounded-xl font-bold text-gray-400 hover:bg-white/5 transition-colors">Cancel</button>
          <button onClick={() => { triggerHaptic(); onConfirm(isInput ? val : true); }} className={clsx("flex-1 py-3 rounded-xl font-bold text-white shadow-lg", isDanger ? "bg-red-500" : "bg-studio-accent")}>{isDanger ? "Delete" : "Save"}</button>
        </div>
      </motion.div>
    </div>
  );
};

const WaveformCanvas = memo(({ buffer, color, progress }) => {
  const canvasRef = useRef(null);
  useEffect(() => {
    if (!canvasRef.current || !buffer) return;
    const canvas = canvasRef.current;
    const ctx = canvas.getContext('2d');
    const width = canvas.width;
    const height = canvas.height;
    const data = buffer.getChannelData(0);
    const step = Math.ceil(data.length / width);
    const amp = height / 2;
    ctx.clearRect(0, 0, width, height);
    ctx.fillStyle = color;
    ctx.globalAlpha = 0.5;
    for (let i = 0; i < width; i++) {
      let min = 1.0; let max = -1.0;
      for (let j = 0; j < step; j++) {
        const datum = data[(i * step) + j];
        if (datum < min) min = datum; if (datum > max) max = datum;
      }
      const h = Math.max(1, (max - min) * amp);
      const y = (1 + min) * amp;
      ctx.fillRect(i, y, 1, h);
    }
  }, [buffer, color]);
  return (
    <div className="absolute inset-0 w-full h-full pointer-events-none z-0 opacity-50">
      <canvas ref={canvasRef} width={300} height={60} className="w-full h-full" />
      <div className="absolute inset-0 bg-black/50 transition-transform duration-100 ease-linear origin-left" style={{ transform: `scaleX(${1 - progress})`, transformOrigin: 'right' }} />
    </div>
  );
});

const SectionPills = ({ sections, currentTime, onSeek, onLoopSection, activeLoopSection }) => {
  if (!sections || sections.length === 0) return null;
  const scrollRef = useRef(null);
  useEffect(() => {
    const activeEl = scrollRef.current?.querySelector('.active-pill');
    if (activeEl) activeEl.scrollIntoView({ behavior: 'smooth', block: 'nearest', inline: 'center' });
  }, [currentTime]);
  return (
    <div ref={scrollRef} className="flex gap-2 overflow-x-auto pb-3 px-6 no-scrollbar snap-x mask-gradient">
      {sections.map((sec, i) => {
        const isActive = currentTime >= sec.start && currentTime < sec.end;
        const isLooped = activeLoopSection === i;
        return (
          <button
            key={i}
            onClick={() => { triggerHaptic(); onSeek(sec.start); }}
            onDoubleClick={() => { triggerHaptic(); onLoopSection(sec.start, sec.end, i); }}
            className={clsx(
              "flex-none px-5 py-2 rounded-full text-xs font-bold transition-all snap-center whitespace-nowrap border",
              isActive || isLooped ? "active-pill bg-white text-black border-white shadow-lg scale-105" : "bg-transparent text-gray-400 border-white/10 hover:border-white/30",
              isLooped && "ring-2 ring-studio-accent ring-offset-2 ring-offset-black"
            )}
          >
            {sec.label} {isLooped && "🔁"}
          </button>
        )
      })}
    </div>
  );
};

const SmartChordGrid = memo(({ chords, lyrics, bpm, currentTime, duration, timeSignature = 4, onSeek, onEditChord, showLyrics }) => {
  const scrollRef = useRef(null);
  const gridData = useMemo(() => {
    if (!bpm || !duration) return [];
    const safeChords = chords || [];
    const safeLyrics = lyrics || [];
    const beatsPerMeasure = timeSignature || 4;
    const secondsPerBeat = 60 / bpm;
    const secondsPerMeasure = secondsPerBeat * beatsPerMeasure;
    const totalMeasures = Math.ceil(duration / secondsPerMeasure);
    const measures = [];
    let previousChord = null;

    for (let m = 0; m < totalMeasures; m++) {
      const measureStart = m * secondsPerMeasure;
      const measureEnd = measureStart + secondsPerMeasure;
      const beats = new Array(beatsPerMeasure).fill(null);

      for (let b = 0; b < beatsPerMeasure; b++) {
        const beatTime = measureStart + (b * secondsPerBeat);
        const activeChordObj = safeChords.reduce((prev, curr) => {
          return (Math.abs(curr.time - beatTime) < Math.abs(prev.time - beatTime) ? curr : prev);
        }, safeChords[0]);

        let displayChord = null;
        let actualChord = null;

        if (activeChordObj && Math.abs(activeChordObj.time - beatTime) < secondsPerBeat) {
          actualChord = activeChordObj.chord;
          if (actualChord !== previousChord) {
            displayChord = actualChord;
            previousChord = actualChord;
          }
        }
        beats[b] = { chord: displayChord, actualChord: actualChord, beatIndex: b, time: beatTime };
      }

      let measureLyrics = [];
      if (showLyrics) {
        measureLyrics = safeLyrics.filter(word => word.start >= measureStart && word.start < measureEnd);
      }
      measures.push({ index: m, start: measureStart, end: measureEnd, beats, lyrics: measureLyrics });
    }
    return measures;
  }, [chords, lyrics, bpm, duration, timeSignature, showLyrics]);

  const activeMeasureIndex = useMemo(() => {
    return gridData.findIndex(m => currentTime >= m.start && currentTime < m.end);
  }, [gridData, currentTime]);

  useEffect(() => {
    if (activeMeasureIndex !== -1 && scrollRef.current) {
      const activeEl = scrollRef.current.children[activeMeasureIndex];
      if (activeEl) {
        activeEl.scrollIntoView({ behavior: "smooth", block: "center" });
      }
    }
  }, [activeMeasureIndex]);

  const handleLongPress = (e, beatObj, time) => {
    e.preventDefault(); e.stopPropagation();
    const currentChord = beatObj?.actualChord || "N.C.";
    const newChord = prompt("Edit Chord:", currentChord);
    if (newChord !== null && newChord !== currentChord) { onEditChord(time, newChord); }
  };

  return (
    <div ref={scrollRef} className="h-full overflow-y-auto px-4 py-10 pb-64 space-y-6">
      {gridData.map((measure, idx) => {
        const isActive = idx === activeMeasureIndex;
        const activeBeatIndex = isActive ? Math.floor((currentTime - measure.start) / ((measure.end - measure.start) / measure.beats.length)) : -1;

        return (
          <div key={measure.index} onClick={() => onSeek(measure.start)}
            className={clsx("relative p-3 rounded-2xl transition-all duration-300 cursor-pointer border", isActive ? "active-measure bg-white/5 border-studio-accent/50" : "border-transparent hover:bg-white/5")}>
            <div className="absolute -left-2 top-4 text-[10px] text-gray-600 w-4 text-right font-mono">{measure.index + 1}</div>
            <div className="flex gap-2 mb-1">
              {measure.beats.map((beatObj, i) => (
                <div key={i} onContextMenu={(e) => handleLongPress(e, beatObj, beatObj.time)}
                  className={clsx("flex-1 h-14 rounded-xl flex items-center justify-center border border-white/5 relative overflow-hidden transition-colors",
                    (isActive && activeBeatIndex === i) ? "bg-studio-accent text-white shadow-[0_0_20px_rgba(99,102,241,0.5)] scale-105 z-10 border-white/50" : "bg-white/5"
                  )}>
                  {beatObj?.chord ? <span className="text-xl font-bold tracking-wide">{beatObj.chord}</span> : <div className="w-1.5 h-1.5 rounded-full bg-white/10" />}
                </div>
              ))}
            </div>
            {showLyrics && measure.lyrics.length > 0 && (
              <div className="text-center px-1 pt-2">
                <p className="text-base font-medium leading-tight text-gray-400">
                  {measure.lyrics.map((w, i) => (
                    <span key={i} className={clsx("mx-1 transition-colors duration-200", currentTime >= w.start ? "text-white font-bold drop-shadow-md" : "")}>{w.text}</span>
                  ))}
                </p>
              </div>
            )}
          </div>
        );
      })}
    </div>
  );
});

const LyricsView = memo(({ lyrics, currentTime, onSeek, onEditLyric }) => {
  const scrollRef = useRef(null);
  const safeLyrics = lyrics || [];

  const activeIndex = useMemo(() => safeLyrics.findIndex(w => currentTime >= w.start && currentTime <= w.end), [safeLyrics, currentTime]);

  useEffect(() => {
    if (scrollRef.current && activeIndex !== -1) {
      const activeEl = scrollRef.current.children[activeIndex];
      if (activeEl) activeEl.scrollIntoView({ behavior: "smooth", block: "center" });
    }
  }, [activeIndex]);

  const handleLongPress = (e, index, text) => {
    e.preventDefault(); e.stopPropagation();
    const newText = prompt("Edit Lyric:", text);
    if (newText !== null && newText !== text) onEditLyric(index, newText);
  };

  return (
    <div ref={scrollRef} className="h-full overflow-y-auto px-8 py-10 text-center space-y-10 pb-64 select-none">
      {safeLyrics.length === 0 ? <p className="text-gray-500 mt-20">No lyrics available.</p> :
        safeLyrics.map((word, i) => (
          <span key={i} onClick={() => onSeek(word.start)} onContextMenu={(e) => handleLongPress(e, i, word.text)}
            className={clsx("transition-all duration-300 mx-1.5 inline-block cursor-pointer",
              (i === activeIndex)
                ? "active-word text-white scale-125 text-3xl font-black drop-shadow-[0_0_15px_rgba(255,255,255,0.4)]"
                : currentTime > word.end ? "text-gray-400 text-xl font-medium opacity-60" : "text-gray-600 text-xl font-medium")}>
            {word.text}
          </span>
        ))
      }
    </div>
  );
});

const StemRow = memo(({ name, isMuted, onToggleMute, onSolo, audioBuffer, progress }) => {
  const getIcon = () => {
    switch (name) {
      case 'vocals': return <Mic2 size={20} className="text-pink-400" />;
      case 'drums': return <Disc size={20} className="text-blue-400" />;
      case 'bass': return <Music size={20} className="text-yellow-400" />;
      case 'piano': return <Piano size={20} className="text-red-400" />;
      case 'guitar': return <Guitar size={20} className="text-green-400" />;
      default: return <Layers size={20} className="text-purple-400" />;
    }
  };
  const getColor = () => { switch (name) { case 'vocals': return '#f472b6'; case 'drums': return '#60a5fa'; case 'bass': return '#facc15'; default: return '#a78bfa'; } }
  return (
    <div className="bg-white/5 backdrop-blur-sm border border-white/10 rounded-2xl p-3 mb-2 flex items-center justify-between active:bg-white/10 transition-colors relative overflow-hidden h-[76px]">
      {audioBuffer && <WaveformCanvas buffer={audioBuffer} color={getColor()} progress={progress} />}
      <div className="flex items-center gap-3 z-10 pl-1">
        <div className={clsx("p-2.5 rounded-xl transition-colors bg-black/40 backdrop-blur-md shadow-sm", isMuted ? "opacity-50" : "")}>{getIcon()}</div>
        <span className={clsx("font-bold capitalize text-sm shadow-black drop-shadow-md tracking-wide", isMuted ? "text-gray-500" : "text-white")}>{name}</span>
      </div>
      <button onClick={() => { triggerHaptic(); onToggleMute(name); }} onContextMenu={(e) => { e.preventDefault(); triggerHaptic(); onSolo(name); }}
        className={clsx("w-11 h-11 rounded-full flex items-center justify-center transition-all z-10 mr-1", isMuted ? "bg-white/5 text-gray-500 hover:bg-white/10" : "bg-studio-accent text-white shadow-lg shadow-indigo-500/30 hover:scale-105")}>
        {isMuted ? <VolumeX size={18} /> : <Volume2 size={18} />}
      </button>
    </div>
  );
});

// --- MAIN APP ---
export default function App() {
  const [view, setView] = useState('home');
  const [songs, setSongs] = useState([]);
  const [offlineSongs, setOfflineSongs] = useState([]);
  const [projectData, setProjectData] = useState(null);
  const [mutedStems, setMutedStems] = useState({});
  const [isUploading, setIsUploading] = useState(false);
  const [stemOption, setStemOption] = useState(4);
  const [downloadingId, setDownloadingId] = useState(null);

  const [showTools, setShowTools] = useState(false);
  const [showStemPlayer, setShowStemPlayer] = useState(false);
  const [activeTab, setActiveTab] = useState('mixer');
  const [playbackSpeed, setPlaybackSpeed] = useState(1.0);
  const [pitchShift, setPitchShift] = useState(0);
  const [isShifting, setIsShifting] = useState(false);
  const [isMetronomeOn, setIsMetronomeOn] = useState(false);
  const [loopState, setLoopState] = useState('off');
  const [loopPoints, setLoopPoints] = useState({ start: 0, end: 0 });
  const [activeLoopSection, setActiveLoopSection] = useState(null);
  const [apiUrl, setApiUrl] = useState(() => normalizeApiUrl(localStorage.getItem('minimoises_api_url') || API_URL));
  const [showUrlModal, setShowUrlModal] = useState(false);
  const [modal, setModal] = useState(null);
  const [isOnline, setIsOnline] = useState(true); // New State for Connectivity UI

  const mixer = useAudioMixer();

  // --- WAKE LOCK ---
  useEffect(() => { const toggleWakeLock = async () => { try { if (view === 'studio') await KeepAwake.keepAwake(); else await KeepAwake.allowSleep(); } catch (e) { } }; toggleWakeLock(); }, [view]);
  const nextNoteTimeRef = useRef(0); const timerIDRef = useRef(null);
  const scheduleNote = useCallback((time) => { if (!mixer.context) return; const osc = mixer.context.createOscillator(); const gain = mixer.context.createGain(); osc.frequency.value = 1000; gain.gain.value = 0.3; osc.connect(gain); gain.connect(mixer.context.destination); osc.start(time); osc.stop(time + 0.05); }, [mixer.context]);
  const scheduler = useCallback(() => { if (!projectData?.bpm || !mixer.context) return; while (nextNoteTimeRef.current < mixer.context.currentTime + 0.1) { scheduleNote(nextNoteTimeRef.current); const secondsPerBeat = (60.0 / projectData.bpm) / playbackSpeed; nextNoteTimeRef.current += secondsPerBeat; } timerIDRef.current = requestAnimationFrame(scheduler); }, [projectData, mixer.context, scheduleNote, playbackSpeed]);
  useEffect(() => { if (mixer.isPlaying && isMetronomeOn) { if (!timerIDRef.current && mixer.context) { nextNoteTimeRef.current = mixer.context.currentTime + 0.05; scheduler(); } } else { if (timerIDRef.current) { cancelAnimationFrame(timerIDRef.current); timerIDRef.current = null; } } return () => { if (timerIDRef.current) cancelAnimationFrame(timerIDRef.current); }; }, [mixer.isPlaying, isMetronomeOn, scheduler, mixer.context]);

  // --- FIXED REFRESH LOGIC ---
  const refreshLibrary = async () => {
    let offline = [];
    try {
      offline = await downloadManager.getOfflineLibrary() || [];
    } catch (e) { }
    setOfflineSongs(offline);

    try {
      const res = await fetch(`${apiUrl}/songs`, { headers: { 'ngrok-skip-browser-warning': 'true' } });
      if (!res.ok) throw new Error("Network");
      const cloud = await res.json();

      const mergedMap = new Map();
      cloud.forEach(s => mergedMap.set(s.id, { ...s, isOffline: false }));
      offline.forEach(s => {
        if (mergedMap.has(s.id)) {
          mergedMap.get(s.id).isOffline = true;
        } else {
          mergedMap.set(s.id, { ...s, isOffline: true });
        }
      });
      setSongs(Array.from(mergedMap.values()));
      setIsOnline(true);
    } catch (err) {
      setSongs(offline.map(s => ({ ...s, isOffline: true })));
      setIsOnline(false);
    }
  };
  // Fix: Add view to dependency array so it reloads when navigating back
  useEffect(() => { refreshLibrary(); }, [view, apiUrl]);

  const handleSaveUrl = (newUrl) => { const next = normalizeApiUrl(newUrl); localStorage.setItem('minimoises_api_url', next); setApiUrl(next); setModal(null); };
  const loadProject = async (song) => { const isCached = await downloadManager.isSongCached(song.id); let dataToLoad = song; if (isCached) { try { dataToLoad = await downloadManager.loadLocalSong(song.id); } catch (e) { } } if (!dataToLoad.stems) return; setProjectData(dataToLoad); setMutedStems({}); setPitchShift(0); setPlaybackSpeed(1.0); setIsMetronomeOn(false); setActiveTab('mixer'); setView('studio'); await mixer.loadStems(dataToLoad.stems); };
  const handleDownloadSong = async (e, song) => { e.stopPropagation(); if (downloadingId) return; setDownloadingId(song.id); try { await downloadManager.downloadSong(song, (p) => { }); await refreshLibrary(); } catch (err) { } finally { setDownloadingId(null); } };
  const handleDeleteSong = (e, id) => { e.stopPropagation(); setModal({ type: 'delete', data: id }); };
  const confirmDelete = async () => { if (modal?.data) { try { await fetch(`${apiUrl}/songs/${modal.data}`, { method: 'DELETE', headers: { 'ngrok-skip-browser-warning': 'true' } }); await downloadManager.deleteSong(modal.data); refreshLibrary(); } catch (e) { } } setModal(null); };
  const toggleMute = (name) => { const isNowMuted = !mutedStems[name]; setMutedStems(prev => ({ ...prev, [name]: isNowMuted })); mixer.setVolume(name, isNowMuted ? 0 : 1); };
  const handleUpload = async (e) => { const file = e.target.files[0]; if (!file) return; setIsUploading(true); const formData = new FormData(); formData.append('file', file); formData.append('stem_count', stemOption); try { const res = await fetch(`${apiUrl}/process`, { method: 'POST', body: formData, headers: { 'ngrok-skip-browser-warning': 'true' } }); loadProject(await res.json()); } catch (e) { alert(e); } finally { setIsUploading(false); } };
  const changePitch = async (semitones) => { if (!projectData?.id) return; setPitchShift(semitones); setIsShifting(true); mixer.pause(); try { const res = await fetch(`${apiUrl}/shift?song_id=${projectData.id}&semitones=${semitones}`, { headers: { 'ngrok-skip-browser-warning': 'true' } }); if (!res.ok) throw new Error("Shift failed"); const data = await res.json(); if (!data.stems) throw new Error("No stems returned"); await mixer.loadStems(data.stems); setProjectData(prev => ({ ...prev, stems: data.stems })); } catch (err) { setPitchShift(0); } finally { setIsShifting(false); } };
  const handleLoopToggle = () => { triggerHaptic(); if (loopState === 'off') { setLoopState('a'); setLoopPoints({ start: mixer.currentTime, end: 0 }); } else if (loopState === 'a') { setLoopState('active'); setLoopPoints(prev => { const newEnd = mixer.currentTime; const start = Math.min(prev.start, newEnd); const end = Math.max(prev.start, newEnd); mixer.setLoop(start, end, true); return { start, end }; }); } else { setLoopState('off'); mixer.setLoop(0, 0, false); setActiveLoopSection(null); } };
  const handleSectionLoop = (start, end, index) => { if (activeLoopSection === index) { setLoopState('off'); mixer.setLoop(0, 0, false); setActiveLoopSection(null); } else { setLoopState('active'); setLoopPoints({ start, end }); mixer.setLoop(start, end, true); mixer.seek(start); setActiveLoopSection(index); } };
  const triggerEditLyric = (index, text) => setModal({ type: 'editLyric', data: { index, text } });
  const triggerEditChord = (beatObj, time) => setModal({ type: 'editChord', data: { time, text: beatObj?.actualChord || "N.C." } });
  const confirmEditLyric = async (newText) => { const { index } = modal.data; const updatedLyrics = [...projectData.lyrics]; updatedLyrics[index].text = newText; setProjectData(prev => ({ ...prev, lyrics: updatedLyrics })); try { await fetch(`${apiUrl}/songs/${projectData.id}`, { method: 'PUT', headers: { 'Content-Type': 'application/json', 'ngrok-skip-browser-warning': 'true' }, body: JSON.stringify({ lyrics: updatedLyrics }) }); } catch (e) { } setModal(null); };
  const confirmEditChord = async (newChord) => { const { time } = modal.data; const updatedChords = [...projectData.chords]; const existingIndex = updatedChords.findIndex(c => Math.abs(c.time - time) < 0.1); if (existingIndex >= 0) { updatedChords[existingIndex].chord = newChord; } else { updatedChords.push({ time, chord: newChord }); updatedChords.sort((a, b) => a.time - b.time); } setProjectData(prev => ({ ...prev, chords: updatedChords })); try { await fetch(`${apiUrl}/songs/${projectData.id}`, { method: 'PUT', headers: { 'Content-Type': 'application/json', 'ngrok-skip-browser-warning': 'true' }, body: JSON.stringify({ chords: updatedChords }) }); } catch (e) { } setModal(null); };
  const toggleTab = (tab) => { triggerHaptic(); if (activeTab === tab) { setActiveTab('mixer'); } else if ((activeTab === 'lyrics' && tab === 'chords') || (activeTab === 'chords' && tab === 'lyrics')) { setActiveTab('combined'); } else if (activeTab === 'combined') { setActiveTab(tab); } else { setActiveTab(tab); } };
  const toggleSolo = (name) => { const isCurrentlySoloed = !mutedStems[name] && Object.keys(projectData.stems).every(k => k === name ? !mutedStems[k] : mutedStems[k]); const newMuted = {}; Object.keys(projectData.stems).forEach(k => { if (isCurrentlySoloed) { newMuted[k] = false; mixer.setVolume(k, 1); } else { const shouldMute = k !== name; newMuted[k] = shouldMute; mixer.setVolume(k, shouldMute ? 0 : 1); } }); setMutedStems(newMuted); };
  const handleExportClick = () => { if (!mixer.isLoading) setModal({ type: 'export', data: projectData.stems }); };
  const handleDownloadIndividual = (selectedStems) => { selectedStems.forEach(stemName => { const url = projectData.stems[stemName]; if (!url) return; const a = document.createElement('a'); a.href = url; a.download = `${projectData.title}_${stemName}.mp3`; a.click(); }); };
  const handleMergeDownload = (selectedStems) => { mixer.exportMix(selectedStems); };
  const ExportModal = ({ stems, onDownloadIndividual, onMerge, onClose }) => { const [selected, setSelected] = useState(Object.keys(stems)); const toggleSelection = (stem) => setSelected(prev => prev.includes(stem) ? prev.filter(s => s !== stem) : [...prev, stem]); return (<div className="fixed inset-0 z-[100] flex items-end sm:items-center justify-center bg-black/80 backdrop-blur-sm p-4"><motion.div initial={{ y: 100 }} animate={{ y: 0 }} className="bg-studio-800 w-full max-w-sm rounded-3xl p-6 border border-white/10 shadow-2xl"><h3 className="text-xl font-bold text-white mb-4 flex items-center gap-2"><Download size={20} /> Export Stems</h3><div className="space-y-2 mb-6 max-h-60 overflow-y-auto">{Object.keys(stems).map(stem => (<div key={stem} onClick={() => toggleSelection(stem)} className={clsx("flex items-center justify-between p-3 rounded-xl border cursor-pointer transition-all", selected.includes(stem) ? "bg-studio-accent/20 border-studio-accent" : "bg-black/20 border-white/5")}><span className="capitalize font-bold">{stem}</span>{selected.includes(stem) && <CheckCircle size={18} className="text-studio-accent" />}</div>))}</div><div className="space-y-3">{selected.length > 1 && (<button onClick={() => { onMerge(selected); onClose(); }} className="w-full py-3 bg-studio-accent rounded-xl font-bold text-white shadow-lg flex items-center justify-center gap-2"><Layers size={18} /> Merge & Download ({selected.length})</button>)}<button onClick={() => { onDownloadIndividual(selected); onClose(); }} className={clsx("w-full py-3 rounded-xl font-bold border border-white/10 hover:bg-white/5 flex items-center justify-center gap-2", selected.length <= 1 ? "bg-studio-accent text-white border-transparent" : "text-gray-300")}>{selected.length > 1 ? "Download Individually" : "Download File"}</button><button onClick={onClose} className="w-full py-3 text-gray-500 font-bold">Cancel</button></div></motion.div></div>); };

  if (view === 'home') {
    return (
      <div className="min-h-screen bg-black text-white p-6">
        <header className="mt-10 mb-8 px-2 flex justify-between items-end">
          <div>
            <h1 className="text-4xl font-black tracking-tighter mb-1 bg-clip-text text-transparent bg-gradient-to-r from-white to-gray-400">Library</h1>
            <div className="flex items-center gap-2">
              <p className="text-gray-500 font-medium">Your Studio Sessions</p>
              {/* Connection Status Indicator */}
              {!isOnline && <span className="bg-red-500/20 text-red-500 text-[10px] px-2 py-0.5 rounded-full font-bold flex items-center gap-1"><WifiOff size={10} /> Offline</span>}
              {isOnline && <span className="bg-green-500/20 text-green-500 text-[10px] px-2 py-0.5 rounded-full font-bold flex items-center gap-1"><Wifi size={10} /> Connected</span>}
            </div>
          </div>
          <div className="flex gap-2">
            <button onClick={refreshLibrary} className="p-2 bg-studio-800 rounded-full text-gray-400 hover:text-white"><RefreshCw size={20} /></button>
            <button onClick={() => setModal({ type: 'url' })} className="p-2 bg-studio-800 rounded-full text-gray-400 hover:text-white"><Link2 size={20} /></button>
          </div>
        </header>
        {modal?.type === 'url' && <CustomModal title="Server Connection" message="Paste your server URL (ngrok or local):" inputValue={apiUrl} isInput={true} onConfirm={handleSaveUrl} onCancel={() => setModal(null)} />}
        {modal?.type === 'delete' && <CustomModal title="Delete Song?" message="This action cannot be undone." isDanger={true} onConfirm={confirmDelete} onCancel={() => setModal(null)} />}
        <div className="bg-studio-800 rounded-3xl p-8 mb-8 relative overflow-hidden shadow-2xl border border-white/5">
          {/* Ambient Glow */}<div className="absolute -top-10 -right-10 w-40 h-40 bg-studio-accent/20 blur-[60px] rounded-full pointer-events-none" />
          {isUploading ? <div className="flex flex-col items-center py-10"><Loader2 className="w-12 h-12 animate-spin text-studio-accent mb-6" /><p className="font-bold text-lg">Processing Stems...</p></div> : (<div className="text-center relative z-10"><div className="w-16 h-16 bg-studio-accent rounded-2xl flex items-center justify-center mx-auto mb-6 shadow-lg shadow-indigo-500/30"><Layers size={32} className="text-white" /></div><h2 className="text-2xl font-bold mb-2">New Project</h2><div className="flex gap-3 mb-6 justify-center"><button onClick={() => setStemOption(4)} className={clsx("px-6 py-2 rounded-full font-bold text-sm transition-colors border", stemOption === 4 ? "bg-white text-black border-white" : "bg-transparent text-gray-400 border-gray-700")}>4 Stems</button><button onClick={() => setStemOption(6)} className={clsx("px-6 py-2 rounded-full font-bold text-sm transition-colors border", stemOption === 6 ? "bg-white text-black border-white" : "bg-transparent text-gray-400 border-gray-700")}>6 Stems</button></div><input type="file" accept="audio/*" className="hidden" id="upload" onChange={handleUpload} /><label htmlFor="upload" className="block w-full py-4 bg-studio-900 hover:bg-black border border-white/10 text-white rounded-xl font-bold cursor-pointer transition-colors">Select Audio File</label></div>)}
        </div>
        <div className="space-y-3 pb-20">{songs.map(song => (<div key={song.id} onClick={() => loadProject(song)} className="bg-studio-900/50 border border-white/5 p-4 rounded-2xl flex items-center gap-4 active:bg-studio-800 transition-colors relative"><div className="w-14 h-14 bg-studio-800 rounded-xl flex flex-col items-center justify-center border border-white/5"><span className="text-xs text-gray-500 font-bold">BPM</span><span className="text-lg font-black text-white">{Math.round(song.bpm)}</span></div><div className="flex-1 min-w-0"><h3 className="font-bold truncate text-lg text-gray-200">{song.title}</h3><div className="flex gap-2 text-xs text-gray-500 mt-1 font-medium"><span className="bg-white/5 px-2 py-0.5 rounded">{song.key}</span>{song.isOffline ? <span className="bg-green-500/20 text-green-400 px-2 py-0.5 rounded flex items-center gap-1"><CheckCircle size={10} /> Saved</span> : <span className="bg-white/5 px-2 py-0.5 rounded flex items-center gap-1"><Cloud size={10} /> Cloud</span>}</div></div><div className="flex gap-2">{!song.isOffline && <button onClick={(e) => handleDownloadSong(e, song)} disabled={downloadingId === song.id} className="p-3 bg-white/5 rounded-full text-studio-accent hover:bg-white/10">{downloadingId === song.id ? <Loader2 size={18} className="animate-spin" /> : <Download size={18} />}</button>}<button onClick={(e) => handleDeleteSong(e, song.id)} className="p-3 bg-white/5 rounded-full text-gray-500 hover:text-red-400"><Trash2 size={18} /></button></div></div>))}</div>
      </div>
    );
  }

  return (
    <div className="h-screen bg-black text-white flex flex-col overflow-hidden">
      {/* Ambient Background */}<div className="fixed inset-0 bg-gradient-radial from-studio-accent/10 to-black/0 pointer-events-none z-0" />

      {/* Modals */}
      <AnimatePresence>{showStemPlayer && projectData && <YeezyMixer stems={projectData.stems} mixer={mixer} onClose={() => setShowStemPlayer(false)} />}</AnimatePresence>
      {modal?.type === 'editLyric' && <CustomModal title="Edit Lyric" inputValue={modal.data.text} isInput={true} onConfirm={confirmEditLyric} onCancel={() => setModal(null)} />}
      {modal?.type === 'editChord' && <CustomModal title="Edit Chord" inputValue={modal.data.text} isInput={true} onConfirm={confirmEditChord} onCancel={() => setModal(null)} />}
      {modal?.type === 'export' && <ExportModal stems={modal.data} onDownloadIndividual={handleDownloadIndividual} onMerge={handleMergeDownload} onClose={() => setModal(null)} />}
      {modal?.type === 'url' && <CustomModal title="Server Connection" message="Paste your server URL (ngrok or local):" inputValue={apiUrl} isInput={true} onConfirm={handleSaveUrl} onCancel={() => setModal(null)} />}
      {modal?.type === 'delete' && <CustomModal title="Delete Song?" message="This action cannot be undone." isDanger={true} onConfirm={confirmDelete} onCancel={() => setModal(null)} />}

      {/* Header */}
      <header className="pt-12 pb-2 px-6 flex justify-between items-center bg-black/80 backdrop-blur-md z-20 border-b border-white/5">
        <button onClick={() => { mixer.pause(); setView('home'); }} className="p-3 bg-studio-900 rounded-full text-gray-400 hover:text-white"><Home size={20} /></button>
        <div className="text-center">
          <h1 className="font-bold truncate w-40 text-gray-200">{projectData.title}</h1>
          <div className="flex justify-center gap-2 text-[10px] text-gray-500 mt-1 font-bold tracking-wide"><span className="bg-studio-900 px-2 py-0.5 rounded border border-white/5">{projectData.key}</span><span className="bg-studio-900 px-2 py-0.5 rounded border border-white/5">{Math.round(projectData.bpm)} BPM</span></div>
        </div>
        <div className="flex gap-2"><button onClick={handleExportClick} disabled={mixer.isRendering} className={clsx("p-3 rounded-full hover:bg-white/10", mixer.isRendering ? "animate-pulse bg-studio-accent" : "bg-white/5")}><Download size={20} /></button><button onClick={() => setShowTools(!showTools)} className={clsx("p-3 rounded-full transition-colors", showTools ? "bg-studio-accent text-white" : "bg-studio-900 text-gray-400")}><Settings2 size={20} /></button></div>
      </header>

      <AnimatePresence>
        {showTools && (
          <motion.div initial={{ height: 0 }} animate={{ height: 'auto' }} exit={{ height: 0 }} className="bg-studio-900/95 backdrop-blur-xl border-b border-white/5 z-20 overflow-hidden">
            <div className="p-6 flex flex-col gap-6">
              <div className="flex justify-between items-center"><div className="flex gap-2 text-gray-400 font-medium"><Gauge size={20} /> Speed</div><div className="flex gap-1 bg-black/40 p-1 rounded-lg">{[0.75, 1.0, 1.25, 1.5].map(s => (<button key={s} onClick={() => { mixer.setSpeed(s); setPlaybackSpeed(s); triggerHaptic(); }} className={clsx("px-3 py-1.5 rounded-md text-xs font-bold transition-all", playbackSpeed === s ? "bg-studio-accent text-white shadow-lg" : "text-gray-500 hover:text-gray-300")}>{s}x</button>))}</div></div>
              <div className="flex justify-between items-center"><div className="flex items-center gap-2 text-gray-400 font-medium"><MoveVertical size={20} /> Pitch <span className="text-studio-accent ml-1 text-xs bg-studio-accent/10 px-1.5 py-0.5 rounded">{transposeKey(projectData?.key, pitchShift)}</span></div><div className="flex items-center gap-3 bg-black/40 p-1 rounded-lg"><button onClick={() => changePitch(pitchShift - 1)} className="w-8 h-8 rounded bg-studio-800 hover:bg-studio-700 flex items-center justify-center font-bold text-lg">-</button><span className="w-6 text-center font-mono font-bold">{pitchShift}</span><button onClick={() => changePitch(pitchShift + 1)} className="w-8 h-8 rounded bg-studio-800 hover:bg-studio-700 flex items-center justify-center font-bold text-lg">+</button></div></div>
              <div className="flex justify-between items-center"><div className="flex items-center gap-2 text-gray-400 font-medium"><Zap size={20} /> Metronome</div><button onClick={() => { setIsMetronomeOn(!isMetronomeOn); triggerHaptic(); }} className={clsx("w-12 h-7 rounded-full relative transition-colors duration-300", isMetronomeOn ? "bg-white" : "bg-studio-800 border border-white/10")}><div className={clsx("absolute top-1 w-5 h-5 rounded-full shadow-md transition-all duration-300", isMetronomeOn ? "left-6 bg-black" : "left-1 bg-gray-500")} /></button></div>
            </div>
          </motion.div>
        )}
      </AnimatePresence>

      <div className="flex-1 overflow-y-auto p-4 pb-44 space-y-6 relative z-10">
        <div className="sticky top-0 z-10 bg-black/80 backdrop-blur-xl pt-2 pb-4 -mx-4 px-4 border-b border-white/5"><SectionPills sections={projectData.sections} currentTime={mixer.currentTime} onSeek={mixer.seek} onLoopSection={handleSectionLoop} activeLoopSection={activeLoopSection} /></div>
        {mixer.isLoading ? (<div className="text-center py-20 animate-pulse"><Loader2 className="w-12 h-12 animate-spin mx-auto text-studio-accent mb-4" /><p className="text-gray-500 font-medium tracking-wide">{isShifting ? "Shifting Pitch..." : `Loading Stems (${mixer.loadedCount}/${Object.keys(projectData.stems).length})...`}</p></div>) : (
          <div className="min-h-[300px]">
            <motion.div layout className="space-y-2" initial={{ opacity: 0 }} animate={{ opacity: 1 }}>
              {activeTab === 'mixer' && Object.keys(projectData.stems).map(name => (<StemRow key={name} name={name} isMuted={mutedStems[name]} onToggleMute={toggleMute} onSolo={toggleSolo} audioBuffer={mixer.buffers[name]} progress={projectData.duration ? mixer.currentTime / projectData.duration : 0} />))}
            </motion.div>
            {activeTab === 'lyrics' && <LyricsView lyrics={projectData.lyrics} currentTime={mixer.currentTime} onSeek={mixer.seek} onEditLyric={triggerEditLyric} />}
            {(activeTab === 'chords' || activeTab === 'combined') && <SmartChordGrid chords={projectData.chords} lyrics={projectData.lyrics} bpm={projectData.bpm} duration={projectData.duration} currentTime={mixer.currentTime} timeSignature={projectData.time_signature} onSeek={mixer.seek} onEditChord={triggerEditChord} showLyrics={activeTab === 'combined'} />}
          </div>
        )}
      </div>

      <div className="absolute bottom-0 w-full bg-black/90 backdrop-blur-xl border-t border-white/10 pb-10 pt-6 px-6 rounded-t-[2.5rem] z-30 shadow-[0_-10px_40px_rgba(0,0,0,0.7)]">
        <div className="flex items-center gap-4 mb-6"><span className="text-[10px] font-mono text-gray-500 font-bold w-8">{formatTime(mixer.currentTime)}</span><div className="flex-1 relative h-8 flex items-center group">{loopState !== 'off' && (<div className="absolute h-1.5 bg-green-500/50 rounded-full pointer-events-none z-0" style={{ left: `${(loopPoints.start / (projectData?.duration || 1)) * 100}%`, width: `${((Math.max(loopPoints.end || mixer.currentTime, loopPoints.start) - loopPoints.start) / (projectData?.duration || 1)) * 100}%` }} />)}<div className="absolute w-full h-1.5 bg-studio-800 rounded-full group-hover:h-2 transition-all" /><div className="absolute h-1.5 bg-studio-accent rounded-full pointer-events-none group-hover:h-2 transition-all" style={{ width: `${(projectData?.duration ? (mixer.currentTime / projectData.duration) * 100 : 0)}%` }} /><input type="range" min="0" max={projectData?.duration || 0} step="0.01" value={mixer.currentTime} onChange={(e) => mixer.seek(parseFloat(e.target.value))} className="absolute w-full h-1.5 bg-transparent rounded-full appearance-none accent-white cursor-pointer z-10" /></div><span className="text-[10px] font-mono text-gray-500 font-bold w-8 text-right">{formatTime(projectData?.duration || 0)}</span></div>
        <div className="flex items-center justify-between max-w-sm mx-auto px-4">
          <button onClick={() => toggleTab('lyrics')} className={clsx("p-3 rounded-2xl transition-all duration-300", (activeTab === 'lyrics' || activeTab === 'combined') ? "bg-white text-black scale-110 shadow-lg" : "text-gray-500 hover:text-white hover:bg-white/5")}><AlignLeft size={24} strokeWidth={2.5} /></button>
          <button onClick={() => mixer.seek(mixer.currentTime - 10)} className="text-gray-500 hover:text-white p-2"><ChevronRight size={28} className="rotate-180" /></button>
          <button onClick={() => { triggerHaptic(); mixer.isPlaying ? mixer.pause() : mixer.play(); }} disabled={mixer.isLoading} className={clsx("w-20 h-20 rounded-full flex items-center justify-center shadow-2xl active:scale-95 transition-all duration-300 mx-4", mixer.isLoading ? "bg-studio-800 opacity-50" : "bg-white text-black hover:scale-105")}>{mixer.isPlaying ? <Pause fill="black" size={36} /> : <Play fill="black" size={36} className="ml-1.5" />}</button>
          <button onClick={() => mixer.seek(mixer.currentTime + 10)} className="text-gray-500 hover:text-white p-2"><ChevronRight size={28} /></button>
          <button onClick={() => toggleTab('chords')} className={clsx("p-3 rounded-2xl transition-all duration-300", (activeTab === 'chords' || activeTab === 'combined') ? "bg-white text-black scale-110 shadow-lg" : "text-gray-500 hover:text-white hover:bg-white/5")}><Grid size={24} strokeWidth={2.5} /></button>
        </div>
        <div className="flex justify-between items-center px-2 mt-6">
          <button onClick={() => setShowStemPlayer(true)} className="p-3 rounded-full bg-studio-800 text-studio-accent hover:bg-studio-700 transition-colors border border-white/10 shadow-lg flex items-center gap-2 text-xs font-bold tracking-widest uppercase"><Gamepad2 size={18} /> Stem Player</button>
          <button onClick={handleLoopToggle} className={clsx("p-3 rounded-full shadow-lg border transition-all", loopState === 'active' ? "bg-studio-accent text-white border-studio-accent" : loopState === 'a' ? "bg-studio-800 text-green-400 border-green-500 animate-pulse" : "bg-studio-800 text-gray-500 border-white/5 hover:text-white")}>{loopState === 'a' ? "Set B" : <Repeat size={20} />}</button>
        </div>
      </div>
    </div>
  );
}