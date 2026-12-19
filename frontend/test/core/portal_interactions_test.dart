import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/motion/motion_widgets.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/widgets/common/dose_history_card.dart';
import 'package:frontend/core/widgets/common/portal_tabs.dart';
import 'package:frontend/features/doctor/data/doctor_repository.dart';
import 'package:frontend/features/doctor/doctor_dashboard_page.dart';
import 'package:frontend/features/doctor/doctor_reports_page.dart';
import 'package:frontend/features/doctor/models/patient_detail_model.dart';
import 'package:frontend/features/doctor/models/patient_model.dart';
import 'package:frontend/features/doctor/widgets/report_review_sheet.dart';
import 'package:frontend/features/patient/data/patient_repository.dart';
import 'package:frontend/features/patient/patient_update_inr_page.dart';
import 'package:frontend/features/patient/widgets/inr_history_trend.dart';
import 'package:frontend/services/realtime/doctor_update_realtime_service.dart';
import 'package:google_fonts/google_fonts.dart';

class _SilentRealtimeService extends DoctorUpdateRealtimeService {
  @override
  Future<void> start({
    required VoidCallback onDoctorUpdate,
    void Function(Map<String, dynamic>)? onNotification,
  }) async {}

  @override
  Future<void> stop() async {}
}

class _FakeDoctorRepository extends DoctorRepository {
  _FakeDoctorRepository() : super(apiClient: ApiClient());

  bool firstReviewed = false;
  int patientsFetches = 0;

  @override
  Future<int> getNotificationsUnreadCount() async => 2;

  @override
  Future<List<PatientModel>> getPatients() async {
    patientsFetches++;
    return List.generate(
      8,
      (i) => PatientModel(
        id: 'p$i',
        name: 'Patient $i',
        opNumber: 'OP410$i',
        attention: {
          'reasons': [i.isEven ? 'reports_pending' : 'review_today'],
        },
      ),
    );
  }

  @override
  Future<PatientDetailModel> getPatientDetail(String opNumber) async =>
      PatientDetailModel(
        id: 'p0',
        name: 'Patient 0',
        opNumber: opNumber,
        age: 42,
        gender: 'Female',
        weeklyDosage: const {},
        doseHistory: const {'today': '2026-12-19', 'days': []},
      );

  @override
  Future<List<dynamic>> getPatientReports(
    String opNumber, {
    bool includeUrls = false,
  }) async => [
    {
      '_id': 'r0',
      'test_date': '2026-12-10',
      'inr_value': 2.4,
      'review_status': firstReviewed ? 'reviewed' : 'pending',
    },
    {
      '_id': 'r1',
      'test_date': '2026-12-12',
      'inr_value': 2.7,
      'review_status': 'pending',
    },
  ];

  @override
  Future<void> updateReport(
    String opNumber,
    String reportId,
    Map<String, dynamic> data,
  ) async {
    if (reportId == 'r0' && data['mark_reviewed'] == true) {
      firstReviewed = true;
    }
  }
}

class _FakePatientRepository extends PatientRepository {
  _FakePatientRepository() : super(apiClient: ApiClient());

  int submitAttempts = 0;
  final List<double> reportedFractions = [];

  @override
  Future<List<Map<String, dynamic>>> getINRHistory({
    bool includeUrls = false,
  }) async => [
    {
      'id': 'r1',
      'date': '18-12-2026',
      'inr': 2.4,
      'notes': 'Continue current warfarin dose.',
      'status': 'Reviewed',
    },
    {
      'id': 'r2',
      'date': '14-12-2026',
      'inr': 2.6,
      'notes': 'Repeat INR in two weeks.',
      'status': 'Reviewed',
    },
  ];

