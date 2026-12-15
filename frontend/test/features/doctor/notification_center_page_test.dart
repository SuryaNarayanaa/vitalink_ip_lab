import 'package:flutter/material.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/features/doctor/data/doctor_repository.dart';
import 'package:frontend/features/notifications/notification_center_page.dart';

class _FakeNotificationDoctorRepo extends DoctorRepository {
  _FakeNotificationDoctorRepo() : super(apiClient: ApiClient());

  Map<int, Map<String, dynamic>> pages = {};
  bool failMarkRead = false;
  final List<String> markedIds = [];

  @override
  Future<Map<String, dynamic>> getNotifications({
    int page = 1,
    int limit = 20,
    bool? isRead,
  }) async {
    return pages[page] ??
        {
          'notifications': <Map<String, dynamic>>[],
          'unreadCount': 0,
          'pagination': {'page': page, 'total': 0, 'hasMore': false},
        };
  }

  @override
  Future<void> markNotificationAsRead(String notificationId) async {
    if (failMarkRead) {
      throw Exception('Network timeout');
    }
    markedIds.add(notificationId);
  }
}

void main() {
  tearDown(() async {
    await QueryCache.instance.clear();
  });

  testWidgets('renders doctor-specific empty state when inbox is empty', (
    tester,
  ) async {
    final repo = _FakeNotificationDoctorRepo();

    await tester.pumpWidget(
      QueryClientProvider(
        client: AppDependencies.createQueryClient(),
        child: MaterialApp(
          home: NotificationCenterPage(
            forDoctor: true,
            doctorRepository: repo,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('All caught up'), findsOneWidget);
    expect(
      find.text('You will see new patient alerts and INR report updates here.'),
      findsOneWidget,
    );
    expect(find.textContaining('care team'), findsNothing);
    expect(find.byType(RefreshIndicator), findsOneWidget);
  });

  testWidgets(
    'formats ISO timestamps relatively, handles mark-read error with SnackBar, and paginates',
    (tester) async {
      final repo = _FakeNotificationDoctorRepo()
        ..failMarkRead = true
        ..pages = {
          1: {
            'notifications': [
              {
                'id': 'n1',
                'title': 'Critical INR Alert',
                'message': 'Patient OP1 reported INR 4.8',
                'priority': 'URGENT',
                'isRead': false,
                'createdAt': DateTime.now()
                    .subtract(const Duration(minutes: 5))
                    .toIso8601String(),
              },
            ],
            'unreadCount': 1,
            'pagination': {'page': 1, 'total': 2, 'hasMore': true},
          },
          2: {
            'notifications': [
              {
                'id': 'n2',
                'title': 'Older Update',
                'message': 'Second page notification',
                'priority': 'LOW',
                'isRead': true,
                'createdAt': DateTime.now()
                    .subtract(const Duration(hours: 2))
                    .toIso8601String(),
              },
            ],
            'unreadCount': 1,
            'pagination': {'page': 2, 'total': 2, 'hasMore': false},
          },
        };

      await tester.pumpWidget(
        QueryClientProvider(
          client: AppDependencies.createQueryClient(),
          child: MaterialApp(
            home: NotificationCenterPage(
              forDoctor: true,
              doctorRepository: repo,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Relative time formatted from ISO string.
      expect(find.text('5m ago'), findsOneWidget);
      // Server total displayed.
      expect(
        find.textContaining('2 Total', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Load more'), findsOneWidget);

      // Tap unread notification -> fails gracefully with SnackBar.
      await tester.tap(find.text('Critical INR Alert'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Failed to mark notification as read'),
        findsOneWidget,
      );

      // Load second page.
      await tester.tap(find.text('Load more'));
      await tester.pumpAndSettle();
      expect(find.text('Older Update'), findsOneWidget);
      expect(find.text('Load more'), findsNothing);
    },
  );
}
