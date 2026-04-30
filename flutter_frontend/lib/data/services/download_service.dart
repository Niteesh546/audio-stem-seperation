import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/api_constants.dart';
import '../models/song.dart';

class DownloadService {
  static const _offlineSongIdsKey = 'soundforge_offline_song_ids';
  static const _songsDirName = 'soundforge_songs';

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(minutes: 5),
      headers: ApiConstants.ngrokHeaders,
    ),
  );

  Future<bool> isSongCached(String songId) async {
    final dir = await _songDirectory(songId);
    final dataFile = File('${dir.path}/data.json');
    return dir.existsSync() && dataFile.existsSync();
  }

  Future<Song> downloadSong(
    Song song, {
    void Function(double progress)? onProgress,
  }) async {
    final dir = await _songDirectory(song.id);
    await dir.create(recursive: true);

    final stems = <String, String>{};
    final entries = song.stems.entries.toList();
    var completed = 0;

    for (final entry in entries) {
      final localFile = File('${dir.path}/${_safeStemName(entry.key)}.mp3');
      await _writeStem(entry.value, localFile);
      stems[entry.key] = localFile.path;
      completed++;
      onProgress?.call(entries.isEmpty ? 1 : completed / entries.length);
    }

    final localSong = song.copyWith(stems: stems, isOffline: true);
    await File(
      '${dir.path}/data.json',
    ).writeAsString(jsonEncode(localSong.toJson()), flush: true);
    await _addOfflineSongId(song.id);

    return localSong;
  }

  Future<Song> loadLocalSong(String songId) async {
    final dir = await _songDirectory(songId);
    final file = File('${dir.path}/data.json');
    final data = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    return Song.fromJson(data).copyWith(isOffline: true);
  }

  Future<void> saveSongData(Song song) async {
    if (!await isSongCached(song.id)) return;
    final local = await loadLocalSong(song.id);
    final updated = song.copyWith(stems: local.stems, isOffline: true);
    final dir = await _songDirectory(song.id);
    await File(
      '${dir.path}/data.json',
    ).writeAsString(jsonEncode(updated.toJson()), flush: true);
  }

  Future<List<Song>> getOfflineLibrary() async {
    final ids = await _offlineSongIds();
    final songs = <Song>[];
    final staleIds = <String>[];

    for (final id in ids) {
      try {
        songs.add(await loadLocalSong(id));
      } catch (_) {
        staleIds.add(id);
      }
    }

    if (staleIds.isNotEmpty) {
      final fresh = ids.where((id) => !staleIds.contains(id)).toList();
      await _saveOfflineSongIds(fresh);
    }

    return songs;
  }

  Future<void> deleteSong(String songId) async {
    final dir = await _songDirectory(songId);
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }

    final ids = await _offlineSongIds();
    await _saveOfflineSongIds(ids.where((id) => id != songId).toList());
  }

  Future<List<File>> prepareStemFiles(
    Song song,
    Iterable<String> stemNames,
  ) async {
    final tempDir = await getTemporaryDirectory();
    final files = <File>[];

    for (final name in stemNames) {
      final source = song.stems[name];
      if (source == null) continue;

      if (_isRemote(source)) {
        final file = File(
          '${tempDir.path}/${_safeFileName(song.title)}_${_safeStemName(name)}.mp3',
        );
        await _dio.download(source, file.path);
        files.add(file);
      } else {
        final uri = Uri.tryParse(source);
        final file = uri != null && uri.scheme == 'file'
            ? File.fromUri(uri)
            : File(source);
        if (await file.exists()) files.add(file);
      }
    }

    return files;
  }

  Future<File> downloadUrlToTempFile(String url, String fileName) async {
    final tempDir = await getTemporaryDirectory();
    final file = File('${tempDir.path}/${_safeFileName(fileName)}');
    await _dio.download(url, file.path);
    return file;
  }

  Future<void> _writeStem(String source, File destination) async {
    if (_isRemote(source)) {
      await _dio.download(source, destination.path);
      return;
    }

    final uri = Uri.tryParse(source);
    final sourceFile = uri != null && uri.scheme == 'file'
        ? File.fromUri(uri)
        : File(source);
    await sourceFile.copy(destination.path);
  }

  Future<Directory> _songDirectory(String songId) async {
    final appDir = await getApplicationDocumentsDirectory();
    return Directory('${appDir.path}/$_songsDirName/$songId');
  }

  Future<List<String>> _offlineSongIds() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = prefs.getString(_offlineSongIdsKey);
    if (encoded == null || encoded.isEmpty) return [];
    final values = jsonDecode(encoded) as List<dynamic>;
    return values.map((value) => value.toString()).toList();
  }

  Future<void> _addOfflineSongId(String songId) async {
    final ids = await _offlineSongIds();
    if (!ids.contains(songId)) ids.add(songId);
    await _saveOfflineSongIds(ids);
  }

  Future<void> _saveOfflineSongIds(List<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_offlineSongIdsKey, jsonEncode(ids));
  }

  bool _isRemote(String value) =>
      value.startsWith('http://') || value.startsWith('https://');

  String _safeStemName(String value) =>
      value.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_').toLowerCase();

  String _safeFileName(String value) {
    final cleaned = value.replaceAll(RegExp(r'[^A-Za-z0-9_.-]+'), '_');
    return cleaned.isEmpty ? 'soundforge_export.mp3' : cleaned;
  }
}
