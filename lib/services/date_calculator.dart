import '../models/event.dart';

DateTime eventDateForYear(FamilyEvent event, int year) {
  if (event.date.month == DateTime.february &&
      event.date.day == 29 &&
      DateTime(year, DateTime.february, 29).month != DateTime.february) {
    return DateTime(year, DateTime.february, 28);
  }
  return DateTime(year, event.date.month, event.date.day);
}

DateTime nextOccurrence(FamilyEvent event, {DateTime? from}) {
  final today = from ?? DateTime.now();
  final normalizedToday = DateTime(today.year, today.month, today.day);
  var next = eventDateForYear(event, today.year);
  if (next.isBefore(normalizedToday)) {
    next = eventDateForYear(event, today.year + 1);
  }
  return next;
}

int daysUntilNextOccurrence(FamilyEvent event, {DateTime? from}) {
  final today = from ?? DateTime.now();
  final normalizedToday = DateTime(today.year, today.month, today.day);
  return nextOccurrence(event, from: today).difference(normalizedToday).inDays;
}

DateTime firstReminderDate(
  FamilyEvent event, {
  required bool onEventDay,
  DateTime? from,
}) {
  final now = from ?? DateTime.now();
  var occurrence = nextOccurrence(event, from: now);
  if (!onEventDay) occurrence = occurrence.subtract(const Duration(days: 1));
  var reminder = DateTime(
    occurrence.year,
    occurrence.month,
    occurrence.day,
    event.reminderHour,
    event.reminderMinute,
  );
  if (!reminder.isAfter(now)) {
    var nextYear = eventDateForYear(event, occurrence.year + 1);
    if (!onEventDay) nextYear = nextYear.subtract(const Duration(days: 1));
    reminder = DateTime(
      nextYear.year,
      nextYear.month,
      nextYear.day,
      event.reminderHour,
      event.reminderMinute,
    );
  }
  return reminder;
}
