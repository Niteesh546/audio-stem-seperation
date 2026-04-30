import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sound_forge/app.dart';
import 'package:sound_forge/data/models/song.dart';
import 'package:sound_forge/data/repositories/song_repository.dart';
import 'package:sound_forge/presentation/providers/providers.dart';

void main() {
  testWidgets('App builds', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          songRepositoryProvider.overrideWithValue(_FakeSongRepository()),
        ],
        child: const SoundForgeApp(),
      ),
    );
    expect(find.text('SoundForge'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}

class _FakeSongRepository extends SongRepository {
  _FakeSongRepository() : super(baseUrl: 'http://localhost');

  @override
  Future<String> loadSavedUrl() async => baseUrl;

  @override
  Future<List<Song>> getSongs() async => [];
}
