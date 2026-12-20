import 'package:frontend/l10n/app_localizations.dart';
import 'package:frontend/l10n/property_lookup.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/core/constants/strings.dart';
import 'package:frontend/core/config/property_defaults.dart';

/// Public presentation data only. Authentication and clinical policy never use it.
class AppProperties extends ChangeNotifier with WidgetsBindingObserver {
  AppProperties({Dio? client})
    : _client =
          client ??
          Dio(
            BaseOptions(
              baseUrl: AppStrings.apiBaseUrl,
              connectTimeout: const Duration(seconds: 4),
              receiveTimeout: const Duration(seconds: 4),
            ),
          );

  static final instance = AppProperties();
  String get cacheKey =>
      'public_app_properties_v1:${_client.options.baseUrl}:${AppStrings.apiPathPrefix}';
  final Dio _client;
  SharedPreferences? _preferences;
  Map<String, String> _properties = Map.of(propertyDefaults);
  int revision = 0;
  bool _initialized = false;
  Future<void>? _refreshing;
  String? _etag;
  DateTime? _lastAttempt;

  static const languageNames = {
    'en': 'English', 'ta': 'தமிழ்', 'kn': 'ಕನ್ನಡ',
    'ml': 'മലയാളം', 'te': 'తెలుగు', 'hi': 'हिन्दी',
  };
  static const fontFallback = [
    'NotoSansTamil','NotoSansKannada','NotoSansMalayalam',
    'NotoSansTelugu','NotoSansDevanagari',
  ];
  static const _languageKey = 'vitalink.loginLanguage';
  String _deviceLanguage = 'en';
  String? _accountLanguage;
  bool _admin = false;
  bool _explicitChoice = false;
  bool get isAdmin => _admin;
  bool get hasAccount => _accountLanguage != null;
  String get language => _admin ? 'en' : _accountLanguage ?? _deviceLanguage;
  Locale get locale => Locale(language);
  AppLocalizations get strings => lookupAppLocalizations(locale);

  static Future<void>? _dateSymbolsReady;

  static Future<void> ensureDateFormattingInitialized() {
    return _dateSymbolsReady ??= Future.wait([
      for (final code in languageNames.keys) initializeDateFormatting(code),
    ]).then((_) {});
  }

  void _changed() {
    Intl.defaultLocale = language;
    notifyListeners();
  }

  Future<void> selectLanguage(String code) async {
    if (_admin || !languageNames.containsKey(code)) return;
    _deviceLanguage = code;
    if (hasAccount) {
      _accountLanguage = code;
    } else {
      _explicitChoice = true;
    }
    _changed();
    try {
      _preferences ??= await SharedPreferences.getInstance();
      await _preferences?.setString(_languageKey, code);
    } catch (_) { /* Device storage can be disabled on web. */ }
  }

  void setAdminChallenge(bool active) {
    _admin = active;
    _changed();
  }

  void beginSession({required bool admin, required String? preferred}) {
    _admin = admin;
    _accountLanguage = languageNames.containsKey(preferred) ? preferred : _deviceLanguage;
    _explicitChoice = false;
    _changed();
  }

  bool get explicitChoice => _explicitChoice;

  void endSession() {
    _admin = false;
    _accountLanguage = null;
    _explicitChoice = false;
    _changed();
  }

  String text(String key, {Map<String, String> arguments = const {}}) {
    if (language != 'en') {
      final translated = localizedProperty(strings, key, arguments);
      if (translated != null) return translated;
    }
    final value = _properties[key] ?? propertyDefaults[key] ?? key;
    return value.replaceAllMapped(
      RegExp(r'\{([a-zA-Z][a-zA-Z0-9_]*)\}'),
      (match) => arguments[match[1]] ?? match[0]!,
    );
  }

