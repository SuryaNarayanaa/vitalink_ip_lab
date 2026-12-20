import 'package:flutter/material.dart';
import 'package:frontend/core/config/app_properties.dart';
import 'package:frontend/core/constants/strings.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/widgets/common/profile_surface.dart';

class LanguagePicker extends StatefulWidget {
  const LanguagePicker({
    super.key,
    this.compact = false,
    this.profileTile = false,
    this.showDivider = true,
  });

  final bool compact;
  final bool profileTile;
  final bool showDivider;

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
        var persistedRemotely = false;
        try {
          await AppDependencies.apiClient.put(
            AppStrings.languagePath,
            data: {'preferred_locale': code},
          );
          persistedRemotely = true;
        } on ApiException catch (error) {
          // Allow client-side language switching during skewed rollouts where
          // an older backend does not yet expose PUT /auth/me/language.
          if (error.kind != ApiErrorKind.notFound) rethrow;
        }
        final current = await storage.readUser();
        if (!mounted || current == null || current['_id'] != user['_id']) return;
        if (persistedRemotely) {
          await storage.saveUser({...current, 'preferred_locale': code});
        }
      }
      if (mounted) await settings.selectLanguage(code);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppCopy.label('Could not save language. Please try again.'),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  List<PopupMenuEntry<String>> _menuItems(AppProperties settings) => [
    for (final entry in AppProperties.languageNames.entries)
      CheckedPopupMenuItem<String>(
        value: entry.key,
        checked: settings.language == entry.key,
        child: Text(
          entry.value,
          locale: Locale(entry.key),
          style: const TextStyle(
            fontFamilyFallback: AppProperties.fontFallback,
          ),
        ),
      ),
  ];

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final settings = AppProperties.instance;
    if (settings.isAdmin) return const SizedBox.shrink();

    final currentName = AppProperties.languageNames[settings.language]!;

    if (widget.profileTile) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PopupMenuButton<String>(
            enabled: !saving,
            initialValue: settings.language,
            tooltip: AppCopy.label('Language'),
            onSelected: _choose,
            itemBuilder: (_) => _menuItems(settings),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  const Icon(
                    Icons.language_rounded,
                    size: 19,
                    color: ProfilePalette.inkSecondary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      AppCopy.label('Language'),
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        color: ProfilePalette.inkPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    currentName,
                    locale: Locale(settings.language),
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: ProfilePalette.inkSecondary,
                      fontFamilyFallback: AppProperties.fontFallback,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 19,
                    color: Color(0xFF9CA3AF),
                  ),
                ],
              ),
            ),
          ),
          if (widget.showDivider)
            const Divider(
              height: 1,
              thickness: 1,
              indent: 47,
              endIndent: 16,
              color: ProfilePalette.divider,
            ),
        ],
      );
    }

    return PopupMenuButton<String>(
      enabled: !saving,
      initialValue: settings.language,
      tooltip: AppCopy.label('Language'),
      onSelected: _choose,
      itemBuilder: (_) => _menuItems(settings),
      icon: widget.compact ? const Icon(Icons.language_rounded) : null,
      child: widget.compact
          ? null
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.language_rounded, size: 20),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      settings.hasAccount
                          ? '${AppCopy.label('Language')} · $currentName'
                          : currentName,
                      style: const TextStyle(
                        fontFamilyFallback: AppProperties.fontFallback,
                      ),
                    ),
                  ),
                  const Icon(Icons.arrow_drop_down),
                ],
              ),
            ),
    );
  }
}
