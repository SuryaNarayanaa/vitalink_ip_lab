import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/features/login/login_page.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  testWidgets(
    'login retains populated field labels and names visibility action',
    (tester) async {
      GoogleFonts.config.allowRuntimeFetching = false;
      final semantics = tester.ensureSemantics();
  
      await tester.pumpWidget(
        QueryClientProvider(
          client: AppDependencies.createQueryClient(),
          child: const MaterialApp(home: LoginPage()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'QAUSER');
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp('Username')), findsWidgets);
      expect(find.byTooltip('Show password'), findsOneWidget);
      await tester.tap(find.byTooltip('Show password'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Hide password'), findsOneWidget);
      expect(tester.takeException(), isNull);
    semantics.dispose();
    },
  );
}
