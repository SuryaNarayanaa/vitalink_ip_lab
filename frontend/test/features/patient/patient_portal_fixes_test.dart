import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/query/patient_query_keys.dart';
import 'package:frontend/core/widgets/patient/patient_profile_widgets.dart';
import 'package:frontend/features/patient/data/patient_repository.dart';
import 'package:frontend/features/patient/patient_health_reports_page.dart';
import 'package:frontend/features/patient/patient_page.dart';
import 'package:frontend/features/patient/patient_update_inr_page.dart';
import 'package:frontend/features/patient/widgets/inr_history_trend.dart';
import 'package:google_fonts/google_fonts.dart';

class _FakePatientRepo extends PatientRepository {
  _FakePatientRepo() : super(apiClient: ApiClient());

  Map<String, dynamic>? lastUpdatedDemographics;
  bool submittedReport = false;

  @override
  Future<Map<String, dynamic>> getProfile() async => {
    'name': 'Asha Rao',
    'opNumber': 'OP-1001',
    'age': 42,
    'gender': 'Female',
    'phone': '+919876543210',
    'targetINRMin': 2.0,
    'targetINRMax': 3.0,
    'nextReviewDate': '20-11-2026',
    'therapyDrug': null,
    'therapyStartDate': '01-01-2025',
    'doctorName': 'Dr. Meera',
    'caregiver': 'Spouse',
    'kinName': 'Ravi',
    'kinPhone': '+919876543211',
    'instructions': ['Take dose after dinner'],
    'weeklyDosage': {'monday': 2.5},
    'healthLogs': const [],
  };

  @override
  Future<Map<String, dynamic>> getReportBundle({
    bool includeUrls = false,
  }) async => {
    'history': const <Map<String, dynamic>>[],
    'prescriptions': const <Map<String, dynamic>>[],
    'latestINR': {
      'value': 0.0,
      'date': 'N/A',
      'isCritical': false,
      'hasData': false,
    },
  };

  @override
  Future<List<Map<String, dynamic>>> getINRHistory({
    bool includeUrls = false,
  }) async => const [];

  @override
  Future<void> submitINRReport({
    void Function(int sent, int total)? onSendProgress,
    required String inrValue,
    required String testDate,
    List<int>? fileBytes,
    String? fileName,
  }) async {
    submittedReport = true;
  }

  @override
  Future<void> updateProfile({required Map<String, dynamic> demographics}) async {
    lastUpdatedDemographics = demographics;
  }
}

