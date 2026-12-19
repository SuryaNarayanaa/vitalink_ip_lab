import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/widgets/patient/patient_profile_widgets.dart';
import 'package:frontend/features/patient/data/patient_repository.dart';
import 'package:frontend/features/patient/patient_page.dart';
import 'package:frontend/features/patient/patient_update_inr_page.dart';
import 'package:google_fonts/google_fonts.dart';

class _ReportsRepository extends PatientRepository {
  _ReportsRepository() : super(apiClient: ApiClient());
  bool submitted = false;
  int historyLoads = 0;
  @override
  Future<List<Map<String, dynamic>>> getINRHistory({
    bool includeUrls = false,
  }) async {
    historyLoads++;
    return [
      {'inr': 1.7, 'date': '13-11-2026'},
      if (submitted) {'inr': 2.9, 'date': '14-11-2026'},
    ];
  }

  @override
  Future<void> submitINRReport({
    void Function(int sent, int total)? onSendProgress,
    required String inrValue,
    required String testDate,
    List<int>? fileBytes,
    String? fileName,
  }) async {
    expect(inrValue, '2.9');
    submitted = true;
  }
}

void main() {
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);
  tearDown(() async => QueryCache.instance.clear());

  testWidgets(
    'target context describes out-of-range reading without condition or urgency',
    (tester) async {
      for (final reading in [1.7, 2.5, 5.2]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: PatientInrContext(reading: reading, min: 2, max: 3),
            ),
          ),
        );
        expect(
          find.text(
            'Latest INR: ${reading < 2
                ? 'Below'
                : reading > 3
                ? 'Above'
                : 'Within'} target',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('Critical'), findsNothing);
        expect(find.textContaining('Condition'), findsNothing);
      }
    },
  );
  testWidgets(
    'missing data and invalid target bounds remain explicitly unknown',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: PatientInrContext()));
      expect(find.text('No INR recorded'), findsOneWidget);
      for (final bounds in [(null, null), (3, 2), (double.nan, 3)]) {
        await tester.pumpWidget(
          MaterialApp(
            home: PatientInrContext(
              reading: 2.5,
              min: bounds.$1,
              max: bounds.$2,
            ),
          ),
        );
        expect(find.text('INR target not available'), findsOneWidget);
        expect(patientTargetDisplay(bounds.$1, bounds.$2), 'Not recorded');
      }
    },
  );
  test('profile age follows optional integral 1 through 120 contract', () {
    for (final age in ['', '1', '120', ' 48 ']) {
      expect(validatePatientAge(age), isNull);
    }
    for (final age in ['0', '-1', '121', '1500', '3.5', 'abc']) {
      expect(validatePatientAge(age), contains('between 1 and 120'));
    }
  });
  testWidgets(
    'INR submit refreshes mounted history, resets draft and stays on INR tab',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = _ReportsRepository();
      int? nextTab;
      await tester.pumpWidget(
        QueryClientProvider(
          client: AppDependencies.createQueryClient(),
          child: MaterialApp(
            home: Scaffold(
              body: PatientUpdateINRPage(
                repository: repo,
                embedInShell: true,
                onTabChanged: (i) => nextTab = i,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('INR: 1.7'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, '2.9');
      await tester.tap(find.text('Submit INR Report'));
      await tester.pumpAndSettle();
      expect(repo.submitted, isTrue);
      expect(repo.historyLoads, greaterThan(1));
      expect(find.text('INR: 2.9'), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField).first)
            .controller!
            .text,
        isEmpty,
      );
      expect(nextTab, isNull);
      expect(tester.takeException(), isNull);
    },
  );
}
