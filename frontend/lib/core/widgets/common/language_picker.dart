import 'package:flutter/material.dart';
import 'package:frontend/core/config/app_properties.dart';
import 'package:frontend/core/constants/strings.dart';
import 'package:frontend/core/di/app_dependencies.dart';

class LanguagePicker extends StatefulWidget {
  const LanguagePicker({super.key, this.compact = false});

  final bool compact;

  @override
  State<LanguagePicker> createState() => _LanguagePickerState();
}

class _LanguagePickerState extends State<LanguagePicker> {
  bool saving = false;

  Future<void> _choose(String code) async {
    final settings = AppProperties.instance;
    if (saving || settings.isAdmin) return;
    setState(() => saving = true);
    try {
      if (settings.hasAccount) {
        final storage = AppDependencies.secureStorage;
        final user = await storage.readUser();
        if (!mounted || user == null) return;
        await AppDependencies.apiClient.put(AppStrings.languagePath,
            data: {'preferred_locale': code});
        final current = await storage.readUser();
        if (!mounted || current == null || current['_id'] != user['_id']) return;
        await storage.saveUser({...current, 'preferred_locale': code});
      }
      if (mounted) await settings.selectLanguage(code);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(AppCopy.label('Could not save language. Please try again.')),
        ));
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final settings = AppProperties.instance;
    if (settings.isAdmin) return const SizedBox.shrink();
    return PopupMenuButton<String>(
      enabled: !saving,
      initialValue: settings.language,
      tooltip: AppCopy.label('Language'),
      onSelected: _choose,
      itemBuilder: (_) => [
        for (final entry in AppProperties.languageNames.entries)
          CheckedPopupMenuItem(value: entry.key,
            checked: settings.language == entry.key,
            child: Text(entry.value, locale: Locale(entry.key),
              style: const TextStyle(fontFamilyFallback: AppProperties.fontFallback))),
      ],
      icon: widget.compact ? const Icon(Icons.language_rounded) : null,
      child: widget.compact ? null : Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.language_rounded, size: 20),
          const SizedBox(width: 8),
          Flexible(child: Text(settings.hasAccount
              ? '${AppCopy.label('Language')} · ${AppProperties.languageNames[settings.language]}'
              : AppProperties.languageNames[settings.language]!)),
          const Icon(Icons.arrow_drop_down),
        ]),
      ),
    );
  }
}
