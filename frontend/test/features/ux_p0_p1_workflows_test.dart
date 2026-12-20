import 'package:flutter/material.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/app/routers.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/storage/secure_storage.dart';
import 'package:frontend/features/doctor/data/doctor_repository.dart';
import 'package:frontend/features/doctor/doctor_dashboard_page.dart';
import 'package:frontend/features/doctor/doctor_reports_page.dart';
import 'package:frontend/features/doctor/models/patient_model.dart';
import 'package:frontend/features/notifications/notification_center_page.dart';
import 'package:frontend/features/notifications/notification_destination.dart';
import 'package:frontend/features/patient/data/patient_repository.dart';
import 'package:frontend/features/patient/patient_dashboard_shell_page.dart';
import 'package:frontend/features/patient/patient_take_dosage_page.dart';
import 'package:frontend/features/patient/patient_update_inr_page.dart';
import 'package:frontend/services/push_notification_service.dart';
import 'package:frontend/services/realtime/doctor_update_realtime_service.dart';
import 'package:google_fonts/google_fonts.dart';

class _SilentRealtime extends DoctorUpdateRealtimeService {
  @override
  Future<void> start({
    required VoidCallback onDoctorUpdate,
    void Function(Map<String, dynamic>)? onNotification,
  }) async {}

  @override
  Future<void> stop() async {}
}

class _FakeDoctorRepo extends DoctorRepository {
  _FakeDoctorRepo() : super(apiClient: ApiClient());

  final List<Map<String, dynamic>> updates = [];
  String? requestedReportsOp;
  final List<String> markedNotificationIds = [];

  List<PatientModel> roster = [
    PatientModel(
      id: 'p-attn',
      name: 'Asha Rao',
      opNumber: 'OP-1001',
      attention: {
        'reasons': ['reports_pending', 'dose_recording_gap'],
        'pending_reports': 2,
        'waiting_since': DateTime.now()
            .subtract(const Duration(hours: 3))
            .toIso8601String(),
        'latest_inr': {'value': 3.4, 'test_date': '2026-12-19'},
        'target_min': 2.0,
        'target_max': 3.0,
        'outside_target': true,
        'next_review_date': '2026-12-28',
        'recording_gaps': 2,
        'recording_window_days': 7,
      },
    ),
    const PatientModel(
      id: 'p-stable',
      name: 'Kavya Nair',
      opNumber: 'OP-1003',
      attention: {
        'reasons': [],
        'pending_reports': 0,
        'latest_inr': {'value': 2.5, 'test_date': '2026-12-18'},
        'target_min': 2.0,
        'target_max': 3.0,
        'outside_target': false,
      },
    ),
  ];

  List<Map<String, dynamic>> reports = [
    {
      '_id': 'rep-1',
      'test_date': '2026-12-19',
      'inr_value': 3.4,
      'review_status': 'pending',
      'notes': '',
    },
  ];

  List<Map<String, dynamic>> notifications = [
    {
      'id': 'dn-1',
      'title': 'New INR report submitted',
      'message': 'Asha Rao submitted an INR of 3.4.',
      'type': 'REPORT_AVAILABLE',
      'priority': 'HIGH',
      'isRead': false,
      'createdAt': DateTime.now().toIso8601String(),
      'data': {
        'patient_op': 'OP-1001',
        'patient': 'Asha Rao',
        'change_type': 'INR_REPORT_SUBMITTED',
      },
    },
  ];

  @override
  Future<int> getNotificationsUnreadCount() async =>
      notifications.where((n) => n['isRead'] != true).length;

  @override
  Future<List<PatientModel>> getPatients() async => roster;

  @override
  Future<List<dynamic>> getPatientReports(
    String opNumber, {
    bool includeUrls = false,
  }) async {
    requestedReportsOp = opNumber;
    return reports;
  }