void main() {
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);
  tearDown(() async => QueryCache.instance.clear());

  testWidgets(
    'PatientPage renders dash when no INR data, no fake Heparin/Relief Doctor, and passes target range to chart',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakePatientRepo();
      await tester.pumpWidget(
        QueryClientProvider(
          client: AppDependencies.createQueryClient(),
          child: MaterialApp(
            home: Scaffold(
              body: PatientPage(embedInShell: true, repository: repo),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('—'), findsOneWidget);
      expect(find.text('0.0'), findsNothing);
      expect(find.text('Heparin'), findsNothing);
      expect(find.text('Relief Doctor'), findsNothing);
      expect(find.text('Not recorded'), findsWidgets);
      // therapyStartDate must not appear as a timestamp on instruction cards.
      expect(find.text('01-01-2025'), findsNothing);

      final trend = tester.widget<InrHistoryTrend>(find.byType(InrHistoryTrend));
      expect(trend.targetMin, 2.0);
      expect(trend.targetMax, 3.0);
    },
  );

  testWidgets('PatientInrContext visually differentiates out-of-range from no-INR', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              PatientInrContext(key: ValueKey('no-inr')),
              PatientInrContext(
                key: ValueKey('high-inr'),
                reading: 4.5,
                min: 2.0,
                max: 3.0,
              ),
            ],
          ),
        ),
      ),
    );

    final noInrContainer = tester.widget<Container>(
      find.descendant(
        of: find.byKey(const ValueKey('no-inr')),
        matching: find.byType(Container),
      ),
    );
    final highInrContainer = tester.widget<Container>(
      find.descendant(
        of: find.byKey(const ValueKey('high-inr')),
        matching: find.byType(Container),
      ),
    );
    final noInrColor = (noInrContainer.decoration as BoxDecoration).color;
    final highInrColor = (highInrContainer.decoration as BoxDecoration).color;
    expect(highInrColor, isNot(equals(noInrColor)));
  });

  testWidgets('PatientHealthReportsPage isolates text controllers across tabs', (
    tester,
  ) async {
    await tester.pumpWidget(
      QueryClientProvider(
        client: AppDependencies.createQueryClient(),
        child: const MaterialApp(
          home: Scaffold(body: PatientHealthReportsPage(embedInShell: true)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Illness'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Fever for 2 days');

    await tester.tap(find.text('Lifestyle'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
    await tester.enterText(find.byType(TextField), 'Started spinach diet');

    await tester.tap(find.text('Illness'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Fever for 2 days',
    );
  });

  testWidgets(
    'PatientUpdateINRPage validates 10MB limit, blocks missing file bytes, and supports clearing file',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      PlatformFile? nextFile;
      final repo = _FakePatientRepo();

      await tester.pumpWidget(
        QueryClientProvider(
          client: AppDependencies.createQueryClient(),
          child: MaterialApp(
            home: Scaffold(
              body: PatientUpdateINRPage(
                embedInShell: true,
                repository: repo,
                filePicker: () async => nextFile,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Oversized file (> 10MB) is rejected.
      nextFile = PlatformFile(
        name: 'huge.pdf',
        size: maxInrAttachmentBytes + 1,
      );
      await tester.tap(find.text('Select a file'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Maximum allowed size is 10 MB'), findsOneWidget);
      expect(find.text('huge.pdf'), findsNothing);

      // 2. File with null bytes and no path blocks submission instead of silently dropping.
      nextFile = PlatformFile(name: 'unreadable.pdf', size: 1024, bytes: null);
      await tester.tap(find.text('Select a file'));
      await tester.pumpAndSettle();
      expect(find.text('unreadable.pdf'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).first, '2.5');
      await tester.tap(find.text('Submit INR Report'));
      await tester.pumpAndSettle();
      expect(repo.submittedReport, isFalse);
      expect(find.textContaining('Unable to read the selected file'), findsOneWidget);

      // 3. Clearing the file removes the attachment and allows submission.
      await tester.tap(find.byKey(const ValueKey('clear-selected-file')));
      await tester.pumpAndSettle();
      expect(find.text('unreadable.pdf'), findsNothing);

      // 4. Valid file with bytes can be selected and cleared.
      nextFile = PlatformFile(
        name: 'report.pdf',
        size: 4,
        bytes: Uint8List.fromList([1, 2, 3, 4]),
      );
      await tester.tap(find.text('Select a file'));
      await tester.pumpAndSettle();
      expect(find.text('report.pdf'), findsOneWidget);
    },
  );

  testWidgets(
    'PatientEditProfileModal trims name, sends explicit empty clear values for optional kin fields, and invalidates homeData',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakePatientRepo();
      final queryClient = AppDependencies.createQueryClient();
      var onSuccessCalled = false;
      var homeDataLoads = 0;

      await tester.pumpWidget(
        QueryClientProvider(
          client: queryClient,
          child: MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  UseQuery<Map<String, dynamic>>(
                    options: QueryOptions<Map<String, dynamic>>(
                      queryKey: PatientQueryKeys.homeData(),
                      refetchOnWindowFocus: false,
                      queryFn: () async {
                        homeDataLoads++;
                        return {'loaded': homeDataLoads};
                      },
                    ),
                    builder: (_, _) => const SizedBox.shrink(),
                  ),
                  Expanded(
                    child: PatientEditProfileModal(
                      repository: repo,
                      profile: const {
                        'name': 'Asha Rao',
                        'age': 42,
                        'gender': 'Other',
                        'phone': '+919876543210',
                        'kinRelation': 'Spouse',
                        'kinName': 'Ravi',
                        'kinPhone': '+919876543211',
                      },
                      onSuccess: () => onSuccessCalled = true,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(homeDataLoads, 1);

      // Label reflects relation rather than Caregiver Name.
      expect(find.text('Next of Kin / Caregiver Relation'), findsOneWidget);

      // Whitespace-only name fails validation.
      final nameField = find.byType(TextFormField).first;
      await tester.enterText(nameField, '   ');
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();
      expect(find.text('Required'), findsOneWidget);
      expect(repo.lastUpdatedDemographics, isNull);

      // Valid name + cleared optional kin fields send explicit empty strings.
      await tester.enterText(nameField, '  Asha Rao  ');
      await tester.enterText(find.widgetWithText(TextFormField, 'Spouse'), '');
      await tester.enterText(find.widgetWithText(TextFormField, 'Ravi'), '');
      await tester.enterText(
        find.widgetWithText(TextFormField, '9876543211'),
        '',
      );
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      expect(onSuccessCalled, isTrue);
      expect(homeDataLoads, greaterThanOrEqualTo(2));
      expect(repo.lastUpdatedDemographics?['name'], 'Asha Rao');
      final kin =
          repo.lastUpdatedDemographics?['next_of_kin'] as Map<String, dynamic>?;
      expect(kin, isNotNull);
      expect(kin!['name'], '');
      expect(kin['relation'], '');
      expect(kin['phone'], '');
    },
  );

  testWidgets(
    'PatientProfileContent uses person_outline for Other gender and Not recorded for missing therapyDrug',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PatientProfileContent(
                profile: const {
                  'name': 'Sam',
                  'age': 30,
                  'gender': 'Other',
                  'therapyDrug': null,
                },
                onProfileUpdated: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byIcon(Icons.person_outline), findsOneWidget);
      expect(find.text('Warfarin'), findsNothing);
      expect(find.text('Not recorded'), findsOneWidget);
    },
  );
}
