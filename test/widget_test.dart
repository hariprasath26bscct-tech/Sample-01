import 'package:flutter_test/flutter_test.dart';
import 'package:notifydesk/models/event.dart';
import 'package:notifydesk/services/call_service.dart';
import 'package:notifydesk/services/date_calculator.dart';

FamilyEvent _event({DateTime? date}) => FamilyEvent(
  id: 7,
  name: 'Meena',
  relationship: 'Aunt',
  type: 'Birthday',
  date: date ?? DateTime(2000, 6, 14),
  phoneNumber: '+91 98765 43210',
  reminderHour: 9,
  reminderMinute: 30,
  reminderChoice: 'both',
);

void main() {
  test('finds today and next yearly occurrence', () {
    final event = _event();
    expect(daysUntilNextOccurrence(event, from: DateTime(2026, 6, 14, 18)), 0);
    expect(
      nextOccurrence(event, from: DateTime(2026, 6, 15)),
      DateTime(2027, 6, 14),
    );
  });

  test('observes February 29 on February 28 in non-leap years', () {
    final leapEvent = _event(date: DateTime(2000, 2, 29));
    expect(
      nextOccurrence(leapEvent, from: DateTime(2025, 2, 20)),
      DateTime(2025, 2, 28),
    );
    expect(
      firstReminderDate(
        leapEvent,
        onEventDay: false,
        from: DateTime(2025, 2, 20, 8),
      ),
      DateTime(2025, 2, 27, 9, 30),
    );
  });

  test('returns yearly reminder dates before and on the event', () {
    final event = _event();
    expect(
      firstReminderDate(
        event,
        onEventDay: false,
        from: DateTime(2026, 6, 10, 8),
      ),
      DateTime(2026, 6, 13, 9, 30),
    );
    expect(
      firstReminderDate(
        event,
        onEventDay: true,
        from: DateTime(2026, 6, 14, 10),
      ),
      DateTime(2027, 6, 14, 9, 30),
    );
  });

  test('event data round-trips and builds a normalized dialer URI', () {
    final event = _event(date: DateTime(2000, 2, 29));
    expect(FamilyEvent.fromMap(event.toMap()).toMap(), event.toMap());
    expect(
      CallService.dialerUri(event.phoneNumber),
      Uri(scheme: 'tel', path: '+919876543210'),
    );
  });
}
