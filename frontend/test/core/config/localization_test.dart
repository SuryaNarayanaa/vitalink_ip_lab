import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/config/app_properties.dart';
import 'package:frontend/core/config/symptoms.dart';
import 'package:frontend/core/di/theme.dart';
import 'package:frontend/core/widgets/common/language_picker.dart';
import 'package:frontend/l10n/app_localizations.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppProperties.ensureDateFormattingInitialized();
    AppProperties.instance.endSession();
    await AppProperties.instance.selectLanguage('en');
  });

  tearDown(() async {
    AppProperties.instance.endSession();
    await AppProperties.instance.selectLanguage('en');
  });

  test('supports English and all 5 Indian languages with date formatting', () async {
    final supported = AppProperties.languageNames.keys.toList();
    expect(supported, containsAll(['en', 'ta', 'kn', 'ml', 'te', 'hi']));
    expect(
      AppLocalizations.supportedLocales.map((l) => l.languageCode),
      containsAll(supported),
    );

    final sampleDate = DateTime(2026, 12, 20);
    for (final code in supported) {
      await AppProperties.instance.selectLanguage(code);
      expect(AppProperties.instance.language, code);
      expect(Intl.defaultLocale, code);

      // Localized display labels resolve cleanly without leaking raw keys.
      final logout = AppCopy.text('text.logout_877a6a0b');
      expect(logout, isNotEmpty);
      expect(logout, isNot(contains('text.')));
      if (code != 'en') {
        expect(logout, isNot('Logout'));
      }

      // Localized display dates do not throw LocaleDataException.
      expect(DateFormat('MMMM yyyy').format(sampleDate), isNotEmpty);
      expect(DateFormat.yMMMd().format(sampleDate), isNotEmpty);
      expect(DateFormat.E().dateSymbols.STANDALONENARROWWEEKDAYS, hasLength(7));

      // Wire-format API dates remain ASCII digits regardless of active locale.
      expect(DateFormat('dd-MM-yyyy', 'en_US').format(sampleDate), '20-12-2026');
      expect(DateFormat('yyyy-MM-dd', 'en_US').format(sampleDate), '2026-12-20');
    }
  });

  test('IndicFontFallback preserves bundled Noto Sans Indic font fallbacks', () {
    const googleLike = TextStyle(
      fontFamily: 'Outfit_regular',
      fontFamilyFallback: ['Outfit'],
    );
    final safe = googleLike.withIndicFallback();
    expect(safe.fontFamily, 'Outfit_regular');
    expect(
      safe.fontFamilyFallback,
      containsAll(['Outfit', ...AppProperties.fontFallback]),
    );
  });

  test('healthDescription localizes structured symptom codes without altering free-text notes', () async {
    await AppProperties.instance.selectLanguage('ta');

    const patientNote = 'Started after morning walk';
    final log = {
      'type': 'SIDE_EFFECT',
      'symptom_codes': ['BLACK_OR_BLOODY_STOOL', 'SEVERE_HEADACHE'],
    };
    final canonical =
        'Black or Bloody Stool, Severe Headache\n\nAdditional details: $patientNote';

    final rendered = healthDescription(log, canonical);
    expect(rendered, contains(AppCopy.label('Black or Bloody Stool')));
    expect(rendered, contains(AppCopy.label('Severe Headache')));
    expect(rendered, endsWith('\n\nAdditional details: $patientNote'));
    expect(rendered, isNot(contains('Black or Bloody Stool')));

    // Legacy logs without symptom_codes or mismatched descriptions stay untouched.
    expect(healthDescription({'type': 'SIDE_EFFECT'}, 'Free-text note'), 'Free-text note');
    expect(
      healthDescription(
        {'type': 'SIDE_EFFECT', 'symptom_codes': ['SEVERE_HEADACHE']},
        'Unrelated custom description',
      ),
      'Unrelated custom description',
    );
  });

  test('AppCopy.notification localizes structured templates, guards placeholders, and keeps admin English', () async {
    await AppProperties.instance.selectLanguage('hi');

    final dosage = {
      'title': 'Time for your medication',
      'message': 'Take your Warfarin dose - 5mg today.',
      'data': {'template_key': 'dosage', 'drugName': 'Warfarin', 'dose': '5'},
    };
    expect(AppCopy.notification(dosage, 'title'), isNot('Time for your medication'));
    expect(AppCopy.notification(dosage, 'message'), contains('Warfarin'));
    expect(AppCopy.notification(dosage, 'message'), contains('5'));

    // Legacy missed-dose notification missing count/days falls back safely.
    final legacyMissed = {
      'title': 'Medication doses need attention',
      'message': 'Legacy missed dose message',
      'data': {'template_key': 'missed.patient'},
    };
    expect(AppCopy.notification(legacyMissed, 'message'), 'Legacy missed dose message');

    final structuredMissed = {
      'title': 'Medication doses need attention',
      'message': 'You have missed 2 scheduled doses in the last 7 days.',
      'data': {'template_key': 'missed.patient', 'count': '2', 'days': '7'},
    };
    final localizedMissed = AppCopy.notification(structuredMissed, 'message');
    expect(localizedMissed, contains('2'));
    expect(localizedMissed, contains('7'));
    expect(localizedMissed, isNot(contains('{count}')));
    expect(localizedMissed, isNot('You have missed 2 scheduled doses in the last 7 days.'));

    // Admin sessions always render English fallback text.
    AppProperties.instance.beginSession(admin: true, preferred: 'hi');
    expect(AppCopy.notification(dosage, 'title'), 'Time for your medication');
  });

  test('admin sessions and admin MFA challenges lock UI to English and restore device language on endSession', () async {
    await AppProperties.instance.selectLanguage('ta');
    expect(AppProperties.instance.language, 'ta');

    AppProperties.instance.setAdminChallenge(true);
    expect(AppProperties.instance.isAdmin, isTrue);
    expect(AppProperties.instance.language, 'en');
    await AppProperties.instance.selectLanguage('kn');
    expect(AppProperties.instance.language, 'en');

    AppProperties.instance.beginSession(admin: true, preferred: 'ml');
    expect(AppProperties.instance.isAdmin, isTrue);
    expect(AppProperties.instance.language, 'en');
    expect(AppCopy.text('text.logout_877a6a0b'), 'Logout');

    AppProperties.instance.endSession();
    expect(AppProperties.instance.isAdmin, isFalse);
    expect(AppProperties.instance.language, 'ta');
  });

  testWidgets('LanguagePicker displays native names for non-admins and hides for admins', (tester) async {
    await tester.pumpWidget(
      AppPropertyScope(
        child: MaterialApp(
          home: Scaffold(body: const Center(child: LanguagePicker())),
        ),
      ),
    );

    expect(find.byType(PopupMenuButton<String>), findsOneWidget);
    await tester.tap(find.byType(LanguagePicker));
    await tester.pumpAndSettle();

    for (final nativeName in AppProperties.languageNames.values) {
      expect(find.text(nativeName), findsAtLeastNWidgets(1));
    }

    // Dismiss menu and switch into an admin session.
    await tester.tapAt(const Offset(1, 1));
    await tester.pumpAndSettle();

    AppProperties.instance.beginSession(admin: true, preferred: 'ta');
    await tester.pump();
    expect(find.byType(PopupMenuButton<String>), findsNothing);
  });

  testWidgets('LanguagePicker profileTile renders aligned profile row with divider', (tester) async {
    await tester.pumpWidget(
      AppPropertyScope(
        child: MaterialApp(
          home: Scaffold(
            body: Column(
              children: const [LanguagePicker(profileTile: true)],
            ),
          ),
        ),
      ),
    );

    expect(find.text('Language'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.byType(Divider), findsOneWidget);
  });
}