  @override
  Future<void> submitINRReport({
    required String inrValue,
    required String testDate,
    List<int>? fileBytes,
    String? fileName,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    submitAttempts++;
    onSendProgress?.call(50, 100);
    reportedFractions.add(0.5);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    if (submitAttempts == 1) {
      throw ApiException('Connection interrupted. Please retry.');
    }
    onSendProgress?.call(100, 100);
    reportedFractions.add(1.0);
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  tearDown(() async {
    await QueryCache.instance.clear();
  });

  testWidgets('INR chart scrubs recorded points and opens test details', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: InrHistoryTrend(
              today: DateTime(2026, 12, 19),
              targetMin: 2.0,
              targetMax: 3.0,
              history: const [
                {
                  'id': 'a',
                  'date': '2026-12-01',
                  'inr': 2.1,
                  'notes': 'Baseline check',
                },
                {
                  'id': 'b',
                  'date': '2026-12-10',
                  'inr': 2.9,
                  'notes': 'Upper therapeutic',
                },
                {
                  'id': 'c',
                  'date': '2026-12-18',
                  'inr': 2.4,
                  'notes': 'Stable dose',
                },
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('18 Dec 2026'), findsOneWidget);
    expect(find.text('2.4'), findsOneWidget);
    expect(find.text('In target'), findsOneWidget);
    final chartBox = tester.getRect(find.byType(LineChart));
    await tester.tapAt(Offset(chartBox.left + 40, chartBox.center.dy));
    await tester.pumpAndSettle();
    expect(find.text('1 Dec 2026'), findsOneWidget);
    expect(find.text('2.1'), findsOneWidget);

    await tester.tap(find.byTooltip('Next test'));
    await tester.pumpAndSettle();
    expect(find.text('10 Dec 2026'), findsOneWidget);
    expect(find.text('2.9'), findsOneWidget);

    await tester.tap(find.text('Test details'));
    await tester.pumpAndSettle();
    expect(find.text('Upper therapeutic'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Dosage calendar supports horizontal month swipe and respects reduced motion',
    (tester) async {
      tester.view.physicalSize = const Size(420, 860);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final dates = List.generate(92, (i) {
        final date = DateTime(2026, 10, i + 1).toIso8601String().split('T')[0];
        return {'date': date, 'state': 'taken'};
      });

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: SingleChildScrollView(
                child: DoseHistoryCard(
                  history: {'today': '2026-12-19', 'days': dates},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('December 2026'), findsOneWidget);

      await tester.drag(find.byType(PageView), const Offset(280, 0));
      await tester.pumpAndSettle();
      expect(find.text('November 2026'), findsOneWidget);

      await tester.tap(find.byTooltip('Next month'));
      await tester.pump();
      expect(find.text('December 2026'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Continuous report review shows confirmation bar and opens next pending on tap',
    (tester) async {
      final repo = _FakeDoctorRepository();
      final client = AppDependencies.createQueryClient();

      await tester.pumpWidget(
        QueryClientProvider(
          client: client,
          child: MaterialApp(
            home: Scaffold(
              body: DoctorReportsPage(
                repository: repo,
                initialPatientName: 'Patient 0',
                initialPatientOp: 'OP4100',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('REVIEW REPORT').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('2026-12-10 · INR 2.4'), findsOneWidget);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save review'));
      await tester.pumpAndSettle();

      expect(find.text('Reviewed · 2026-12-10'), findsOneWidget);
      expect(find.text('1 pending remaining'), findsOneWidget);
      expect(find.text('Next pending'), findsOneWidget);

      // Must wait for explicit tap before opening next report.
      expect(find.byType(ReportReviewSheet), findsNothing);
      await tester.tap(find.text('Next pending'));
      await tester.pumpAndSettle();
      expect(find.textContaining('2026-12-12 · INR 2.7'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Attachment upload reports progress, preserves draft on failure, and succeeds on retry',
    (tester) async {
      tester.view.physicalSize = const Size(420, 860);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakePatientRepository();
      final client = AppDependencies.createQueryClient();

      await tester.pumpWidget(
        QueryClientProvider(
          client: client,
          child: MaterialApp(
            home: PatientUpdateINRPage(
              repository: repo,
              filePicker: () async => PlatformFile(
                name: 'Lab_Report.pdf',
                size: 4096,
                bytes: Uint8List(4096),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, '2.5');
      await tester.tap(find.text('Select a file'));
      await tester.pumpAndSettle();

      expect(find.text('Lab_Report.pdf'), findsOneWidget);
      expect(find.text('Preview · 4 KB'), findsOneWidget);

      await tester.ensureVisible(find.text('Submit INR Report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit INR Report'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(
        find.text('Connection interrupted. Please retry.'),
        findsOneWidget,
      );
      expect(find.text('Retry submission'), findsOneWidget);
      // Draft values remain intact for retry.
      expect(find.text('Lab_Report.pdf'), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField).first)
            .controller
            ?.text,
        '2.5',
      );

      await tester.ensureVisible(find.text('Retry submission'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retry submission'));
      await tester.pumpAndSettle();
      expect(repo.submitAttempts, 2);
      expect(repo.reportedFractions, containsAll([0.5, 1.0]));
      expect(find.text('Report submitted successfully!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Previous report cards expand and collapse in place', (
    tester,
  ) async {
    final repo = _FakePatientRepository();
    final client = AppDependencies.createQueryClient();

    await tester.pumpWidget(
      QueryClientProvider(
        client: client,
        child: MaterialApp(home: PatientUpdateINRPage(repository: repo)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Continue current warfarin dose.'), findsNothing);
    await tester.ensureVisible(find.text('18-12-2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('18-12-2026'));
    await tester.pumpAndSettle();
    expect(find.text('Continue current warfarin dose.'), findsOneWidget);

    await tester.tap(find.text('Hide details'));
    await tester.pumpAndSettle();
    expect(find.text('Continue current warfarin dose.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('MotionBadge animates count changes and hides cleanly at zero', (
    tester,
  ) async {
    final count = ValueNotifier<int>(3);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder<int>(
            valueListenable: count,
            builder: (_, value, _) => MotionBadge(count: value),
          ),
        ),
      ),
    );
    expect(find.text('3'), findsOneWidget);

    count.value = 100;
    await tester.pumpAndSettle();
    expect(find.text('99+'), findsOneWidget);

    count.value = 0;
    await tester.pumpAndSettle();
    expect(find.text('99+'), findsNothing);
    expect(find.text('0'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PortalTabs returns scrolled primary list to top on re-tap', (
    tester,
  ) async {
    final tabs = PortalTabs(2);
    addTearDown(tabs.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                TextButton(
                  onPressed: () => tabs.returnToTop(context, 0),
                  child: const Text('Top'),
                ),
                Expanded(
                  child: tabs.wrap(
                    0,
                    ListView.builder(
                      itemCount: 40,
                      itemBuilder: (_, i) =>
                          SizedBox(height: 60, child: Text('Row $i')),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('Row 0'), findsNothing);

    await tester.tap(find.text('Top'));
    await tester.pumpAndSettle();
    expect(find.text('Row 0'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Doctor overview pins search bar during scroll and re-tap returns to top',
    (tester) async {
      tester.view.physicalSize = const Size(420, 860);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakeDoctorRepository();
      final client = AppDependencies.createQueryClient();

      await tester.pumpWidget(
        QueryClientProvider(
          client: client,
          child: MaterialApp(
            home: DoctorDashboardPage(
              repository: repo,
              realtimeService: _SilentRealtimeService(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -420));
      await tester.pumpAndSettle();

      // Pinned search bar stays visible near the top of the viewport.
      final searchRect = tester.getRect(find.byType(TextField));
      expect(searchRect.top, lessThan(80));
      expect(find.byType(Hero), findsWidgets);

      // Re-tapping active Home tab returns smoothly to the top.
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.text('Patient 0'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ReportReviewSheet keeps Save review accessible above keyboard insets',
    (tester) async {
      tester.view.physicalSize = const Size(420, 860);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 360);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: ReportReviewSheet(
                summary: 'Patient 0 · OP4100\n2026-12-10 · INR 2.4',
                initialNotes: '',
                onSave: (_, _) async {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final saveRect = tester.getRect(find.text('Save review'));
      expect(saveRect.bottom, lessThanOrEqualTo(860 - 360));
      expect(tester.takeException(), isNull);
    },
  );
}
