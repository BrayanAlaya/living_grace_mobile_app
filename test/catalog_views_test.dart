import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:living_grace/calendar/calendar_api.dart';
import 'package:living_grace/calendar/calendar_page.dart';
import 'package:living_grace/calendar/calendar_rehearsal.dart';
import 'package:living_grace/data/session/in_memory_token_store.dart';
import 'package:living_grace/equipment/equipment.dart';
import 'package:living_grace/rehearsals/rehearsal_api.dart';
import 'package:living_grace/songs/song.dart';

void main() {
  test('lee una canción y valida el enlace de referencia', () {
    final song = Song.fromJson({
      'id': 1,
      'title': 'Amazing Grace',
      'artist': 'John Newton',
      'musical_key': 'G',
      'lyrics': null,
      'reference_url': 'https://example.com/amazing-grace',
      'created_by': 4,
      'created_at': '2026-11-25T12:00:00Z',
      'updated_at': '2026-11-25T12:00:00Z',
    });

    expect(song.title, 'Amazing Grace');
    expect(song.subtitle, 'John Newton · G');
    expect(isHttpUrl('https://example.com/amazing-grace'), isTrue);
    expect(isHttpUrl('ftp://example.com/a'), isFalse);
    expect(isHttpUrl('no-es-url'), isFalse);
  });

  test('marca un préstamo vencido y un ensayo que cae en el día', () {
    final loan = EquipmentLoan.fromJson({
      'id': 9,
      'equipment': {
        'id': 3,
        'name': 'Guitarra',
        'category': 'Cuerda',
        'brand': null,
        'model': null,
      },
      'ministry': {'id': 2, 'name': 'Alabanza'},
      'borrowed_at': '2026-11-01T15:00:00Z',
      'expected_return_at': '2026-11-02T15:00:00Z',
      'returned_at': null,
      'condition_at_loan': 'GOOD',
      'condition_at_return': null,
      'overdue': true,
      'borrower': {
        'ministry_member_id': 8,
        'first_name': 'Ana',
        'last_name': 'Paz',
      },
      'assigned_by': 1,
      'returned_by': null,
      'notes': null,
      'return_notes': null,
    });

    expect(loan.isOpen, isTrue);
    expect(loan.overdue, isTrue);
    expect(loan.borrower?.fullName, 'Ana Paz');
    expect(loan.conditionAtLoan, EquipmentCondition.good);

    final rehearsal = CalendarRehearsal(
      id: 12,
      title: 'Ensayo general',
      ministryId: 2,
      ministryName: 'Alabanza',
      start: DateTime(2026, 11, 25, 19),
      end: DateTime(2026, 11, 25, 21),
    );
    expect(rehearsal.overlapsDay(DateTime(2026, 11, 25)), isTrue);
    expect(rehearsal.overlapsDay(DateTime(2026, 11, 26)), isFalse);
    expect(formatIsoDate(DateTime(2026, 11, 1)), '2026-11-01');
  });

  testWidgets('el calendario muestra el ensayo del día seleccionado', (
    tester,
  ) async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day, 19);
    await tester.pumpWidget(
      MaterialApp(
        home: CalendarPage(
          api: _FixedCalendarApi([
            CalendarRehearsal(
              id: 4,
              title: 'Ensayo de voces',
              ministryId: 1,
              ministryName: 'Alabanza',
              start: start,
              end: start.add(const Duration(hours: 2)),
            ),
          ]),
          rehearsalApi: RehearsalApi(tokenStore: InMemoryTokenStore()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ensayo de voces'), findsOneWidget);
    expect(find.text('Alabanza'), findsOneWidget);
  });
}

class _FixedCalendarApi extends CalendarApi {
  _FixedCalendarApi(this.items) : super(tokenStore: InMemoryTokenStore());

  final List<CalendarRehearsal> items;

  @override
  Future<List<CalendarRehearsal>> fetch({String? start, String? end}) async {
    return items;
  }
}
