class Song {
  final String id;
  final String title;
  final double bpm;
  final String key;
  final double duration;
  final int timeSignature;
  final Map<String, String> stems;
  final List<LyricWord> lyrics;
  final List<Chord> chords;
  final List<Section> sections;
  final bool isOffline;
  final String? createdAt;

  Song({
    required this.id,
    required this.title,
    required this.bpm,
    required this.key,
    required this.duration,
    this.timeSignature = 4,
    required this.stems,
    this.lyrics = const [],
    this.chords = const [],
    this.sections = const [],
    this.isOffline = false,
    this.createdAt,
  });

  factory Song.fromJson(Map<String, dynamic> json) {
    return Song(
      id: json['id'] as String,
      title: json['title'] as String? ?? 'Untitled',
      bpm: (json['bpm'] as num?)?.toDouble() ?? 120.0,
      key: json['key'] as String? ?? 'C Major',
      duration: (json['duration'] as num?)?.toDouble() ?? 0.0,
      timeSignature: json['time_signature'] as int? ?? 4,
      stems: Map<String, String>.from(json['stems'] as Map? ?? {}),
      lyrics:
          (json['lyrics'] as List?)
              ?.map((e) => LyricWord.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      chords:
          (json['chords'] as List?)
              ?.map((e) => Chord.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      sections:
          (json['sections'] as List?)
              ?.map((e) => Section.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      isOffline:
          (json['is_offline'] as bool?) ??
          (json['isOffline'] as bool?) ??
          false,
      createdAt: json['created_at'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'bpm': bpm,
      'key': key,
      'duration': duration,
      'time_signature': timeSignature,
      'stems': stems,
      'lyrics': lyrics.map((e) => e.toJson()).toList(),
      'chords': chords.map((e) => e.toJson()).toList(),
      'sections': sections.map((e) => e.toJson()).toList(),
      'is_offline': isOffline,
      'created_at': createdAt,
    };
  }

  Song copyWith({
    String? id,
    String? title,
    double? bpm,
    String? key,
    double? duration,
    int? timeSignature,
    Map<String, String>? stems,
    List<LyricWord>? lyrics,
    List<Chord>? chords,
    List<Section>? sections,
    bool? isOffline,
    String? createdAt,
  }) {
    return Song(
      id: id ?? this.id,
      title: title ?? this.title,
      bpm: bpm ?? this.bpm,
      key: key ?? this.key,
      duration: duration ?? this.duration,
      timeSignature: timeSignature ?? this.timeSignature,
      stems: stems ?? this.stems,
      lyrics: lyrics ?? this.lyrics,
      chords: chords ?? this.chords,
      sections: sections ?? this.sections,
      isOffline: isOffline ?? this.isOffline,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class LyricWord {
  final String text;
  final double start;
  final double end;

  LyricWord({required this.text, required this.start, required this.end});

  factory LyricWord.fromJson(Map<String, dynamic> json) {
    return LyricWord(
      text: json['text'] as String? ?? '',
      start: (json['start'] as num?)?.toDouble() ?? 0.0,
      end: (json['end'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {'text': text, 'start': start, 'end': end};

  LyricWord copyWith({String? text}) {
    return LyricWord(text: text ?? this.text, start: start, end: end);
  }
}

class Chord {
  final double time;
  final String chord;

  Chord({required this.time, required this.chord});

  factory Chord.fromJson(Map<String, dynamic> json) {
    return Chord(
      time: (json['time'] as num?)?.toDouble() ?? 0.0,
      chord: json['chord'] as String? ?? 'N.C.',
    );
  }

  Map<String, dynamic> toJson() => {'time': time, 'chord': chord};
}

class Section {
  final String label;
  final double start;
  final double end;

  Section({required this.label, required this.start, required this.end});

  factory Section.fromJson(Map<String, dynamic> json) {
    return Section(
      label: json['label'] as String? ?? 'Unknown',
      start: (json['start'] as num?)?.toDouble() ?? 0.0,
      end: (json['end'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {'label': label, 'start': start, 'end': end};
}
