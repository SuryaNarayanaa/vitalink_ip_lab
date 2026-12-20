import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/features/patient/data/patient_repository.dart';

class _HomeClient extends ApiClient {
  final pending = Completer<Map<String, dynamic>>();
  int loads = 0;

  @override
  Future<Map<String, dynamic>> getRaw(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool authenticated = true,
  }) async {
    expect(path, '/api/v1/patient/profile');
    expect(queryParameters, {'view': 'home'});
    expect(authenticated, isTrue);
    loads++;
    return loads == 1 ? pending.future : _profile(3.1);
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    void Function(int sent, int total)? onSendProgress,
    Object? data,
    bool authenticated = true,
    Map<String, String>? extraHeaders,
  }) async => {};
}

Map<String, dynamic> _profile(double value) => {
  'data': {
    'today_dose': {
      'date': '2026-10-03',
      'amount': 2.5,
      'state': 'pending',
      'timezone': 'Asia/Kolkata',
    },
    'patient': {
      'login_id': 'OP1',
      'profile_id': {
        'demographics': {'name': 'Test'},
        'medical_config': {
          'target_inr': {'min': 2.5, 'max': 3.5},
        },
        'inr_history': [
          {
            '_id': 'new',
            'test_date': '2026-10-02',
            'uploaded_at': '2026-10-03',
            'inr_value': value,
            'notes': 'Chart detail',
            'review_status': 'pending',
            'file_url': 'private/key',
          },
          {
            'test_date': '2026-10-02',
            'uploaded_at': '2026-10-02',
            'inr_value': 2.1,
          },
        ],
      },
    },
  },
};

void main() {
  late _HomeClient api;
  late PatientRepository repo;
  setUp(() {
    api = _HomeClient();
    repo = PatientRepository(apiClient: api);
  });

  test(
    'one home read provides profile, latest upload and chart details',
    () async {
      api.pending.complete(_profile(3.4));
      final home = await repo.getHomeData();
      expect(api.loads, 1);
      expect(home['profile']['opNumber'], 'OP1');
      expect(home['latestINR'], 3.4);
      expect(home['latestINRHasData'], isTrue);
      final history = home['history'] as List;
      expect(history, hasLength(2));
      expect(history.first['notes'], 'Chart detail');
      expect(history.first['reviewStatus'], 'pending');
      expect(history.first['target_inr_max'], 3.5);
      expect(history.first['fileUrl'], isEmpty);
      expect(home['todayDose'], {
        'date': '2026-10-03',
        'amount': 2.5,
        'state': 'pending',
        'timezone': 'Asia/Kolkata',
      });
    },
  );

  test('a report submitted during a home read supersedes its result', () async {
    final home = repo.getHomeData();
    await repo.submitINRReport(inrValue: '3.1', testDate: '02-10-2026');
    api.pending.complete(_profile(2.9));
    expect((await home)['latestINR'], 3.1);
    expect(api.loads, 2);
  });

  test(
    'a pending home read cannot return data or retry after logout',
    () async {
      final home = repo.getHomeData();
      repo.resetSessionState();
      api.pending.complete(_profile(2.9));
      await expectLater(home, throwsStateError);
      expect(api.loads, 1);
    },
  );
}
