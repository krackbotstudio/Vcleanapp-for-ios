import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:vclean_laundry/appearance.dart';
import 'package:vclean_laundry/domain.dart';
import 'package:vclean_laundry/pickup_schedule.dart';

void main() {
  test('availablePickupWindows and firstBookablePickupDate follow cutoffs', () {
    final today = DateTime(2026, 12, 5);

    expect(
      availablePickupWindows(today, DateTime(2026, 12, 5, 8, 30)),
      sampleWindows,
    );
    expect(
      firstBookablePickupDate(DateTime(2026, 12, 5, 8, 30)),
      today,
    );

    expect(
      availablePickupWindows(today, DateTime(2026, 12, 5, 9, 0)),
      ['12 PM – 3 PM', '3 PM – 6 PM'],
    );
    expect(
      availablePickupWindows(today, DateTime(2026, 12, 5, 12, 0)),
      ['3 PM – 6 PM'],
    );
    expect(
      availablePickupWindows(today, DateTime(2026, 12, 5, 15, 0)),
      isEmpty,
    );
    expect(
      firstBookablePickupDate(DateTime(2026, 12, 5, 15, 0)),
      DateTime(2026, 12, 6),
    );
    expect(
      availablePickupWindows(DateTime(2026, 12, 6), DateTime(2026, 12, 5, 15, 0)),
      sampleWindows,
    );
  });

  testWidgets('PickupSchedule shows Today before 3 PM and Tomorrow at 3 PM+', (
    tester,
  ) async {
    Future<void> pumpAt(DateTime now) async {
      DateTime? selectedDate = DateTime(now.year, now.month, now.day);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PickupSchedule(
                date: selectedDate,
                window: null,
                now: now,
                onDateChanged: (d) => selectedDate = d,
                onWindowChanged: (_) {},
                onContinue: () {},
              ),
            ),
          ),
        ),
      );
    }

    // At 9:00 AM -> Today shown, 9-12 disabled, 12-3 and 3-6 enabled
    await pumpAt(DateTime(2026, 12, 5, 9, 0));
    expect(find.text('Today'), findsOneWidget);
    expect(
      tester.widget<NeuOption>(find.byKey(const Key('pickup-window-0'))).onTap,
      isNull,
    );
    expect(
      tester.widget<NeuOption>(find.byKey(const Key('pickup-window-1'))).onTap,
      isNotNull,
    );
    expect(
      tester.widget<NeuOption>(find.byKey(const Key('pickup-window-2'))).onTap,
      isNotNull,
    );

    // At 12:00 PM -> Today shown, 9-12 and 12-3 disabled, 3-6 enabled
    await pumpAt(DateTime(2026, 12, 5, 12, 0));
    expect(find.text('Today'), findsOneWidget);
    expect(
      tester.widget<NeuOption>(find.byKey(const Key('pickup-window-0'))).onTap,
      isNull,
    );
    expect(
      tester.widget<NeuOption>(find.byKey(const Key('pickup-window-1'))).onTap,
      isNull,
    );
    expect(
      tester.widget<NeuOption>(find.byKey(const Key('pickup-window-2'))).onTap,
      isNotNull,
    );

    // At 3:00 PM -> Today not shown, starts directly with Tomorrow
    await pumpAt(DateTime(2026, 12, 5, 15, 0));
    expect(find.text('Today'), findsNothing);
    expect(find.text('Tomorrow'), findsOneWidget);
  });
}