  @override
  Future<void> updateReport(
    String opNumber,
    String reportId,
    Map<String, dynamic> data,
  ) async {
    updates.add({'op': opNumber, 'id': reportId, 'data': data});
    for (final r in reports) {
      if (r['_id'] == reportId) {
        if (data.containsKey('notes')) r['notes'] = data['notes'];
        if (data['mark_reviewed'] == true) r['review_status'] = 'reviewed';
      }
    }
  }

  @override
  Future<Map<String, dynamic>> getNotifications({
    int page = 1,
    int limit = 20,
    bool? isRead,
  }) async => {
    'notifications': notifications,
    'unreadCount': notifications.where((n) => n['isRead'] != true).length,
    'pagination': {'page': page, 'total': notifications.length, 'hasMore': false},
  };

  @override
  Future<void> markNotificationAsRead(String notificationId) async {
    markedNotificationIds.add(notificationId);
    for (final n in notifications) {
      if (n['id'] == notificationId) n['isRead'] = true;
    }
  }
}

class _FakePatientRepo extends PatientRepository {
  _FakePatientRepo() : super(apiClient: ApiClient());

  String todayState = 'pending';
  String? recordedDoseDate;
  final List<String> markedDoctorUpdateIds = [];
  final List<String> markedNotificationIds = [];

  Map<String, dynamic> doctorUpdateSummary = {
    'unread_count': 1,
    'latest': {
      '_id': 'upd-1',
      'title': 'Report reviewed',
      'message': 'Your doctor reviewed your INR report.',
      'change_type': 'REPORT_UPDATED',
      'is_read': false,
      'data': {
        'template_key': 'reportReviewed',
        'report_id': 'rep-reviewed',
        'review_outcome': 'reviewed',
      },
    },
  };

  List<Map<String, dynamic>> inrHistory = [
    {
      'id': 'rep-reviewed',
      'date': '19-12-2026',
      'inr': 2.6,
      'notes': 'Continue 2.5 mg daily.',
      'status': 'Normal',
      'reviewStatus': 'reviewed',
    },
    {
      'id': 'rep-pending',
      'date': '20-12-2026',
      'inr': 2.8,
      'notes': '',
      'status': 'Normal',
      'reviewStatus': 'pending',
    },
  ];

  List<Map<String, dynamic>> notifications = [
    {
      'id': 'pn-1',
      'title': 'Report reviewed',
      'message': 'Your doctor reviewed your INR report.',
      'type': 'DOCTOR_UPDATE',
      'priority': 'HIGH',
      'isRead': false,
      'createdAt': DateTime.now().toIso8601String(),
      'data': {
        'change_type': 'REPORT_UPDATED',
        'report_id': 'rep-reviewed',
        'review_outcome': 'reviewed',
      },
    },
  ];

  @override
  Future<Map<String, dynamic>> getHomeData() async => {
    'profile': {
      'name': 'Asha Rao',
      'opNumber': 'OP-1001',
      'age': 42,
      'gender': 'Female',
      'phone': '+919876543210',
      'targetINRMin': 2.0,
      'targetINRMax': 3.0,
      'nextReviewDate': '28-12-2026',
      'therapyDrug': 'Warfarin',
      'doctorName': 'Dr. Meera',
      'caregiver': 'Spouse',
      'kinName': 'Ravi',
      'kinPhone': '+919876543211',
      'instructions': ['Take dose after dinner'],
      'weeklyDosage': {'monday': 2.5},
      'healthLogs': const [],
    },
    'history': const <Map<String, dynamic>>[],
    'latestINR': 2.6,
    'latestINRDate': '19-12-2026',
    'latestINRHasData': true,
    'todayDose': {
      'date': '2026-12-20',
      'amount': 2.5,
      'state': todayState,
      'timezone': 'Asia/Kolkata',
    },
  };

  @override
  Future<Map<String, dynamic>> getDoctorUpdatesSummary() async =>
      doctorUpdateSummary;

  @override
  Future<void> markDoctorUpdateAsRead(String eventId) async {
    markedDoctorUpdateIds.add(eventId);
    doctorUpdateSummary = {'unread_count': 0, 'latest': null};
  }

