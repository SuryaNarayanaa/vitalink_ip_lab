import 'package:frontend/core/widgets/common/language_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:frontend/app/routers.dart';
import 'package:frontend/core/config/app_properties.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/query/doctor_query_keys.dart';
import 'package:frontend/core/utils/phone_utils.dart';
import 'package:frontend/core/widgets/index.dart';
import 'package:frontend/features/doctor/data/doctor_repository.dart';
import 'package:frontend/features/doctor/models/doctor_profile_model.dart';

class DoctorProfileContent extends StatelessWidget {
  final DoctorProfileModel profile;
  final VoidCallback onProfileUpdated;
  final DoctorRepository? repository;

  const DoctorProfileContent({
    super.key,
    required this.profile,
    required this.onProfileUpdated,
    this.repository,
  });

  bool _hasValidPictureUrl(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.hasAuthority &&
        uri.host.isNotEmpty;
  }

  void _openEditModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DoctorEditProfileModal(
        profile: profile,
        repository: repository,
        onSuccess: () {
          Navigator.of(ctx).pop();
          onProfileUpdated();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final hasValidAvatar = _hasValidPictureUrl(profile.profilePictureUrl);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Tier 1: Elevated Primary Focal Card (Clinician Identity + Roster KPI)
        ProfileFocalCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: ProfilePalette.inkDark,
                    ),
                    child: hasValidAvatar
                        ? ClipOval(
                            child: Image.network(
                              profile.profilePictureUrl!.trim(),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  DoctorAvatarPlaceholder(name: profile.name),
                            ),
                          )
                        : DoctorAvatarPlaceholder(name: profile.name),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: ProfilePalette.inkPrimary,
                            letterSpacing: -0.5,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          profile.department,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: ProfilePalette.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonal(
                    onPressed: () => _openEditModal(context),
                    style: FilledButton.styleFrom(
                      backgroundColor: ProfilePalette.accentSoft,
                      foregroundColor: ProfilePalette.accent,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 8,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      AppCopy.label('Edit'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              // Crisp neutral KPI well — anchors roster count & clinic contact
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: ProfilePalette.surfaceMuted,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: ProfilePalette.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppCopy.text('text.patients_7364b4f7'),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: ProfilePalette.inkMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            profile.patientsCount.toString(),
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: ProfilePalette.inkPrimary,
                              height: 1.1,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 38,
                      margin: const EdgeInsets.symmetric(horizontal: 14),
                      color: ProfilePalette.border,
                    ),
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppCopy.text('text.contact_73ac94c3'),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: ProfilePalette.inkMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            ProfilePalette.cleanValue(profile.contactNumber),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight:
                                  ProfilePalette.isUnset(profile.contactNumber)
                                  ? FontWeight.w400
                                  : FontWeight.w700,
                              color:
                                  ProfilePalette.isUnset(profile.contactNumber)
                                  ? ProfilePalette.inkMuted
                                  : ProfilePalette.inkPrimary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Tier 2: Quiet Account Utilities (recedes visually beneath focal card)
        DoctorActionButtons(
          profile: profile,
          onProfileUpdated: onProfileUpdated,
          repository: repository,
        ),
      ],
    );
  }
}

class DoctorAvatarPlaceholder extends StatelessWidget {
  final String name;
  final double fontSize;

