import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/features/patient/patient_take_dosage_page.dart';
import 'package:frontend/features/patient/patient_dosage_calendar_page.dart';
import 'package:frontend/core/widgets/common/dose_history_card.dart';
import 'package:frontend/core/widgets/patient/patient_scaffold.dart';
import 'package:frontend/core/widgets/patient/patient_bottom_nav.dart';
import 'package:frontend/app/routers.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:frontend/core/widgets/patient/patient_dosage_widgets.dart';
import '../../fixtures/patient_dosage_fixture.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });
  tearDown(() async {
    await QueryCache.instance.clear();
  });
  Future<void> pumpDosage(
    WidgetTester tester,
    FixturePatientRepository repo,
  ) async {
    await tester.pumpWidget(
      QueryClientProvider(
        client: AppDependencies.createQueryClient(),
        child: MaterialApp(home: PatientTakeDosagePage(repository: repo)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'records the server clinical today and refreshes its taken state',
    (tester) async {
      final repo = _TodayRepository('pending');
      await pumpDosage(tester, repo);
      await tester.tap(find.byKey(const ValueKey('record-todays-dose')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(repo.recordedDate, '13-11-2026');
      expect(repo.recordedDose, isNull);
      expect(find.text("Today's dose is recorded as taken."), findsOneWidget);
      expect(find.byKey(const ValueKey('record-todays-dose')), findsNothing);
    },
  );

  for (final state in ['taken', 'not_scheduled', 'unknown']) {
    testWidgets('today action is unavailable for server state $state', (
      tester,
    ) async {
      await pumpDosage(tester, _TodayRepository(state));
      expect(find.byKey(const ValueKey('record-todays-dose')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('desktop missed-dose tiles retain bounded dimensions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpDosage(tester, FixturePatientRepository());
    expect(tester.getSize(find.byType(DosageDateCard)), const Size(180, 64));
  });

  testWidgets('calendar preserves notification action and unread count', (
    tester,
  ) async {
    await tester.pumpWidget(
      QueryClientProvider(
        client: AppDependencies.createQueryClient(),
        child: MaterialApp(
          routes: {
            AppRoutes.patientNotifications: (_) =>
                const Scaffold(body: Text('Notification destination')),
          },
          home: PatientDosageCalendarPage(
            repository: FixturePatientRepository(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<PatientScaffold>(find.byType(PatientScaffold))
          .notificationBadgeCount,
      2,
    );
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Notification destination'), findsOneWidget);
  });
  for (final width in [390.0, 768.0, 1440.0]) {
    testWidgets('calendar keeps dosage styling and returns at width $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        QueryClientProvider(
          client: AppDependencies.createQueryClient(),
          child: MaterialApp(
            routes: {
              AppRoutes.patientDosageCalendar: (_) => PatientDosageCalendarPage(
                repository: FixturePatientRepository(),
              ),
            },
            home: PatientTakeDosagePage(repository: FixturePatientRepository()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final useBottomNav in [false, true]) {
        await tester.tap(find.text('View Dosage Calendar'));
        await tester.pumpAndSettle();
        final scaffold = tester.widget<PatientScaffold>(
          find.byType(PatientScaffold).last,
        );
        expect(scaffold.bodyDecoration, PatientScaffold.dosageBodyDecoration);
        expect(find.byType(DoseHistoryCard), findsOneWidget);
        if (useBottomNav) {
          tester
              .widget<PatientBottomNavBar>(
                find.byType(PatientBottomNavBar).last,
              )
              .onTap(2);
        } else {
          await tester.tap(find.byKey(const ValueKey('back-to-dosage')));
        }
        await tester.pumpAndSettle();
        expect(find.text('View Dosage Calendar'), findsOneWidget);
        expect(find.byType(DoseHistoryCard), findsNothing);
      }
      expect(tester.takeException(), isNull);
    });
    testWidgets('patient recent list hides older doses at width $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        QueryClientProvider(
          client: AppDependencies.createQueryClient(),
          child: MaterialApp(
            home: PatientTakeDosagePage(repository: FixturePatientRepository()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('12-11-2026'), findsOneWidget);
      expect(find.text('02-02-2026'), findsNothing);
      expect(find.text('Remaining Missed Doses'), findsNothing);
      expect(find.text('Next'), findsNothing);
      expect(find.text('View Dosage Calendar'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets(
    'direct calendar entry returns to dosage without a previous route',
    (tester) async {
      await tester.pumpWidget(
        QueryClientProvider(
          client: AppDependencies.createQueryClient(),
          child: MaterialApp(
            routes: {
              AppRoutes.patientTakeDosage: (_) =>
                  PatientTakeDosagePage(repository: FixturePatientRepository()),
            },
            home: PatientDosageCalendarPage(
              repository: FixturePatientRepository(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('back-to-dosage')));
      await tester.pumpAndSettle();
      expect(find.text('View Dosage Calendar'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'patient calendar uses shared doctor calendar and exposes older dates',
    (tester) async {
      tester.view.physicalSize = const Size(390, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        QueryClientProvider(
          client: AppDependencies.createQueryClient(),
          child: MaterialApp(
            home: PatientDosageCalendarPage(
              repository: FixturePatientRepository(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DoseHistoryCard), findsOneWidget);
      expect(find.text('November 2026'), findsOneWidget);
      for (var i = 0; i < 9; i++) {
        await tester.tap(find.byTooltip('Previous month'));
        await tester.pumpAndSettle();
      }
      expect(find.text('February 2026'), findsOneWidget);
      expect(find.byTooltip('2026-02-02 • Not recorded'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class _TodayRepository extends FixturePatientRepository {
  _TodayRepository(this.state);
  String state;
  String? recordedDate;
  double? recordedDose;

  @override
  Future<void> markDoseAsTaken({required String date, double? dose}) async {
    recordedDate = date;
    recordedDose = dose;
    state = 'taken';
  }

  @override
  Future<Map<String, dynamic>> getDosageCalendar({
    int months = 3,
    String? startDate,
  }) async => {
    'dose_history': {
      'today': '2026-11-13',
      'timezone': 'Asia/Kolkata',
      'days': [
        {
          'date': '2026-11-13',
          'amount': state == 'not_scheduled' ? 0.0 : 2.5,
          'state': state,
        },
      ],
    },
  };
}
