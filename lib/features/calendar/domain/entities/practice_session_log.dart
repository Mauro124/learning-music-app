import 'package:meta/meta.dart';

import '../../../../core/domain/music_module.dart';

@immutable
class PracticeSessionLog {
  const PracticeSessionLog({
    required this.id,
    required this.dateIso,
    required this.module,
    required this.minutes,
    required this.accuracyPercent,
  });

  final String id;
  final String dateIso; // yyyy-MM-dd
  final MusicModule module;
  final int minutes;
  final int accuracyPercent;

  Map<String, dynamic> toJson() => {
    'id': id,
    'dateIso': dateIso,
    'module': module.name,
    'minutes': minutes,
    'accuracyPercent': accuracyPercent,
  };

  factory PracticeSessionLog.fromJson(Map<String, dynamic> json) {
    final moduleName = json['module'] as String? ?? 'rhythm';
    final module = MusicModule.values.firstWhere(
      (m) => m.name == moduleName,
      orElse: () => MusicModule.rhythm,
    );
    return PracticeSessionLog(
      id: json['id'] as String? ?? '',
      dateIso: json['dateIso'] as String? ?? '',
      module: module,
      minutes: (json['minutes'] as num?)?.toInt() ?? 5,
      accuracyPercent: (json['accuracyPercent'] as num?)?.toInt() ?? 100,
    );
  }
}