  @override
  Future<int> getNotificationsUnreadCount() async =>
      notifications.where((n) => n['isRead'] != true).length;

  @override
  Future<Map<String, dynamic>> getNotifications({
    int page = 1,
    int limit = 20,
    bool? isRead,
  }) async => {
    'notifications': notifications,
    'unreadCount': notifications.where((n) => n['isRead'] != true).length,
    'pagination': {'page': page, 'total': notifications.length, 'hasMore': false},
  };

  @override
  Future<void> markNotificationAsRead(String notificationId) async {
    markedNotificationIds.add(notificationId);
    for (final n in notifications) {
      if (n['id'] == notificationId) n['isRead'] = true;
    }
  }

  @override
  Future<void> markDoseAsTaken({required String date, double? dose}) async {
    recordedDoseDate = date;
    todayState = 'taken';
  }

  @override
  Future<Map<String, dynamic>> getMissedDoses() async => {
    'recent_missed_doses': ['19-12-2026'],
    'missed_doses': const <String>[],
  };

  @override
  Future<Map<String, dynamic>> getDosageCalendar({
    int months = 3,
    String? startDate,
  }) async => {
    'dose_history': {
      'today': '2026-12-20',
      'timezone': 'Asia/Kolkata',
      'days': [
        {'date': '2026-12-20', 'amount': 2.5, 'state': todayState},
      ],
    },
    'calendar_data': const [],
    'date_range': const {'start': '01-12-2026', 'end': '20-12-2026'},
    'therapy_start': '01-01-2026',
  };

  @override
  Future<List<Map<String, dynamic>>> getINRHistory({
    bool includeUrls = false,
  }) async => inrHistory;

  @override
  Future<void> submitINRReport({
    void Function(int sent, int total)? onSendProgress,
    required String inrValue,
    required String testDate,
    List<int>? fileBytes,
    String? fileName,
  }) async {}
}

class _FakeSecureStorage extends SecureStorage {
  _FakeSecureStorage({this.token, this.user});
  String? token;
  Map<String, dynamic>? user;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<Map<String, dynamic>?> readUser() async => user;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  tearDown(() async {
    await QueryCache.instance.clear();
  });

