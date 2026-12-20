import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/features/doctor/data/doctor_repository.dart';
import 'package:frontend/features/doctor/models/patient_detail_model.dart';
import 'package:frontend/features/doctor/view_patient_page.dart';
import 'package:google_fonts/google_fonts.dart';

class ReviewRepository extends DoctorRepository {
  ReviewRepository() : super(apiClient: ApiClient());
  Completer<void> save = Completer<void>();
  int writes = 0;
  int reads = 0;
  String? lastSavedDate;

  @override
  Future<PatientDetailModel> getPatientDetail(String opNumber) async {
    reads++;
    return PatientDetailModel(
      id: opNumber,
      name: 'Test patient',
      opNumber: opNumber,
      medicalConfig: const {'next_review_date': '2026-12-27T00:00:00.000Z'},
      weeklyDosage: const {},
    );
  }

  @override
  Future<void> updateNextReview(String opNumber, String date) {
    writes++;
    lastSavedDate = date;
    return save.future;
  }
}

void main() {
  tearDown(() async => QueryCache.instance.clear());
  for (final fail in [false, true]) {
    testWidgets(
      'direct calendar review update saves in 3 taps with pending and ${fail ? 'retry' : 'success'}',
      (tester) async {
        GoogleFonts.config.allowRuntimeFetching = false;
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final repo = ReviewRepository();
        await tester.pumpWidget(
          QueryClientProvider(
            client: AppDependencies.createQueryClient(),
            child: MaterialApp(
              home: ViewPatientPage(opNumber: 'DEMO01', repository: repo),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tap 1: Open direct calendar dialog (no intermediate Select Date step).
        await tester.tap(find.text('Change date'));
        await tester.pumpAndSettle();
        expect(find.byType(CalendarDatePicker), findsOneWidget);
        expect(find.text('Current review date: 27-12-2026'), findsOneWidget);
        expect(
          tester
              .widget<ElevatedButton>(find.byType(ElevatedButton).last)
              .onPressed,
          isNull,
        );

        // Tap 2: Pick a valid future day directly in the calendar.
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final defaultDay = today.add(const Duration(days: 7));
        final chosenDay = defaultDay.month == today.add(const Duration(days: 8)).month
            ? today.add(const Duration(days: 8))
            : defaultDay;
        await tester.tap(find.text(chosenDay.day.toString()).last);
        await tester.pumpAndSettle();

        // Tap 3: Confirm with Save date.
        await tester.tap(find.text('Save date'));
        await tester.pump();
        expect(find.text('Updating'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(
          tester
              .widget<TextButton>(find.widgetWithText(TextButton, 'Cancel'))
              .onPressed,
          isNull,
        );
        expect(
          tester
              .widget<ElevatedButton>(find.byType(ElevatedButton).last)
              .onPressed,
          isNull,
        );
        expect(repo.writes, 1);

        if (fail) {
          repo.save.completeError(Exception('Could not save'));
          await tester.pumpAndSettle();
          expect(find.textContaining('Could not save'), findsOneWidget);
          expect(find.text('Save date'), findsOneWidget);
          repo.save = Completer<void>();
          await tester.tap(find.text('Save date'));
          await tester.pump();
          expect(repo.writes, 2);
        }
        repo.save.complete();
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.text('Review date updated successfully'), findsOneWidget);
        expect(repo.reads, greaterThan(1));
        expect(tester.takeException(), isNull);
      },
    );
  }
}