  Color color(String key) =>
      Color(int.parse(text(key).replaceFirst('#', 'FF'), radix: 16));

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    WidgetsBinding.instance.addObserver(this);
    await ensureDateFormattingInitialized();
    try {
      _preferences = await SharedPreferences.getInstance();
      final saved = _preferences!.getString(_languageKey);
      if (languageNames.containsKey(saved)) {
        _deviceLanguage = saved!;
        _changed();
      }
      final cached = _preferences!.getString(cacheKey);
      if (cached != null) {
        final payload = jsonDecode(cached);
        if (apply(payload) && payload['etag'] is String) {
          _etag = payload['etag'] as String;
        }
      }
    } catch (_) {
      /* Bundled defaults are always available. */
    }
    // Network availability must never block the login screen.
    unawaited(refresh());
  }

  /// Accept a whole compatible snapshot, never a partially validated update.
  bool apply(dynamic payload) {
    if (payload is! Map ||
        payload['schemaVersion'] != 1 ||
        payload['revision'] is! int ||
        payload['revision'] < revision ||
        payload['properties'] is! Map) {
      return false;
    }
    final next = Map<String, String>.of(propertyDefaults);
    final raw = payload['properties'] as Map;
    for (final entry in raw.entries) {
      final key = entry.key;
      if (key is! String || !propertyDefaults.containsKey(key)) continue;
      final value = entry.value;
      if (value is! String || value.length > 4000) return false;
      if (key.startsWith('theme.') &&
          !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(value)) {
        return false;
      }
      if (key.startsWith('asset.') &&
          value != propertyDefaults[key] &&
          !RegExp(r'^brand-asset:[a-f0-9]{64}$').hasMatch(value)) {
        final uri = Uri.tryParse(value);
        if (uri == null ||
            uri.scheme != 'https' ||
            uri.host.isEmpty ||
            uri.userInfo.isNotEmpty ||
            uri.hasFragment) {
          return false;
        }
      }
      List<String> placeholders(String input) => RegExp(
        r'\{([a-zA-Z][a-zA-Z0-9_]*)\}',
      ).allMatches(input).map((match) => match[1]!).toList()..sort();
      if (placeholders(value).join(',') !=
          placeholders(propertyDefaults[key]!).join(',')) {
        return false;
      }
      next[key] = value;
    }
    _properties = next;
    revision = payload['revision'] as int;
    notifyListeners();
    return true;
  }

  Future<void> refresh({bool force = false}) {
    if (_refreshing != null) {
      // A publication may have completed after an older request started.
      // Wait for that request, then fetch the newly published state.
      if (force) return _refreshing!.then((_) => refresh(force: true));
      return _refreshing!;
    }
    if (!force &&
        _lastAttempt != null &&
        DateTime.now().difference(_lastAttempt!) < const Duration(minutes: 5)) {
      return Future.value();
    }
    _lastAttempt = DateTime.now();
    return _refreshing = _fetch().whenComplete(() => _refreshing = null);
  }

  Future<void> _fetch() async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '${AppStrings.apiPathPrefix}/app-properties',
        options: Options(
          headers: {if (_etag != null) 'If-None-Match': _etag},
          validateStatus: (status) => status == 200 || status == 304,
        ),
      );
      if (response.statusCode == 304) return;
      final payload = response.data?['data'];
      if (apply(payload)) {
        _etag = response.headers.value('etag');
        await _preferences?.setString(
          cacheKey,
          jsonEncode({
            ...Map<String, dynamic>.from(payload as Map),
            if (_etag != null) 'etag': _etag,
          }),
        );
      }
    } catch (_) {
      /* Keep the last working snapshot on timeout or invalid data. */
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(refresh());
  }

  @override
  void dispose() {
    if (_initialized) WidgetsBinding.instance.removeObserver(this);
    _client.close();
    super.dispose();
  }

  static void watch(BuildContext context) {
    context.dependOnInheritedWidgetOfExactType<AppPropertyScope>();
  }
}

class AppPropertyScope extends InheritedNotifier<AppProperties> {
  AppPropertyScope({super.key, required super.child})
    : super(notifier: AppProperties.instance);
}

class AppCopy {
  static String notification(Map item, String field) {
    final fallback = item[field]?.toString() ?? '';
    final data = item['data'];
    if (data is! Map || AppProperties.instance.isAdmin) return fallback;
    final template = data['template_key'];
    final title = field == 'title';
    final args = {for (final entry in data.entries)
      if (entry.value != null) entry.key.toString(): entry.value.toString()};
    switch (template) {
      case 'report':
        if (title) return label('New INR report submitted');
        if (!args.containsKey('patient') || !args.containsKey('inr_value')) return fallback;
        return label('{patient} submitted an INR of {value}. Open Reports to review against their prescribed target.',
            {'patient':args['patient']!, 'value':args['inr_value']!});
      case 'assignment':
        return label(title ? 'Patient assigned to your roster' : 'A patient case has been reassigned to your roster.');
      case 'missed.patient':
      case 'missed.doctor':
        final key = title ? 'notification.missed.title' : 'notification.$template';
        final required = RegExp(r'\{(\w+)\}').allMatches(propertyDefaults[key] ?? '');
        if (required.any((m) => !args.containsKey(m[1]))) return fallback;
        return text(key, arguments: args);
      case 'dosage':
      case 'review':
      case 'inr':
      case 'reassigned':
      case 'dosageUpdated':
      case 'reportUpdated':
      case 'reportReviewed':
      case 'reviewUpdated':
      case 'instructionsUpdated':
        final key = 'notification.$template.$field';
        final required = RegExp(r'\{(\w+)\}').allMatches(propertyDefaults[key] ?? '');
        if (required.any((m) => !args.containsKey(m[1]))) return fallback;
        return text(key, arguments: args);
      default: return fallback;
    }
  }

  // English literals here are presentation labels, never API values.
  static String label(String english, [Map<String, String> args = const {}]) =>
      AppProperties.instance.text(english, arguments: args);

  static String text(String key, {Map<String, String> arguments = const {}}) =>
      AppProperties.instance.text(key, arguments: arguments);
}

/// Shared by published artwork and the administrator's unsaved image preview.
ImageProvider propertyImageProvider(String value) {
  if (value.startsWith('assets/')) return AssetImage(value);
  if (value.startsWith('brand-asset:')) {
    value =
        '${AppStrings.apiBaseUrl}${AppStrings.apiPathPrefix}/app-properties/assets/${value.substring(12)}';
  }
  return NetworkImage(value);
}

/// Remote artwork shares the bundled image's layout and error recovery.
class PropertyImage extends StatelessWidget {
  const PropertyImage(
    this.propertyKey, {
    super.key,
    this.width,
    this.height,
    this.fit,
    this.filterQuality = FilterQuality.medium,
    this.errorBuilder,
  });
  final String propertyKey;
  final double? width;
  final double? height;
  final BoxFit? fit;
  final FilterQuality filterQuality;
  final ImageErrorWidgetBuilder? errorBuilder;

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    Widget fallback() => Image.asset(
      propertyDefaults[propertyKey]!,
      width: width,
      height: height,
      fit: fit,
      filterQuality: filterQuality,
      errorBuilder: errorBuilder,
    );
    final value = AppCopy.text(propertyKey);
    if (value == propertyDefaults[propertyKey]) return fallback();
    return Image(
      image: propertyImageProvider(value),
      width: width,
      height: height,
      fit: fit,
      filterQuality: filterQuality,
      errorBuilder: (_, _, _) => fallback(),
    );
  }
}
