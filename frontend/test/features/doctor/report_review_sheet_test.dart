import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/doctor/widgets/report_review_sheet.dart';

void main() {
  testWidgets(
    'explicit Save and mark reviewed confirms review and controller survives route exit animation',
    (tester) async {
      String? savedNotes;
      bool? savedReview;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showModalBottomSheet<bool>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => ReportReviewSheet(
                    initialNotes: '',
                    onSave: (notes, reviewed) async {
                      savedNotes = notes;
                      savedReview = reviewed;
                    },
                  ),
                ),
                child: const Text('Open review'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open review'));
      await tester.pumpAndSettle();

      // Save notes only is disabled while notes are unchanged.
      final notesOnlyBtn = tester.widget<OutlinedButton>(
        find.byKey(const ValueKey('save-notes-only')),
      );
      expect(notesOnlyBtn.onPressed, isNull);

      await tester.enterText(
        find.byType(TextField),
        'Reviewed with individual target',
      );
      await tester.pumpAndSettle();

      // Notes changed -> Save notes only becomes enabled too.
      expect(
        tester
            .widget<OutlinedButton>(
              find.byKey(const ValueKey('save-notes-only')),
            )
            .onPressed,
        isNotNull,
      );

      await tester.ensureVisible(find.text('Save and mark reviewed'));
      await tester.tap(find.text('Save and mark reviewed'));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(savedNotes, 'Reviewed with individual target');
      expect(savedReview, isTrue);
      expect(find.byType(ReportReviewSheet), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Save notes only keeps report pending and Cancel discards edits without calling onSave',
    (tester) async {
      String? savedNotes;
      bool? savedReview;
      int calls = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showModalBottomSheet<bool>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => ReportReviewSheet(
                    initialNotes: 'Existing note',
                    onSave: (notes, reviewed) async {
                      calls++;
                      savedNotes = notes;
                      savedReview = reviewed;
                    },
                  ),
                ),
                child: const Text('Open review'),
              ),
            ),
          ),
        ),
      );

      // Cancel without saving.
      await tester.tap(find.text('Open review'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Draft to discard');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(calls, 0);

      // Reopen and save notes only.
      await tester.tap(find.text('Open review'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Updated observation');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save notes only'));
      await tester.pumpAndSettle();
      expect(calls, 1);
      expect(savedNotes, 'Updated observation');
      expect(savedReview, isFalse);
      expect(find.byType(ReportReviewSheet), findsNothing);
    },
  );

  testWidgets(
    'failed notes-only save keeps notes and retries without marking review implicitly',
    (tester) async {
      final receivedReviewFlags = <bool>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReportReviewSheet(
              initialNotes: 'Keep these notes',
              onSave: (_, reviewed) async {
                receivedReviewFlags.add(reviewed);
                throw Exception('Test request failure');
              },
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'Keep these updated notes');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save notes only'));
      await tester.pumpAndSettle();
      expect(find.text('Keep these updated notes'), findsOneWidget);
      expect(find.byType(ReportReviewSheet), findsOneWidget);
      expect(receivedReviewFlags, [false]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'already-reviewed report hides mark-reviewed button and disables Save notes when unchanged',
    (tester) async {
      bool? savedReview;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReportReviewSheet(
              initialNotes: 'Already reviewed note',
              isAlreadyReviewed: true,
              onSave: (_, reviewed) async {
                savedReview = reviewed;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Save and mark reviewed'), findsNothing);
      expect(find.text('Save notes'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('save-notes-only')))
            .onPressed,
        isNull,
      );

      await tester.enterText(find.byType(TextField), 'Follow-up note');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save notes'));
      await tester.pumpAndSettle();
      expect(savedReview, isFalse);
    },
  );
}
