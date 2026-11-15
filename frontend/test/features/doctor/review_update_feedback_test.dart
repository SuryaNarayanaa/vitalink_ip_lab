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
  @override
  Future<PatientDetailModel> getPatientDetail(String opNumber) async {
    reads++;
    return PatientDetailModel(
      id: opNumber,
      name: 'Test patient',
      opNumber: opNumber,
      medicalConfig: const {},
      weeklyDosage: const {},
    );
  }

  @override
  Future<void> updateNextReview(String opNumber, String date) {
    writes++;
    return save.future;
  }
}

void main() {
  tearDown(() async => QueryCache.instance.clear());
  for (final fail in [false, true]) {
    testWidgets(
      'review update shows pending and ${fail ? 'retry' : 'success'}',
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
        await tester.tap(find.text('Update Review'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Select Date'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Update'));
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
          expect(find.text('Update'), findsOneWidget);
          repo.save = Completer<void>();
          await tester.tap(find.text('Update'));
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
