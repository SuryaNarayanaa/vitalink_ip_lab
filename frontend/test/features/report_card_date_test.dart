import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/widgets/common/premium_report_card.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  for (final date in [
    '2026-06-17',
    '2026-06-17T00:00:00.000Z',
    '2026-06-17T14:35:00.000Z',
  ]) {
    testWidgets(
      'report shows test date without invented recording time: $date',
      (tester) async {
        GoogleFonts.config.allowRuntimeFetching = false;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: PremiumReportCard(
                report: {'test_date': date, 'inr_value': 10.0},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('17 June 2026'), findsOneWidget);
        expect(find.textContaining('Recorded at'), findsNothing);
        expect(find.textContaining('12:00 AM'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
