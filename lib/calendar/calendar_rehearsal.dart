import '../core/json/json_read.dart';

class CalendarRehearsal {
  const CalendarRehearsal({
    required this.id,
    required this.title,
    required this.ministryId,
    required this.ministryName,
    required this.start,
    required this.end,
  });

  final int id;
  final String title;
  final int ministryId;
  final String ministryName;
  final DateTime start;
  final DateTime end;

  bool overlapsDay(DateTime day) {
    final dayStart = DateTime(day.year, day.month, day.day);
    final dayEnd = dayStart.add(const Duration(days: 1));
    return start.isBefore(dayEnd) && end.isAfter(dayStart);
  }

  factory CalendarRehearsal.fromJson(Map<String, dynamic> json) {
    return CalendarRehearsal(
      id: readInt(json['id']),
      title: readString(json['title']) ?? 'Ensayo',
      ministryId: readInt(json['ministry_id']),
      ministryName: readString(json['ministry_name']) ?? '',
      start: readDateRequired(json['start']),
      end: readDateRequired(json['end']),
    );
  }
}

String formatIsoDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}
