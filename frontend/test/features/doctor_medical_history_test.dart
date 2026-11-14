import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/features/doctor/add_patient_page.dart';

void main() {
  tearDown(() => QueryCache.instance.clear());
  test(
    'medical histories retain independent values and omit absent optional fields',
    () {
      final first = PatientMedicalHistoryDraft();
      final second = PatientMedicalHistoryDraft();
      addTearDown(first.dispose);
      addTearDown(second.dispose);
      expect(first.toPayload(), isNull);
      first.diagnosis.text = ' Valve surgery ';
      first.duration.text = '2';
      first.unit = 'Years';
      second.diagnosis.text = 'Hypertension';
      expect(
        [first.toPayload(), second.toPayload()],
        [
          {
            'diagnosis': 'Valve surgery',
            'duration_value': 2.0,
            'duration_unit': 'Years',
          },
          {'diagnosis': 'Hypertension'},
        ],
      );
    },
  );
  testWidgets(
    'adding and removing history rows preserves the remaining diagnosis',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 2200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        QueryClientProvider(
          client: AppDependencies.createQueryClient(),
          child: const MaterialApp(home: Scaffold(body: AddPatientForm())),
        ),
      );
      await tester.pumpAndSettle();
      final fields = find.byWidgetPredicate(
        (w) =>
            w is TextField && w.decoration?.hintText == 'Enter diagnosis',
      );
      expect(fields, findsOneWidget);
      await tester.enterText(fields.first, 'First condition');
      await tester.ensureVisible(find.text('+ Add Medical History'));
      await tester.tap(find.text('+ Add Medical History'));
      await tester.pumpAndSettle();
      expect(fields, findsNWidgets(2));
      await tester.enterText(fields.last, 'Second condition');
      await tester.ensureVisible(find.byTooltip('Remove medical history 1'));
      await tester.tap(find.byTooltip('Remove medical history 1'));
      await tester.pumpAndSettle();
      expect(fields, findsOneWidget);
      expect(find.text('Second condition'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
