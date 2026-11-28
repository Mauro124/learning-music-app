import 'package:meta/meta.dart';

@immutable
class StudyGoalItem {
  const StudyGoalItem({
    required this.id,
    required this.title,
    required this.dateIso,
    required this.completed,
    this.reminderTime,
  });

  final String id;
  final String title;
  final String dateIso;
  final bool completed;
  final String? reminderTime; // HH:mm

  int get notificationId => id.hashCode & 0x7fffffff;

  StudyGoalItem copyWith({bool? completed}) {
    return StudyGoalItem(
      id: id,
      title: title,
      dateIso: dateIso,
      completed: completed ?? this.completed,
      reminderTime: reminderTime,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'dateIso': dateIso,
    'completed': completed,
    'reminderTime': reminderTime,
  };

  factory StudyGoalItem.fromJson(Map<String, dynamic> json) {
    return StudyGoalItem(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      dateIso: json['dateIso'] as String? ?? '',
      completed: json['completed'] as bool? ?? false,
      reminderTime: json['reminderTime'] as String?,
    );
  }
}