  const DoctorAvatarPlaceholder({
    super.key,
    required this.name,
    this.fontSize = 24,
  });

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final parts = name
        .trim()
        .split(' ')
        .where((e) => e.isNotEmpty && !e.toLowerCase().startsWith('dr'))
        .toList();
    final fallbackParts = name
        .trim()
        .split(' ')
        .where((e) => e.isNotEmpty)
        .toList();
    final source = parts.isNotEmpty ? parts : fallbackParts;
    String initials;
    if (source.isEmpty) {
      initials = '?';
    } else if (source.length == 1) {
      initials = source[0][0].toUpperCase();
    } else {
      initials = '${source[0][0]}${source[1][0]}'.toUpperCase();
    }
    return Center(
      child: Text(
        initials,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class DoctorInfoCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const DoctorInfoCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return ProfileGroupedCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: ProfilePalette.inkMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: ProfilePalette.inkPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DoctorProfileDetails extends StatelessWidget {
  final DoctorProfileModel profile;

  const DoctorProfileDetails({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfileSectionLabel(
          title: AppCopy.text('text.profile_information_8209ba9c'),
        ),
        ProfileGroupedCard(
          child: ProfileKeyValueRow(
            label: AppCopy.text('text.contact_73ac94c3'),
            value: ProfilePalette.cleanValue(profile.contactNumber),
            isMutedValue: ProfilePalette.isUnset(profile.contactNumber),
            tabular: true,
            showDivider: false,
          ),
        ),
      ],
    );
  }
}

class DoctorDetailRow extends StatelessWidget {
  final String label;
  final String value;

  const DoctorDetailRow({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return ProfileKeyValueRow(
      label: label,
      value: ProfilePalette.cleanValue(value),
      isMutedValue: ProfilePalette.isUnset(value),
      showDivider: false,
    );
  }
}

class DoctorActionButtons extends StatelessWidget {
  final DoctorProfileModel profile;
  final VoidCallback onProfileUpdated;
  final DoctorRepository? repository;

  const DoctorActionButtons({
    super.key,
    required this.profile,
    required this.onProfileUpdated,
    this.repository,
  });

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfileSectionLabel(title: AppCopy.label('Account')),
        ProfileGroupedCard(
          quiet: true,
          child: Column(
            children: [
              ProfileActionTile(
                icon: Icons.edit_outlined,
                title: AppCopy.text('text.edit_profile_44227f2c'),
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (ctx) => DoctorEditProfileModal(
                      profile: profile,
                      repository: repository,
                      onSuccess: () {
                        Navigator.of(ctx).pop();
                        onProfileUpdated();
                      },
                    ),
                  );
                },
              ),
              const LanguagePicker(profileTile: true),
              ProfileActionTile(
                icon: Icons.lock_outline_rounded,
                title: AppCopy.text('text.change_password_87f6bf6e'),
                showDivider: false,
                onTap: () {
                  Navigator.of(
                    context,
                  ).pushNamed(AppRoutes.changePassword, arguments: false);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ProfileGroupedCard(
          quiet: true,
          child: ProfileActionTile(
            icon: Icons.logout_rounded,
            title: AppCopy.text('text.logout_877a6a0b'),
            isDestructive: true,
            showDivider: false,
            onTap: () => _showLogoutConfirmation(context),
          ),
        ),
      ],
    );
  }

  void _showLogoutConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => LogoutDialog(onLogout: () => _performLogout(context)),
    );
  }

  Future<void> _performLogout(BuildContext context) async {
    try {
      await AppDependencies.authRepository.logout();
    } catch (_) {
      // Proceed to clear local caches and return to login even if remote logout fails.
    }
    try {
      await QueryCache.instance.clear();
    } catch (_) {
      // Ignore cache clear failures so navigation is never blocked.
    }
    if (context.mounted) {
      try {
        final queryClient = QueryClientProvider.of(context);
        queryClient.invalidateQueries(DoctorQueryKeys.profile());
        queryClient.invalidateQueries(DoctorQueryKeys.patients());
        queryClient.invalidateQueries(DoctorQueryKeys.notifications());
        queryClient.invalidateQueries(DoctorQueryKeys.notificationsUnread());
      } catch (_) {
        // Ignore if no QueryClientProvider is in scope.
      }
      Navigator.of(
        context,
      ).pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
    }
  }
}

class DoctorEditProfileModal extends StatefulWidget {
  final DoctorProfileModel profile;
  final VoidCallback onSuccess;
  final DoctorRepository? repository;

  const DoctorEditProfileModal({
    super.key,
    required this.profile,
    required this.onSuccess,
    this.repository,
  });

  @override
  State<DoctorEditProfileModal> createState() => _DoctorEditProfileModalState();
}

class _DoctorEditProfileModalState extends State<DoctorEditProfileModal> {
  final _formKey = GlobalKey<FormState>();
  DoctorRepository get _repository =>
      widget.repository ?? AppDependencies.doctorRepository;

