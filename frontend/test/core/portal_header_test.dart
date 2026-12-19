import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/widgets/doctor/doctor_scaffold.dart';
import 'package:frontend/core/widgets/patient/patient_scaffold.dart';

void main() {
  for (final doctor in [false, true]) {
    testWidgets(
      '${doctor ? "Doctor" : "Patient"} header follows vertical scroll',
      (tester) async {
        Widget portal(int tab) {
          final body = ListView(
            children: [
              SizedBox(
                height: 80,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: const [SizedBox(width: 2000)],
                ),
              ),
              const SizedBox(height: 3000),
            ],
          );
          return MaterialApp(
            home: doctor
                ? DoctorScaffold(
                    pageTitle: 'Reports',
                    body: body,
                    currentNavIndex: tab,
                    onNavChanged: (_) {},
                  )
                : PatientScaffold(
                    pageTitle: 'Reports',
                    body: body,
                    currentNavIndex: tab,
                    onNavChanged: (_) {},
                  ),
          );
        }

        await tester.pumpWidget(portal(0));
        await tester.pumpAndSettle();
        final list = find.byType(ListView).first;
        final top = tester.getTopLeft(list).dy;
        expect(top, greaterThan(0));
        await tester.drag(find.byType(ListView).last, const Offset(-150, 0));
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(list).dy, top);
        final drag = await tester.startGesture(tester.getCenter(list));
        await drag.moveBy(const Offset(0, -60));
        await tester.pump();
        final partial = tester.getTopLeft(list).dy;
        expect(partial, inExclusiveRange(0, top));
        await tester.pump(const Duration(milliseconds: 350));
        expect(tester.getTopLeft(list).dy, partial);

        await drag.moveBy(const Offset(0, 7));
        await tester.pump();
        expect(tester.getTopLeft(list).dy, partial);
        await drag.moveBy(const Offset(0, -35));
        await tester.pump();
        expect(tester.getTopLeft(list).dy, lessThan(partial));
        await drag.up();
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(list).dy, 0);
        await tester.drag(list, const Offset(0, 70));
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(list).dy, top);
        await tester.drag(list, const Offset(0, -150));
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(list).dy, 0);
        await tester.pumpWidget(portal(1));
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(list).dy, top);
      },
    );
  }
}
