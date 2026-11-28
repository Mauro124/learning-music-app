import 'dart:convert';
import 'dart:math' as math;

import 'package:meta/meta.dart';

enum ChallengeKind { rhythm, melodic }

@immutable
class PeerChallenge {
  const PeerChallenge({
    required this.code,
    required this.title,
    required this.authorName,
    required this.message,
    required this.kind,
    required this.meterOrKeyLabel,
    required this.bpm,
    required this.maxListens,
    required this.payloadIds,
    this.voiceCount = 1,
    this.bars = 2,
    this.harmonicAccompaniment = false,
    this.timeLimitSeconds,
    this.voicePayloads = const <List<String>>[],
    this.listensUsed = 0,
    this.completedAccuracy,
    this.completedSeconds,
  });

  final String code;
  final String title;
  final String authorName;
  final String message;
  final ChallengeKind kind;
  final String meterOrKeyLabel;
  final int bpm;
  final int? maxListens;
  final int voiceCount;
  final int bars;
  final bool harmonicAccompaniment;
  final int? timeLimitSeconds;

  /// Voz 1 (compatibilidad directa). Si `voicePayloads` no está vacío, tiene todas las voces.
  final List<String> payloadIds;
  final List<List<String>> voicePayloads;
  final int listensUsed;
  final int? completedAccuracy;
  final int? completedSeconds;

  bool get isCompleted => completedAccuracy != null;

  List<List<String>> get resolvedVoices =>
      voicePayloads.isNotEmpty ? voicePayloads : <List<String>>[payloadIds];

  PeerChallenge copyWith({
    int? listensUsed,
    int? completedAccuracy,
    int? completedSeconds,
  }) {
    return PeerChallenge(
      code: code,
      title: title,
      authorName: authorName,
      message: message,
      kind: kind,
      meterOrKeyLabel: meterOrKeyLabel,
      bpm: bpm,
      maxListens: maxListens,
      payloadIds: payloadIds,
      voiceCount: voiceCount,
      bars: bars,
      harmonicAccompaniment: harmonicAccompaniment,
      timeLimitSeconds: timeLimitSeconds,
      voicePayloads: voicePayloads,
      listensUsed: listensUsed ?? this.listensUsed,
      completedAccuracy: completedAccuracy ?? this.completedAccuracy,
      completedSeconds: completedSeconds ?? this.completedSeconds,
    );
  }

  Map<String, dynamic> toJson() => {
    'code': code,
    'title': title,
    'authorName': authorName,
    'message': message,
    'kind': kind.name,
    'meterOrKeyLabel': meterOrKeyLabel,
    'bpm': bpm,
    'maxListens': maxListens,
    'voiceCount': voiceCount,
    'bars': bars,
    'harmonicAccompaniment': harmonicAccompaniment,
    'timeLimitSeconds': timeLimitSeconds,
    'payloadIds': payloadIds,
    'voicePayloads': voicePayloads,
    'listensUsed': listensUsed,
    'completedAccuracy': completedAccuracy,
    'completedSeconds': completedSeconds,
  };

  factory PeerChallenge.fromJson(Map<String, dynamic> json) {
    final kindStr = json['kind'] as String? ?? 'rhythm';
    final kind = kindStr == 'melodic'
        ? ChallengeKind.melodic
        : ChallengeKind.rhythm;

    final rawVoices = json['voicePayloads'] as List<dynamic>?;
    final parsedVoices = rawVoices == null
        ? const <List<String>>[]
        : rawVoices
              .map(
                (v) => (v as List<dynamic>).map((e) => e.toString()).toList(),
              )
              .toList();

    return PeerChallenge(
      code: json['code'] as String? ?? 'SOL-000',
      title: json['title'] as String? ?? 'Desafío musical',
      authorName: json['authorName'] as String? ?? 'Compañero',
      message: json['message'] as String? ?? '',
      kind: kind,
      meterOrKeyLabel: json['meterOrKeyLabel'] as String? ?? '4/4',
      bpm: (json['bpm'] as num?)?.toInt() ?? 76,
      maxListens: (json['maxListens'] as num?)?.toInt(),
      voiceCount: (json['voiceCount'] as num?)?.toInt() ?? 1,
      bars: (json['bars'] as num?)?.toInt() ?? 2,
      harmonicAccompaniment: json['harmonicAccompaniment'] as bool? ?? false,
      timeLimitSeconds: (json['timeLimitSeconds'] as num?)?.toInt(),
      payloadIds: (json['payloadIds'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      voicePayloads: parsedVoices,
      listensUsed: (json['listensUsed'] as num?)?.toInt() ?? 0,
      completedAccuracy: (json['completedAccuracy'] as num?)?.toInt(),
      completedSeconds: (json['completedSeconds'] as num?)?.toInt(),
    );
  }

  String encodeToBase64Url() {
    final raw = jsonEncode(toJson());
    return base64UrlEncode(utf8.encode(raw));
  }

  String get shareLink => 'audioperspectiva://challenge/${encodeToBase64Url()}';

  static PeerChallenge? decodeFromCodeOrLink(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;

    var token = trimmed;
    const prefix = 'audioperspectiva://challenge/';
    if (token.startsWith(prefix)) {
      token = token.substring(prefix.length);
    }

    try {
      final decoded = utf8.decode(base64Url.decode(token));
      final map = jsonDecode(decoded) as Map<String, dynamic>;
      return PeerChallenge.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  static String generateShortCode(math.Random random) {
    const syllables = ['SOL', 'DO', 'LA', 'MI', 'FA', 'RE'];
    final prefix = syllables[random.nextInt(syllables.length)];
    final num = 100 + random.nextInt(900);
    return '$prefix-$num';
  }
}