  testWidgets(
    'P0-1: DoctorReportsPage distinguishes notes-only save from confirmed review without false message',
    (tester) async {
      final repo = _FakeDoctorRepo();
      await tester.pumpWidget(
        QueryClientProvider(
          client: AppDependencies.createQueryClient(),
          child: MaterialApp(
            home: Scaffold(
              body: DoctorReportsPage(
                repository: repo,
                initialPatientOp: 'OP-1001',
                initialPatientName: 'Asha Rao',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('REVIEW REPORT'));
      await tester.pumpAndSettle();

      // Save notes only is disabled until notes change.
      expect(
        tester
            .widget<OutlinedButton>(find.byKey(const ValueKey('save-notes-only')))
            .onPressed,
        isNull,
      );

      // Save notes only sends notes without mark_reviewed and reports pending status clearly.
      await tester.enterText(find.byType(TextField), 'Checking diet change');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save notes only'));
      await tester.pumpAndSettle();

      expect(repo.updates, hasLength(1));
      expect(repo.updates.first['data'], {'notes': 'Checking diet change'});
      expect(find.text('Notes saved. Report still awaits review.'), findsOneWidget);
      expect(find.text('Report review saved'), findsNothing);

      // Explicitly mark reviewed sends mark_reviewed: true without re-sending unchanged notes.
      await tester.tap(find.text('REVIEW REPORT'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save and mark reviewed'));
      await tester.pumpAndSettle();

      expect(repo.updates, hasLength(2));
      expect(repo.updates.last['data'], {'mark_reviewed': true});
      expect(find.text('Reviewed · 2026-12-19'), findsOneWidget);
    },
  );

  testWidgets(
    'P0-2 & P1-4: Doctor search spans all patients, restores attention filter, omits duplicate top filter, and opens reports directly from card',
    (tester) async {
      tester.view.physicalSize = const Size(420, 860);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakeDoctorRepo();
      await tester.pumpWidget(
        QueryClientProvider(
          client: AppDependencies.createQueryClient(),
          child: MaterialApp(
            home: DoctorDashboardPage(
              repository: repo,
              realtimeService: _SilentRealtime(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Default view is Needs attention: Asha visible, stable Kavya hidden, no duplicate filter icon at top.
      expect(find.text('Asha Rao'), findsOneWidget);
      expect(find.text('Kavya Nair'), findsNothing);
      expect(find.byIcon(Icons.filter_alt_rounded), findsNothing);

      // Scannable metrics and direct Review reports button rendered on card.
      expect(find.text('INR 3.4 · 2.0–3.0'), findsOneWidget);
      expect(find.text('Review reports (2)'), findsOneWidget);

      // Searching an exact OP number outside Needs attention immediately finds Kavya.
      await tester.enterText(find.byType(TextField).first, 'OP-1003');
      await tester.pumpAndSettle();
      expect(find.text('Searching all assigned patients'), findsOneWidget);
      expect(find.text('Kavya Nair'), findsOneWidget);
      expect(find.text('Asha Rao'), findsNothing);

      // Clearing search restores Needs attention automatically.
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('Asha Rao'), findsOneWidget);
      expect(find.text('Kavya Nair'), findsNothing);

      // One-tap direct report review from patient card opens Reports tab for OP-1001.
      await tester.tap(find.text('Review reports (2)'));
      await tester.pumpAndSettle();
      expect(repo.requestedReportsOp, 'OP-1001');
      expect(find.text('Patient Reports'), findsOneWidget);
    },
  );

  testWidgets(
    'P1-3: Patient Home records today dose directly and transitions to Recorded today without blocking routine popups',
    (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakePatientRepo();
      await tester.pumpWidget(
        QueryClientProvider(
          client: AppDependencies.createQueryClient(),
          child: MaterialApp(
            home: PatientDashboardShellPage(
              repository: repo,
              realtimeService: _SilentRealtime(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Routine unread doctor update renders inline on Home (no blocking AlertDialog).
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byKey(const ValueKey('home-doctor-update-banner')), findsOneWidget);

      // Today's dose action card is visible right on Home.
      expect(find.text("Today's dose"), findsOneWidget);
      expect(find.text('2.5 mg'), findsOneWidget);
      expect(find.byKey(const ValueKey('record-todays-dose')), findsOneWidget);

      // Record today's dose directly from Home with confirmation showing date & amount.
      await tester.tap(find.byKey(const ValueKey('record-todays-dose')));
      await tester.pumpAndSettle();
      expect(find.text('20-12-2026 • 2.5 mg'), findsOneWidget);

      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(repo.recordedDoseDate, '20-12-2026');
      expect(find.text('Recorded today'), findsOneWidget);
      expect(find.byKey(const ValueKey('record-todays-dose')), findsNothing);

      // Tapping Open update on contextual banner routes directly to Update INR & expands reviewed report.
      await tester.ensureVisible(find.text('Open update'));
      await tester.tap(find.text('Open update'));
      await tester.pumpAndSettle();
      expect(repo.markedDoctorUpdateIds, ['upd-1']);
      expect(find.text('Continue 2.5 mg daily.'), findsOneWidget);
    },
  );

  testWidgets(
    'P1-3 & P1-6: Dosage screen prioritizes Today above Doses not recorded; INR entry shows Today badge, optional attachment, autofocus, and Awaiting doctor review',
    (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakePatientRepo();
      await tester.pumpWidget(
        QueryClientProvider(
          client: AppDependencies.createQueryClient(),
          child: MaterialApp(home: PatientTakeDosagePage(repository: repo)),
        ),
      );
      await tester.pumpAndSettle();

      final todayRect = tester.getRect(find.text("Today's dose"));
      final unrecordedRect = tester.getRect(find.text('Doses not recorded'));
      final calendarRect = tester.getRect(find.text('View Dosage Calendar'));
      expect(todayRect.top, lessThan(unrecordedRect.top));
      expect(unrecordedRect.top, lessThan(calendarRect.top));

      // INR submission ergonomics
      await tester.pumpWidget(
        QueryClientProvider(
          client: AppDependencies.createQueryClient(),
          child: MaterialApp(home: PatientUpdateINRPage(repository: repo)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Attach report (optional)'), findsOneWidget);

      final inrEditable = tester.widget<EditableText>(
        find.descendant(
          of: find.byType(TextFormField).first,
          matching: find.byType(EditableText),
        ),
      );
      expect(inrEditable.focusNode.hasFocus, isTrue);

      await tester.enterText(find.byType(TextFormField).first, '2.7');
      await tester.ensureVisible(find.text('Submit INR Report'));
      await tester.tap(find.text('Submit INR Report'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('inr-submitted-confirmation')),
        findsOneWidget,
      );
      expect(find.text('Awaiting doctor review'), findsAtLeastNWidgets(1));
    },
  );

  test('P1-5: resolveNotificationDestination maps all patient and doctor notifications accurately', () {
    final dosage = resolveNotificationDestination(
      {'type': 'DOSAGE_REMINDER'},
      forDoctor: false,
    );
    expect(dosage, isA<PatientNotificationDestination>());
    expect((dosage as PatientNotificationDestination).tabIndex, 2);

    final inr = resolveNotificationDestination(
      {'type': 'INR_REMINDER'},
      forDoctor: false,
    );
    expect((inr as PatientNotificationDestination).tabIndex, 1);

    final reportFeedback = resolveNotificationDestination(
      {
        'type': 'DOCTOR_UPDATE',
        'data': {'change_type': 'REPORT_UPDATED', 'report_id': 'rep-9'},
      },
      forDoctor: false,
    );
    expect((reportFeedback as PatientNotificationDestination).tabIndex, 1);
    expect(reportFeedback.highlightReportId, 'rep-9');

    final prescription = resolveNotificationDestination(
      {
        'type': 'DOCTOR_UPDATE',
        'data': {'change_type': 'DOSAGE_UPDATED'},
      },
      forDoctor: false,
    );
    expect((prescription as PatientNotificationDestination).tabIndex, 0);
    expect(prescription.focusSection, 'prescription');

    final reviewDate = resolveNotificationDestination(
      {
        'type': 'DOCTOR_UPDATE',
        'data': {'change_type': 'NEXT_REVIEW_UPDATED'},
      },
      forDoctor: false,
    );
    expect((reviewDate as PatientNotificationDestination).focusSection, 'next_review');

    final doctorReport = resolveNotificationDestination(
      {
        'type': 'REPORT_AVAILABLE',
        'data': {'patient_op': 'OP-1001', 'patient': 'Asha Rao'},
      },
      forDoctor: true,
    );
    expect((doctorReport as DoctorNotificationDestination).tabIndex, 2);
    expect(doctorReport.patientOp, 'OP-1001');

    final doctorReassign = resolveNotificationDestination(
      {
        'type': 'PATIENT_REASSIGNED',
        'data': {'patient_op': 'OP-1002'},
      },
      forDoctor: true,
    );
    expect((doctorReassign as DoctorNotificationDestination).openPatientDetail, isTrue);
    expect(doctorReassign.patientOp, 'OP-1002');

    expect(
      resolveNotificationDestination(
        {'type': 'SYSTEM_ANNOUNCEMENT'},
        forDoctor: false,
      ),
      isNull,
    );
  });

  testWidgets(
    'P1-5: NotificationCenterPage marks read and routes doctor straight to patient reports',
    (tester) async {
      final repo = _FakeDoctorRepo();
      await tester.pumpWidget(
        QueryClientProvider(
          client: AppDependencies.createQueryClient(),
          child: MaterialApp(
            routes: {
              AppRoutes.doctorNotifications: (_) => NotificationCenterPage(
                forDoctor: true,
                doctorRepository: repo,
              ),
            },
            home: DoctorDashboardPage(
              repository: repo,
              realtimeService: _SilentRealtime(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Notifications'));
      await tester.pumpAndSettle();
      expect(find.text('Review patient reports'), findsOneWidget);

      await tester.tap(find.text('New INR report submitted'));
      await tester.pumpAndSettle();

      expect(repo.markedNotificationIds, ['dn-1']);
      expect(repo.requestedReportsOp, 'OP-1001');
      expect(find.text('Patient Reports'), findsOneWidget);
    },
  );

  test(
    'P1-5: PushNotificationService resolves opaque notification_id only for active compliant sessions',
    () async {
      final patientRepo = _FakePatientRepo();
      final doctorRepo = _FakeDoctorRepo();
      final navCalls = <(String, Object?)>[];

      // 1. Unauthenticated tap is blocked.
      final unauthService = PushNotificationService(
        apiClient: ApiClient(),
        secureStorage: _FakeSecureStorage(),
        patientRepository: patientRepo,
        doctorRepository: doctorRepo,
        onNavigate: (route, {arguments}) => navCalls.add((route, arguments)),
      );
      expect(
        await unauthService.handlePushTapData({'notification_id': 'pn-1'}),
        isFalse,
      );
      expect(navCalls, isEmpty);

      // 2. Password-change-required session is blocked.
      final forcedPwdService = PushNotificationService(
        apiClient: ApiClient(),
        secureStorage: _FakeSecureStorage(
          token: 'tok',
          user: {
            '_id': 'u1',
            'login_id': 'OP-1001',
            'user_type': 'PATIENT',
            'is_active': true,
            'must_change_password': true,
          },
        ),
        patientRepository: patientRepo,
        doctorRepository: doctorRepo,
        onNavigate: (route, {arguments}) => navCalls.add((route, arguments)),
      );
      expect(
        await forcedPwdService.handlePushTapData({'notification_id': 'pn-1'}),
        isFalse,
      );
      expect(navCalls, isEmpty);

      // 3. Authenticated patient push resolves notification_id -> Update INR with highlighted report.
      final patientService = PushNotificationService(
        apiClient: ApiClient(),
        secureStorage: _FakeSecureStorage(
          token: 'tok',
          user: {
            '_id': 'u1',
            'login_id': 'OP-1001',
            'user_type': 'PATIENT',
            'is_active': true,
          },
        ),
        patientRepository: patientRepo,
        doctorRepository: doctorRepo,
        onNavigate: (route, {arguments}) => navCalls.add((route, arguments)),
      );
      expect(
        await patientService.handlePushTapData({'notification_id': 'pn-1'}),
        isTrue,
      );
      expect(navCalls, hasLength(1));
      expect(navCalls.first.$1, AppRoutes.patient);
      final patDest = navCalls.first.$2 as PatientNotificationDestination;
      expect(patDest.tabIndex, 1);
      expect(patDest.highlightReportId, 'rep-reviewed');

      // 4. Authenticated doctor push resolves notification_id -> Doctor Reports for OP-1001.
      navCalls.clear();
      final doctorService = PushNotificationService(
        apiClient: ApiClient(),
        secureStorage: _FakeSecureStorage(
          token: 'tok',
          user: {
            '_id': 'd1',
            'login_id': 'DOC-1',
            'user_type': 'DOCTOR',
            'is_active': true,
          },
        ),
        patientRepository: patientRepo,
        doctorRepository: doctorRepo,
        onNavigate: (route, {arguments}) => navCalls.add((route, arguments)),
      );
      expect(
        await doctorService.handlePushTapData({'notification_id': 'dn-1'}),
        isTrue,
      );
      expect(navCalls, hasLength(1));
      expect(navCalls.first.$1, AppRoutes.doctorDashboard);
      final docDest = navCalls.first.$2 as DoctorNotificationDestination;
      expect(docDest.tabIndex, 2);
      expect(docDest.patientOp, 'OP-1001');
    },
  );
}
