import { Filesystem, Directory } from '@capacitor/filesystem';
import { Preferences } from '@capacitor/preferences';
import { Capacitor } from '@capacitor/core';

const SONGS_DIR = 'minimoises/songs';

// Helper to get a usable URL (e.g., capacitor://...)
const getUri = async (path) => {
    const uri = await Filesystem.getUri({
        directory: Directory.Data,
        path: path
    });
    return Capacitor.convertFileSrc(uri.uri);
};

export const downloadManager = {
    // 1. Check if a song is downloaded
    isSongCached: async (songId) => {
        try {
            // Check if the folder exists
            await Filesystem.stat({
                directory: Directory.Data,
                path: `${SONGS_DIR}/${songId}`
            });
            return true;
        } catch (e) {
            return false;
        }
    },

    // 2. Download a song (Audio + Data)
    downloadSong: async (song, onProgress) => {
        const stemNames = Object.keys(song.stems);
        const total = stemNames.length;
        let completed = 0;

        // Create directory
        try {
            await Filesystem.mkdir({
                directory: Directory.Data,
                path: `${SONGS_DIR}/${song.id}`,
                recursive: true
            });
        } catch (e) { }

        // A. Save Metadata (Lyrics, Chords, etc.)
        await Filesystem.writeFile({
            path: `${SONGS_DIR}/${song.id}/data.json`,
            data: JSON.stringify(song),
            directory: Directory.Data,
            encoding: 'utf8'
        });

        // B. Download Audio Stems
        const localUrls = {};
        for (const name of stemNames) {
            const url = song.stems[name];
            const path = `${SONGS_DIR}/${song.id}/${name}.mp3`;

            try {
                await Filesystem.downloadFile({
                    path: path,
                    directory: Directory.Data,
                    url: url
                });
                localUrls[name] = await getUri(path);

                completed++;
                if (onProgress) onProgress(completed / total);
            } catch (e) {
                console.error(`Failed to download ${name}`, e);
            }
        }

        // Save to "Offline Library" list
        await downloadManager.addToOfflineLibrary(song);
        return localUrls;
    },

    // 3. Load song from disk
    loadLocalSong: async (songId) => {
        // Read Metadata
        const file = await Filesystem.readFile({
            path: `${SONGS_DIR}/${songId}/data.json`,
            directory: Directory.Data,
            encoding: 'utf8'
        });
        const songData = JSON.parse(file.data);

        // Reconstruct local audio URLs
        const localStems = {};
        for (const name of Object.keys(songData.stems)) {
            localStems[name] = await getUri(`${SONGS_DIR}/${songId}/${name}.mp3`);
        }
        songData.stems = localStems;

        return songData;
    },

    // 4. Manage Offline List (Preferences)
    addToOfflineLibrary: async (song) => {
        const { value } = await Preferences.get({ key: 'offline_songs' });
        const currentList = value ? JSON.parse(value) : [];

        // Avoid duplicates
        const exists = currentList.find(s => s.id === song.id);
        if (!exists) {
            // Save only essential metadata for the list
            const summary = {
                id: song.id,
                title: song.title,
                bpm: song.bpm,
                key: song.key,
                stems: song.stems // placeholder count
            };
            currentList.push(summary);
            await Preferences.set({ key: 'offline_songs', value: JSON.stringify(currentList) });
        }
    },

    getOfflineLibrary: async () => {
        const { value } = await Preferences.get({ key: 'offline_songs' });
        return value ? JSON.parse(value) : [];
    },

    deleteSong: async (songId) => {
        // Remove files
        try {
            await Filesystem.rmdir({
                directory: Directory.Data,
                path: `${SONGS_DIR}/${songId}`,
                recursive: true
            });
        } catch (e) { }

        // Remove from list
        const list = await downloadManager.getOfflineLibrary();
        const newList = list.filter(s => s.id !== songId);
        await Preferences.set({ key: 'offline_songs', value: JSON.stringify(newList) });
    }
};