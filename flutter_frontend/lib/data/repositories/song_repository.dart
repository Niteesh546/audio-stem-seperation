import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/api_constants.dart';
import '../models/song.dart';

class SongRepository {
  late Dio _dio;
  String _baseUrl;

  SongRepository({String? baseUrl})
    : _baseUrl = baseUrl ?? ApiConstants.defaultApiUrl {
    _initDio();
  }

  void _initDio() {
    _dio = Dio(
      BaseOptions(
        baseUrl: _baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 120),
        sendTimeout: const Duration(seconds: 120),
        headers: ApiConstants.ngrokHeaders,
      ),
    );
  }

  String get baseUrl => _baseUrl;

  Future<void> updateBaseUrl(String newUrl) async {
    var sanitized = newUrl.trim();
    if (!sanitized.startsWith('http://') && !sanitized.startsWith('https://')) {
      final lower = sanitized.toLowerCase();
      final scheme = lower.contains('ngrok') ? 'https://' : 'http://';
      sanitized = '$scheme$sanitized';
    }
    _baseUrl = sanitized;
    _initDio();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('api_url', sanitized);
  }

  Future<String> loadSavedUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('api_url');
    if (saved != null && saved.isNotEmpty) {
      _baseUrl = saved;
      _initDio();
    }
    return _baseUrl;
  }

  /// Fetch all songs from backend
  Future<List<Song>> getSongs() async {
    final response = await _dio.get(ApiConstants.songs);
    final List<dynamic> data = response.data;
    return data.map((e) => Song.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Upload and process audio file
  Future<Song> processAudio(MultipartFile file, int stemCount) async {
    final formData = FormData.fromMap({
      'file': file,
      'stem_count': stemCount.toString(),
    });

    final response = await _dio.post(
      ApiConstants.process,
      data: formData,
      options: Options(receiveTimeout: const Duration(minutes: 10)),
    );

    return Song.fromJson(response.data as Map<String, dynamic>);
  }

  /// Delete a song
  Future<void> deleteSong(String songId) async {
    await _dio.delete(ApiConstants.songById(songId));
  }

  /// Update song data (lyrics, chords, etc.)
  Future<Song> updateSong(
    String songId, {
    List<LyricWord>? lyrics,
    List<Chord>? chords,
  }) async {
    final body = <String, dynamic>{};
    if (lyrics != null) body['lyrics'] = lyrics.map((e) => e.toJson()).toList();
    if (chords != null) body['chords'] = chords.map((e) => e.toJson()).toList();

    final response = await _dio.put(ApiConstants.songById(songId), data: body);
    return Song.fromJson(response.data as Map<String, dynamic>);
  }

  /// Pitch shift stems
  Future<Map<String, String>> shiftPitch(String songId, int semitones) async {
    final response = await _dio.get(
      ApiConstants.shift,
      queryParameters: {'song_id': songId, 'semitones': semitones},
      options: Options(receiveTimeout: const Duration(minutes: 5)),
    );
    final stems = response.data['stems'] as Map<String, dynamic>;
    return stems.map((k, v) => MapEntry(k, v.toString()));
  }

  /// Ask the backend to render a merged MP3 from the selected stems.
  Future<File> exportMix({
    required String songId,
    required String songTitle,
    required List<String> stems,
    int semitones = 0,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final fileName =
        '${songTitle.replaceAll(RegExp(r'[^A-Za-z0-9_.-]+'), '_')}_mix.mp3';
    final output = File('${tempDir.path}/$fileName');

    await _dio.download(
      ApiConstants.export,
      output.path,
      queryParameters: {
        'song_id': songId,
        'stems': stems,
        'semitones': semitones,
      },
      options: Options(receiveTimeout: const Duration(minutes: 5)),
    );

    return output;
  }

  Future<List<double>> getWaveform({
    required String songId,
    required String stem,
    int semitones = 0,
    int points = 120,
  }) async {
    final response = await _dio.get(
      ApiConstants.waveform,
      queryParameters: {
        'song_id': songId,
        'stem': stem,
        'semitones': semitones,
        'points': points,
      },
    );
    final values = response.data['waveform'] as List<dynamic>;
    return values.map((value) => (value as num).toDouble()).toList();
  }
}
