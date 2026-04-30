import { useState, useEffect, useRef, useCallback } from 'react';
import { Filesystem, Directory } from '@capacitor/filesystem'; // Import Filesystem

export const useAudioMixer = () => {
    const audioCtx = useRef(null);
    const sources = useRef({});
    const gains = useRef({});
    const buffers = useRef({});

    const masterGain = useRef(null);

    const [isPlaying, setIsPlaying] = useState(false);
    const [currentTime, setCurrentTime] = useState(0);
    const [duration, setDuration] = useState(0);
    const [isLoading, setIsLoading] = useState(false);
    const [loadedCount, setLoadedCount] = useState(0);
    const [isRendering, setIsRendering] = useState(false);
    const [processingProgress, setProcessingProgress] = useState(0);

    // Refs for Logic (Instant Access)
    const isPlayingRef = useRef(false);
    const startTime = useRef(0);
    const pauseTime = useRef(0);
    const animationFrame = useRef(null);
    const loopState = useRef({ active: false, start: 0, end: 0 });
    const playbackRateRef = useRef(1.0);
    const startAtRef = useRef(0);
    const startOffsetRef = useRef(0);
    const pendingSeekRef = useRef(null);
    const seekRafRef = useRef(null);

    useEffect(() => {
        const AudioContext = window.AudioContext || window.webkitAudioContext;
        audioCtx.current = new AudioContext();

        masterGain.current = audioCtx.current.createGain();
        masterGain.current.connect(audioCtx.current.destination);

        if ('mediaSession' in navigator) {
            navigator.mediaSession.setActionHandler('play', play);
            navigator.mediaSession.setActionHandler('pause', pause);
        }

        return () => {
            if (audioCtx.current) audioCtx.current.close();
            if (animationFrame.current) cancelAnimationFrame(animationFrame.current);
        };
    }, []);

    const loadStems = async (stemsUrlMap) => {
        setIsLoading(true);
        setLoadedCount(0);
        setProcessingProgress(0); // Reset progress tracking
        pause();

        pauseTime.current = 0;
        setCurrentTime(0);
        loopState.current = { active: false, start: 0, end: 0 };
        buffers.current = {};
        const entries = Object.entries(stemsUrlMap);

        try {
            await Promise.all(entries.map(async ([name, url]) => {
                const res = await fetch(url, { headers: { 'ngrok-skip-browser-warning': 'true' } });
                const arrayBuffer = await res.arrayBuffer();
                const audioBuffer = await audioCtx.current.decodeAudioData(arrayBuffer);

                buffers.current[name] = audioBuffer;

                if (!gains.current[name]) {
                    const gain = audioCtx.current.createGain();
                    gain.connect(masterGain.current);
                    gains.current[name] = gain;
                }

                setLoadedCount(prev => {
                    const count = prev + 1;
                    // Calculate percentage based on total stems
                    setProcessingProgress(Math.round((count / entries.length) * 100));
                    return count;
                });
                setDuration(prev => Math.max(prev, audioBuffer.duration));
            }));
        } catch (err) {
            console.error("Audio Load Error:", err);
            alert("Failed to load audio stems. Check connection.");
        } finally {
            setIsLoading(false);
        }
    };

    const play = async () => {
        if (!audioCtx.current) return;
        if (audioCtx.current.state === 'suspended') {
            await audioCtx.current.resume();
        }

        startPlayback(pauseTime.current);
    };

    const pause = () => {
        if (!audioCtx.current) return;
        stopSources();
        const now = audioCtx.current.currentTime;
        pauseTime.current = getTrackTime(now);

        isPlayingRef.current = false;
        setIsPlaying(false);

        if (animationFrame.current) cancelAnimationFrame(animationFrame.current);
    };

    const stopSources = () => {
        Object.values(sources.current).forEach(node => {
            try { node.stop(); } catch (e) { }
        });
        sources.current = {};
    };

    const seek = (time) => {
        pendingSeekRef.current = Math.max(0, Math.min(time, duration || time));
        if (seekRafRef.current) return;

        seekRafRef.current = requestAnimationFrame(() => {
            const target = pendingSeekRef.current ?? 0;
            pendingSeekRef.current = null;
            seekRafRef.current = null;

            const wasPlaying = isPlayingRef.current;
            pause();
            pauseTime.current = target;
            setCurrentTime(target);

            if (wasPlaying) {
                startPlayback(target);
            }
        });
    };

    const setVolume = (name, val) => {
        if (gains.current[name]) {
            gains.current[name].gain.value = val;
        }
    };

    const setSpeed = (speed) => {
        playbackRateRef.current = speed;
        if (audioCtx.current) {
            const now = audioCtx.current.currentTime;
            const currentPos = getTrackTime(now);
            startAtRef.current = now;
            startOffsetRef.current = currentPos;
            pauseTime.current = currentPos;

            Object.values(sources.current).forEach(node => {
                try { node.playbackRate.setValueAtTime(speed, now); } catch (e) { }
            });
        }
    };

    const setLoop = (start, end, active) => {
        loopState.current = { start, end, active };
    };

    const tick = () => {
        if (!isPlayingRef.current) return;

        const now = audioCtx.current.currentTime;
        const trackTime = getTrackTime(now);

        if (loopState.current.active && loopState.current.end > 0) {
            if (trackTime >= loopState.current.end) {
                seek(loopState.current.start);
                return;
            }
        }

        if (trackTime >= duration) {
            pause();
            pauseTime.current = 0;
            setCurrentTime(0);
        } else {
            setCurrentTime(trackTime);
            animationFrame.current = requestAnimationFrame(tick);
        }
    };

    const getTrackTime = (now) => {
        const elapsed = now - startAtRef.current;
        const rate = playbackRateRef.current || 1.0;
        return Math.max(0, startOffsetRef.current + (elapsed * rate));
    };

    const startPlayback = (offset) => {
        stopSources();

        const now = audioCtx.current.currentTime;
        const startAt = now + 0.05;
        startAtRef.current = startAt;
        startOffsetRef.current = offset;
        startTime.current = startAt - offset;

        Object.entries(buffers.current).forEach(([name, buffer]) => {
            const source = audioCtx.current.createBufferSource();
            source.buffer = buffer;
            source.playbackRate.setValueAtTime(playbackRateRef.current, startAt);
            source.connect(gains.current[name]);
            source.start(startAt, offset);
            sources.current[name] = source;
        });

        isPlayingRef.current = true;
        setIsPlaying(true);

        if (animationFrame.current) cancelAnimationFrame(animationFrame.current);
        tick();
    };

    // --- CRASH-FREE EXPORT MIX ---
    const exportMix = async (stemsToInclude = []) => {
        if (!duration || Object.keys(buffers.current).length === 0) {
            alert("No audio loaded to export.");
            return;
        }

        setIsRendering(true);

        try {
            // 1. Create Offline Context
            const offlineCtx = new OfflineAudioContext(2, 44100 * duration, 44100);

            // 2. Reconstruct the mixing graph
            let addedCount = 0;

            Object.entries(buffers.current).forEach(([name, buffer]) => {
                if (stemsToInclude && stemsToInclude.length > 0 && !stemsToInclude.includes(name)) {
                    return; // Skip
                }

                const currentVol = gains.current[name]?.gain.value || 0;

                if (currentVol > 0) {
                    const source = offlineCtx.createBufferSource();
                    source.buffer = buffer;

                    const gain = offlineCtx.createGain();
                    gain.gain.value = currentVol;

                    source.connect(gain);
                    gain.connect(offlineCtx.destination);
                    source.start(0);
                    addedCount++;
                }
            });

            if (addedCount === 0) throw new Error("No active stems selected.");

            // 3. Render
            const renderedBuffer = await offlineCtx.startRendering();

            // 4. Efficient WAV Encoding (Using Blob, not String loop)
            const wavBlob = encodeWAV(renderedBuffer);

            // 5. Efficient Base64 Conversion (Using FileReader, not loop)
            const wavBase64 = await blobToBase64(wavBlob);

            // 6. Save to Filesystem
            const fileName = `MiniMoises_Mix_${Date.now()}.wav`;
            await Filesystem.writeFile({
                path: fileName,
                data: wavBase64,
                directory: Directory.Documents,
                recursive: true
            });

            alert(`Success! Saved to Documents/${fileName}`);

        } catch (err) {
            console.error("Export Failed:", err);
            alert(`Export Failed: ${err.message}`);
        } finally {
            setIsRendering(false);
        }
    };

    // Optimized WAV Encoder (Returns Blob)
    const encodeWAV = (audioBuffer) => {
        const numOfChan = audioBuffer.numberOfChannels;
        const length = audioBuffer.length * numOfChan * 2 + 44;
        const buffer = new ArrayBuffer(length);
        const view = new DataView(buffer);
        const channels = [];
        let offset = 0;
        let pos = 0;

        // Header
        setUint32(0x46464952); // "RIFF"
        setUint32(length - 8);
        setUint32(0x45564157); // "WAVE"
        setUint32(0x20746d66); // "fmt "
        setUint32(16);
        setUint16(1); // PCM
        setUint16(numOfChan);
        setUint32(audioBuffer.sampleRate);
        setUint32(audioBuffer.sampleRate * 2 * numOfChan);
        setUint16(numOfChan * 2);
        setUint16(16);
        setUint32(0x61746164); // "data"
        setUint32(length - pos - 4);

        // Interleave
        for (let i = 0; i < audioBuffer.numberOfChannels; i++)
            channels.push(audioBuffer.getChannelData(i));

        while (pos < audioBuffer.length) {
            for (let i = 0; i < numOfChan; i++) {
                let sample = Math.max(-1, Math.min(1, channels[i][pos]));
                sample = (sample < 0 ? sample * 32768 : sample * 32767) | 0;
                view.setInt16(44 + offset, sample, true);
                offset += 2;
            }
            pos++;
        }

        return new Blob([buffer], { type: "audio/wav" });

        function setUint16(data) { view.setUint16(pos, data, true); pos += 2; }
        function setUint32(data) { view.setUint32(pos, data, true); pos += 4; }
    };

    // Native Base64 Converter (Prevents Crash)
    const blobToBase64 = (blob) => {
        return new Promise((resolve, reject) => {
            const reader = new FileReader();
            reader.onloadend = () => {
                const base64String = reader.result.split(',')[1]; // Remove "data:audio/wav;base64," prefix
                resolve(base64String);
            };
            reader.onerror = reject;
            reader.readAsDataURL(blob);
        });
    };

    const updateProgress = (progress) => {
        setProcessingProgress(progress);
    };

    return {
        loadStems,
        play,
        pause,
        seek,
        setVolume,
        setSpeed,
        setLoop,
        exportMix,
        updateProgress,
        isPlaying,
        currentTime,
        duration,
        isLoading,
        isRendering,
        processingProgress,
        loadedCount,
        context: audioCtx.current,
        buffers: buffers.current
    };
};