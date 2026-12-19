import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/widgets/common/logout_dialog.dart';
import 'package:frontend/core/widgets/doctor/doctor_profile_widgets.dart';
import 'package:frontend/features/doctor/add_patient_page.dart';
import 'package:frontend/features/doctor/data/doctor_repository.dart';
import 'package:frontend/features/doctor/doctor_profile_page.dart';
import 'package:frontend/features/doctor/doctor_reports_page.dart';
import 'package:frontend/features/doctor/models/doctor_profile_model.dart';
import 'package:frontend/features/doctor/models/patient_detail_model.dart';
import 'package:frontend/features/doctor/models/patient_model.dart';
import 'package:frontend/features/doctor/view_patient_page.dart';
import 'package:google_fonts/google_fonts.dart';

class _TestDoctorRepository extends DoctorRepository {
  _TestDoctorRepository() : super(apiClient: ApiClient());

  DoctorProfileModel profile = const DoctorProfileModel(
    id: 'doc-1',
    name: 'Dr. Meera',
    department: 'Cardiology',
    contactNumber: '+919876543210',
    patientsCount: 12,
  );
  List<PatientModel> patients = const [
    PatientModel(id: 'p1', name: 'Alice', opNumber: 'OP001'),
  ];
  List<dynamic> doctors = const [
    {
      '_id': 'u2',
      'login_id': 'DOC02',
      'profile_id': {'_id': 'doc-2', 'name': 'Dr. Arjun'},
    },
  ];
  List<dynamic> reports = const [];
  bool failPatients = false;
  bool failDosage = false;
  bool failProfile = false;
  int detailFetchCount = 0;
  Map<String, dynamic>? lastAddedPatientPayload;
  Map<String, dynamic>? lastUpdatedProfileData;
  String? lastReassignedDoctorId;

  @override
  Future<DoctorProfileModel> getDoctorProfile() async {
    if (failProfile) throw Exception('Profile load failed');
    return profile;
  }

  @override
  Future<void> updateProfile(Map<String, dynamic> data) async {
    lastUpdatedProfileData = data;
  }

  @override
  Future<List<PatientModel>> getPatients() async {
    if (failPatients) throw Exception('Patients load failed');
    return patients;
  }

  @override
  Future<Map<String, dynamic>> addPatient(Map<String, dynamic> payload) async {
    lastAddedPatientPayload = payload;
    return {'temporary_password': 'TempPass!123'};
  }

  @override
  Future<PatientDetailModel> getPatientDetail(String opNumber) async {
    detailFetchCount++;
    return PatientDetailModel(
      id: 'p1',
      name: 'Alice',
      age: 45,
      gender: 'Other',
      opNumber: opNumber,
      weeklyDosage: const {'monday': 2.5},
      doseHistory: const {
        'today': '2026-10-14',
        'timezone': 'Asia/Kolkata',
        'days': [],
      },
    );
  }

  @override
  Future<void> updatePatientDosage(
    String opNumber,
    Map<String, dynamic> prescription,
  ) async {
    if (failDosage) throw Exception('Server rejected dosage');
  }

  @override
  Future<List<dynamic>> getDoctors() async => doctors;

  @override
  Future<void> reassignPatient(String opNumber, String newDoctorId) async {
    lastReassignedDoctorId = newDoctorId;
  }

  @override
  Future<List<dynamic>> getPatientReports(
    String opNumber, {
    bool includeUrls = false,
  }) async {
    return reports;
  }
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  tearDown(() async {
    await QueryCache.instance.clear();
  });