  late final TextEditingController _nameController;
  late final TextEditingController _departmentController;
  late final TextEditingController _contactController;

  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.profile.name);
    _departmentController = TextEditingController(
      text: widget.profile.department,
    );
    _contactController = TextEditingController(
      text: PhoneUtils.toLocalDigits(widget.profile.contactNumber),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _departmentController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = <String, dynamic>{};

      if (_nameController.text.trim() != widget.profile.name) {
        data['name'] = _nameController.text.trim();
      }
      if (_departmentController.text.trim() != widget.profile.department) {
        data['department'] = _departmentController.text.trim();
      }
      final existingLocal = PhoneUtils.toLocalDigits(
        widget.profile.contactNumber,
      );
      final trimmedContact = _contactController.text.trim();
      if (trimmedContact != existingLocal) {
        if (trimmedContact.isEmpty) {
          data['contact_number'] = '';
        } else {
          final contactNumber = PhoneUtils.formatForApi(trimmedContact);
          if (contactNumber != null) {
            data['contact_number'] = contactNumber;
          }
        }
      }

      if (data.isEmpty) {
        if (mounted) {
          Navigator.of(context).pop();
        }
        return;
      }

      await _repository.updateProfile(data);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppCopy.text('text.profile_updated_successfully_d53e34c6'),
            ),
            backgroundColor: ProfilePalette.emerald,
          ),
        );
        widget.onSuccess();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return PopScope(
      canPop: !_isLoading,
      child: Container(
        decoration: const BoxDecoration(
          color: ProfilePalette.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(bottom: bottomInset),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: ProfilePalette.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 12, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppCopy.text('text.edit_profile_44227f2c'),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: ProfilePalette.inkPrimary,
                              ),
                            ),
                            Text(
                              AppCopy.text(
                                'text.update_your_profile_information_bcf9318c',
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: ProfilePalette.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: AppCopy.text('text.close_cd86acc3'),
                        onPressed: _isLoading
                            ? null
                            : () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.close,
                          color: ProfilePalette.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: ProfilePalette.divider,
                ),
                Flexible(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_error != null) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: ProfilePalette.dangerSoft,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: ProfilePalette.dangerBorder,
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    color: ProfilePalette.danger,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _error!,
                                      style: const TextStyle(
                                        color: ProfilePalette.danger,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                          _buildTextField(
                            controller: _nameController,
                            label: AppCopy.text('text.name_fe07306'),
                            icon: Icons.person_outline,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return AppCopy.text(
                                  'text.name_is_required_446a223b',
                                );
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          _buildTextField(
                            controller: _departmentController,
                            label: AppCopy.text('text.department_90770c67'),
                            icon: Icons.local_hospital_outlined,
                          ),
                          const SizedBox(height: 14),
                          _buildTextField(
                            controller: _contactController,
                            label: AppCopy.text('text.contact_number_b7360224'),
                            icon: Icons.phone_outlined,
                            keyboardType: TextInputType.phone,
                            helperText: AppCopy.text(
                              'text.91_is_added_automatically_10a7eeeb',
                            ),
                            validator: (value) => PhoneUtils.validate(
                              value,
                              label: AppCopy.text('text.contact_73ac94c3'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: ProfilePalette.surface,
                    border: const Border(
                      top: BorderSide(color: ProfilePalette.border),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, -3),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isLoading
                              ? null
                              : () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: ProfilePalette.inkSecondary,
                            side: const BorderSide(
                              color: ProfilePalette.border,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(AppCopy.text('text.cancel_35afca3b')),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _saveProfile,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: ProfilePalette.navy,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: ProfilePalette.navy
                                .withValues(alpha: 0.55),
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  AppCopy.text('text.save_changes_174a0119'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    String? helperText,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      style: const TextStyle(fontSize: 15, color: ProfilePalette.inkPrimary),
      decoration: profileInputDecoration(
        label: label,
        icon: icon,
        helperText: helperText,
      ),
    );
  }
}