  testWidgets(
    'AddPatientForm aligns labels, copies temp password, resets, and invokes onSuccess',
    (tester) async {
      final repo = _TestDoctorRepository();
      var onSuccessCalled = false;

      await tester.pumpWidget(
        QueryClientProvider(
          client: AppDependencies.createQueryClient(),
          child: MaterialApp(
            home: Scaffold(
              body: AddPatientForm(
                repository: repo,
                onSuccess: () => onSuccessCalled = true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Prescription (Optional)'), findsOneWidget);
      expect(find.text('Enter patient age'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter patient name'),
        'Rohan Sharma',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter OP number'),
        'OP999',
      );
      await tester.enterText(find.widgetWithText(TextFormField, 'Min'), '2.0');
      await tester.enterText(find.widgetWithText(TextFormField, 'Max'), '3.0');

      // Select Therapy dropdown
      final therapyDropdown = find
          .byType(DropdownButtonFormField<String>)
          .at(1);
      await tester.ensureVisible(therapyDropdown);
      await tester.tap(therapyDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Warfarin').last);
      await tester.pumpAndSettle();

      // Pick therapy start date
      final dateField = find.widgetWithText(TextFormField, 'dd-mm-yyyy');
      await tester.ensureVisible(dateField);
      await tester.tap(dateField);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      // Contact & Kin
      final contactField = find.widgetWithText(
        TextFormField,
        '10-digit Indian number (+91 automatic)',
      );
      await tester.ensureVisible(contactField);
      await tester.enterText(contactField, '9876543210');

      final kinNameField = find.widgetWithText(TextFormField, 'Enter Kin name');
      await tester.ensureVisible(kinNameField);
      await tester.enterText(kinNameField, 'Priya Sharma');

      final kinContactField = find.widgetWithText(
        TextFormField,
        '10-digit Indian number',
      );
      await tester.ensureVisible(kinContactField);
      await tester.enterText(kinContactField, '9123456780');

      final submitBtn = find.widgetWithText(ElevatedButton, 'Add Patient');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(repo.lastAddedPatientPayload?['name'], 'Rohan Sharma');
      expect(find.text('TempPass!123'), findsOneWidget);
      expect(find.text('Copy password'), findsOneWidget);

      await tester.tap(find.text('I have recorded it securely'));
      await tester.pumpAndSettle();

      expect(onSuccessCalled, isTrue);
      // Form was reset after success.
      expect(find.text('Rohan Sharma'), findsNothing);
    },
  );

  testWidgets('DoctorReportsPage surfaces patient picker error and retry', (
    tester,
  ) async {
    final repo = _TestDoctorRepository()..failPatients = true;

    await tester.pumpWidget(
      QueryClientProvider(
        client: AppDependencies.createQueryClient(),
        child: MaterialApp(
          home: Scaffold(body: DoctorReportsPage(repository: repo)),
        ),
      ),
    );
    // Advance past tanstack query's default retry backoff timers.
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(seconds: 5));
    }
    await tester.pumpAndSettle();

    expect(find.text('Could not load patients list.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    repo.failPatients = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Could not load patients list.'), findsNothing);
  });

  testWidgets(
    'ViewPatientPage preserves dosage edits on save error and pops on reassignment',
    (tester) async {
      final repo = _TestDoctorRepository()..failDosage = true;

      await tester.pumpWidget(
        QueryClientProvider(
          client: AppDependencies.createQueryClient(),
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          ViewPatientPage(opNumber: 'OP001', repository: repo),
                    ),
                  ),
                  child: const Text('Open patient'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open patient'));
      await tester.pumpAndSettle();
      expect(repo.detailFetchCount, 1);

      // Enter dosage edit mode, change Monday to 5, save -> fails, stays in edit mode with '5'.
      final editBtn = find.byTooltip('Edit Dosage');
      await tester.ensureVisible(editBtn);
      await tester.tap(editBtn);
      await tester.pumpAndSettle();

      final monInput = find.byType(TextField).first;
      await tester.ensureVisible(monInput);
      await tester.enterText(monInput, '5');
      await tester.pump();

      final saveBtn = find.text('Save Changes');
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(find.text('Server rejected dosage'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);

      // Reassign patient -> pops ViewPatientPage without refetching detail (count remains 1).
      final reassignBtn = find.text('Reassign');
      await tester.ensureVisible(reassignBtn);
      await tester.tap(reassignBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Dr. Arjun'));
      await tester.pump();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Reassign'));
      await tester.pumpAndSettle();

      expect(repo.lastReassignedDoctorId, 'DOC02');
      expect(find.byType(ViewPatientPage), findsNothing);
      expect(repo.detailFetchCount, 1);
    },
  );

  testWidgets(
    'DoctorProfilePage renders profile and DoctorEditProfileModal clears contact & skips no-op',
    (tester) async {
      final repo = _TestDoctorRepository();
      var onSuccessCount = 0;

      await tester.pumpWidget(
        QueryClientProvider(
          client: AppDependencies.createQueryClient(),
          child: MaterialApp(
            home: Scaffold(body: DoctorProfilePage(repository: repo)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dr. Meera'), findsOneWidget);
      expect(find.text('Cardiology'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('Change password'), findsOneWidget);

      // Test DoctorEditProfileModal clearing optional contact number.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DoctorEditProfileModal(
              profile: repo.profile,
              repository: repo,
              onSuccess: () => onSuccessCount++,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Clear contact number field (3rd TextFormField).
      await tester.enterText(find.byType(TextFormField).at(2), '');
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      expect(repo.lastUpdatedProfileData, {'contact_number': ''});
      expect(onSuccessCount, 1);
    },
  );

  testWidgets(
    'LogoutDialog stays open with loading state while async onLogout runs',
    (tester) async {
      final completer = Completer<void>();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) =>
                      LogoutDialog(onLogout: () => completer.future),
                ),
                child: const Text('Trigger logout'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Trigger logout'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Close'), findsOneWidget);

      await tester.tap(find.widgetWithText(ElevatedButton, 'Logout'));
      await tester.pump();

      expect(find.text('Logging out...'), findsOneWidget);
      expect(find.byType(LogoutDialog), findsOneWidget);

      completer.complete();
      await tester.pumpAndSettle();
      expect(find.byType(LogoutDialog), findsNothing);
    },
  );
}
