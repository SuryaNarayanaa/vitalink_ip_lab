import 'package:frontend/core/widgets/common/language_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:frontend/app/routers.dart';
import 'package:frontend/core/config/app_properties.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/query/patient_query_keys.dart';
import 'package:frontend/core/utils/phone_utils.dart';
import 'package:frontend/core/widgets/index.dart';
import 'package:frontend/features/patient/data/patient_repository.dart';

class PatientProfileContent extends StatelessWidget {
  final Map<String, dynamic> profile;
  final VoidCallback onProfileUpdated;
  final Widget? doctorUpdatesSection;

  const PatientProfileContent({
    super.key,
    required this.profile,
    required this.onProfileUpdated,
    this.doctorUpdatesSection,
  });

  void _openEditModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => PatientEditProfileModal(
        profile: profile,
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
    return LayoutBuilder(
      builder: (context, constraints) {
        // Keep the regular two-column phone layout at common 320-350px content
        // widths and reserve the stacked fallback for genuinely narrow spaces.
        final isNarrow = constraints.maxWidth < 300;
        final useSmallerHeader = constraints.maxWidth < 340;
        final targetInr = ProfilePalette.cleanValue(
          profile['targetINR'],
          fallback: '2.0 - 3.0',
        );
        final opNumber = profile['opNumber']?.toString().trim() ?? '';
        final doctorName = profile['doctorName']?.toString().trim() ?? '';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Tier 1: Elevated Primary Focal Card (Identity + Clinical Anchor)
            ProfileFocalCard(
              padding: EdgeInsets.all(useSmallerHeader ? 16 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isNarrow)
                    Column(
                      children: [
                        _buildAvatar(diameter: 60),
                        const SizedBox(height: 10),
                        _buildHeroIdentity(
                          opNumber: opNumber,
                          isCentered: true,
                        ),
                      ],
                    )
                  else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        _buildAvatar(diameter: useSmallerHeader ? 58 : 64),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _buildHeroIdentity(
                            opNumber: opNumber,
                            isCentered: false,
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
                  // Crisp neutral metric well — depth from surface contrast & type scale
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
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
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(
                                      color: ProfilePalette.statusDot,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      AppCopy.label('Target INR'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: ProfilePalette.inkMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                targetInr,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: ProfilePalette.inkPrimary,
                                  height: 1.15,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (doctorName.isNotEmpty) ...[
                          Container(
                            width: 1,
                            height: 36,
                            margin: const EdgeInsets.symmetric(horizontal: 14),
                            color: ProfilePalette.border,
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppCopy.label('Assigned doctor'),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: ProfilePalette.inkMuted,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  doctorName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: ProfilePalette.inkPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Supporting Demographics Strip (deliberately quieter than focal card)
            if (isNarrow)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PatientInfoSmallCard(
                    icon: Icons.calendar_today_outlined,
                    label: AppCopy.text('text.age_8ecbe13c'),
                    value: '${profile['age'] ?? 'N/A'} yrs',
                    color: ProfilePalette.inkSecondary,
                  ),
                  const SizedBox(height: 10),
                  PatientInfoSmallCard(
                    icon: _genderIcon(profile['gender']),
                    label: AppCopy.text('text.gender_a72c0ba0'),
                    value: AppCopy.label(profile['gender']?.toString() ?? 'Not set'),
                    color: ProfilePalette.inkSecondary,
                  ),
                ],
              )
            else
              Row(
                children: [
                  Expanded(
                    child: PatientInfoSmallCard(
                      icon: Icons.calendar_today_outlined,
                      label: AppCopy.text('text.age_8ecbe13c'),
                      value: '${profile['age'] ?? 'N/A'} yrs',
                      color: ProfilePalette.inkSecondary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PatientInfoSmallCard(
                      icon: _genderIcon(profile['gender']),
                      label: AppCopy.text('text.gender_a72c0ba0'),
                      value: AppCopy.label(profile['gender']?.toString() ?? 'Not set'),
                      color: ProfilePalette.inkSecondary,
                    ),
                  ),
                ],
              ),

            const SizedBox(height: 22),

            // Tier 2: Clinical Therapy Details
            ProfileSectionLabel(
              title: AppCopy.text('text.therapy_details_488741e8'),
            ),
            ProfileGroupedCard(
              child: Column(
                children: [
                  ProfileKeyValueRow(
                    label: AppCopy.text('text.therapy_drug_5d5334d0'),
                    value: _displayTherapyDrug(profile['therapyDrug']),
                    isMutedValue: ProfilePalette.isUnset(
                      profile['therapyDrug'],
                    ),
                  ),
                  ProfileKeyValueRow(
                    label: AppCopy.text('text.start_date_1a637601'),
                    value: ProfilePalette.cleanValue(
                      profile['therapyStartDate'],
                    ),
                    isMutedValue: ProfilePalette.isUnset(
                      profile['therapyStartDate'],
                    ),
                    tabular: true,
                  ),
                  ProfileKeyValueRow(
                    label: AppCopy.text('text.next_review_fbb4bd7c'),
                    value: ProfilePalette.cleanValue(profile['nextReviewDate']),
                    isMutedValue: ProfilePalette.isUnset(
                      profile['nextReviewDate'],
                    ),
                    accentValue: !ProfilePalette.isUnset(
                      profile['nextReviewDate'],
                    ),
                    tabular: true,
                    showDivider: false,
                  ),
                ],
              ),
            ),

            // Clinical Doctor Updates (above personal details & account)
            if (doctorUpdatesSection != null) ...[
              const SizedBox(height: 22),
              doctorUpdatesSection!,
            ],

            const SizedBox(height: 22),

            // Tier 2b: Personal & Emergency Contact Details
            PatientProfileDetails(profile: profile),

            const SizedBox(height: 22),

            // Tier 3: Quiet Account & Security Utilities
            PatientActionButtons(
              profile: profile,
              onProfileUpdated: onProfileUpdated,
            ),
          ],
        );
      },
    );
  }

  static IconData _genderIcon(dynamic gender) {
    if (gender == 'Female') return Icons.female;
    if (gender == 'Male') return Icons.male;
    return Icons.person_outline;
  }

  static String _displayTherapyDrug(dynamic raw) {
    final text = raw?.toString().trim() ?? '';
    if (text.isEmpty || text.toUpperCase() == 'N/A') return AppCopy.label('Not recorded');
    return text;
  }

  Widget _buildAvatar({double diameter = 60}) {
    final name = profile['name']?.toString() ?? 'P';
    return Container(
      width: diameter,
      height: diameter,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: ProfilePalette.navy,
      ),
      child: profile['profilePictureUrl'] != null
          ? ClipOval(
              child: Image.network(
                profile['profilePictureUrl']!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => PatientAvatarPlaceholder(
                  name: name,
                  fontSize: diameter * 0.36,
                ),
              ),
            )
          : PatientAvatarPlaceholder(name: name, fontSize: diameter * 0.36),
    );
  }

  Widget _buildHeroIdentity({
    required String opNumber,
    required bool isCentered,
  }) {
    return Column(
      crossAxisAlignment: isCentered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          profile['name'] ?? AppCopy.text('text.patient_name_1d86ace1'),
          textAlign: isCentered ? TextAlign.center : TextAlign.start,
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
        if (opNumber.isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            AppCopy.text(
              'text.op_value1_38c57f2b',
              arguments: {'value1': opNumber},
            ),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: ProfilePalette.inkMuted,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ],
    );
  }
}

class PatientAvatarPlaceholder extends StatelessWidget {
  final String name;
  final double fontSize;

  const PatientAvatarPlaceholder({
    super.key,
    required this.name,
    this.fontSize = 26,
  });

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final parts = name.trim().split(' ').where((e) => e.isNotEmpty).toList();
    String initials;
    if (parts.isEmpty) {
      initials = 'P';
    } else if (parts.length == 1) {
      initials = parts[0][0].toUpperCase();
    } else {
      initials = '${parts[0][0]}${parts[1][0]}'.toUpperCase();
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

class PatientInfoSmallCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const PatientInfoSmallCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: ProfilePalette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ProfilePalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: ProfilePalette.inkMuted, size: 15),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: ProfilePalette.inkMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
              color: ProfilePalette.inkPrimary,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class PatientInfoCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const PatientInfoCard({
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
                  overflow: TextOverflow.ellipsis,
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

class PatientProfileDetails extends StatelessWidget {
  final Map<String, dynamic> profile;

  const PatientProfileDetails({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfileSectionLabel(
          title: AppCopy.text('text.personal_details_1687a8ff'),
        ),
        ProfileGroupedCard(
          child: Column(
            children: [
              ProfileKeyValueRow(
                label: AppCopy.text('text.phone_4930944f'),
                value: ProfilePalette.cleanValue(profile['phone']),
                isMutedValue: ProfilePalette.isUnset(profile['phone']),
                tabular: true,
              ),
              ProfileKeyValueRow(
                label: AppCopy.text('text.caregiver_ae2c28ad'),
                value: ProfilePalette.cleanValue(profile['caregiver']),
                isMutedValue: ProfilePalette.isUnset(profile['caregiver']),
              ),
              ProfileKeyValueRow(
                label: AppCopy.text('text.kin_name_6cf8bbcc'),
                value: ProfilePalette.cleanValue(profile['kinName']),
                isMutedValue: ProfilePalette.isUnset(profile['kinName']),
              ),
              ProfileKeyValueRow(
                label: AppCopy.text('text.kin_phone_9521f96d'),
                value: ProfilePalette.cleanValue(profile['kinPhone']),
                isMutedValue: ProfilePalette.isUnset(profile['kinPhone']),
                tabular: true,
                showDivider: false,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class PatientDetailRow extends StatelessWidget {
  final String label;
  final String value;

  const PatientDetailRow({super.key, required this.label, required this.value});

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

class PatientActionButtons extends StatelessWidget {
  final Map<String, dynamic> profile;
  final VoidCallback onProfileUpdated;

  const PatientActionButtons({
    super.key,
    required this.profile,
    required this.onProfileUpdated,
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
                title: AppCopy.text('text.update_profile_d44bd129'),
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (ctx) => PatientEditProfileModal(
                      profile: profile,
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
      // Best-effort server logout; always clear local caches and return to login.
    }
    try {
      await QueryCache.instance.clear();
    } catch (_) {
      // Cache cleanup must not block navigation to login.
    }
    if (context.mounted) {
      Navigator.of(
        context,
      ).pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
    }
  }
}

class PatientEditProfileModal extends StatefulWidget {
  final Map<String, dynamic> profile;
  final VoidCallback onSuccess;
  final PatientRepository? repository;

  const PatientEditProfileModal({
    super.key,
    required this.profile,
    required this.onSuccess,
    this.repository,
  });

  @override
  State<PatientEditProfileModal> createState() =>
      _PatientEditProfileModalState();
}

class _PatientEditProfileModalState extends State<PatientEditProfileModal> {
  final _formKey = GlobalKey<FormState>();
  final ScrollController _scrollController = ScrollController();

  late final TextEditingController _nameController;
  late final TextEditingController _ageController;
  late final TextEditingController _phoneController;
  late final TextEditingController _caregiverController;
  late final TextEditingController _kinNameController;
  late final TextEditingController _kinPhoneController;
  late final TextEditingController _therapyStartController;

  String? _selectedGender;
  bool _isLoading = false;
  String? _error;

  /// Treat placeholder values like "N/A" as empty for form fields.
  static String _displayOrEmpty(dynamic value) {
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty || text.toUpperCase() == 'N/A') return '';
    return text;
  }

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.profile['name']);
    _ageController = TextEditingController(
      text: widget.profile['age']?.toString() ?? '',
    );
    _phoneController = TextEditingController(
      text: PhoneUtils.toLocalDigits(widget.profile['phone']?.toString()),
    );
    // Caregiver maps to next_of_kin.relation; kin name maps to next_of_kin.name.
    _caregiverController = TextEditingController(
      text: _displayOrEmpty(widget.profile['kinRelation']),
    );
    _kinNameController = TextEditingController(
      text: _displayOrEmpty(widget.profile['kinName']),
    );
    _kinPhoneController = TextEditingController(
      text: PhoneUtils.toLocalDigits(widget.profile['kinPhone']?.toString()),
    );
    // Therapy start is clinician-owned; show for context only (not submitted).
    final therapyStart = _displayOrEmpty(widget.profile['therapyStartDate']);
    _therapyStartController = TextEditingController(text: therapyStart);
    final gender = widget.profile['gender']?.toString();
    _selectedGender =
        (gender == 'Male' || gender == 'Female' || gender == 'Other')
        ? gender
        : null;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _nameController.dispose();
    _ageController.dispose();
    _phoneController.dispose();
    _caregiverController.dispose();
    _kinNameController.dispose();
    _kinPhoneController.dispose();
    _therapyStartController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) {
      final field = _formKey.currentState!.validateGranularly().first;
      await Scrollable.ensureVisible(
        field.context,
        alignment: 0.2,
        duration: const Duration(milliseconds: 200),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Backend updateProfileSchema is strict and only accepts demographics
      // (+ medical_history). medical_config / therapy_start_date are doctor-only
      // and are rejected with "Validation failed" if sent.
      final demographics = <String, dynamic>{};

      demographics['name'] = _nameController.text.trim();
      if (_ageController.text.isNotEmpty) {
        final age = int.tryParse(_ageController.text.trim());
        if (age != null && age > 0) {
          demographics['age'] = age;
        }
      }
      if (_selectedGender != null) {
        demographics['gender'] = _selectedGender;
      }
      final phoneNumber = PhoneUtils.formatForApi(_phoneController.text);
      if (phoneNumber != null) {
        demographics['phone'] = phoneNumber;
      }

      final nextOfKin = <String, dynamic>{};
      final kinName = _kinNameController.text.trim();
      nextOfKin['name'] = kinName.toUpperCase() == 'N/A' ? '' : kinName;
      final kinPhone = PhoneUtils.formatForApi(_kinPhoneController.text);
      nextOfKin['phone'] = kinPhone ?? '';
      final caregiverRelation = _caregiverController.text.trim();
      nextOfKin['relation'] = caregiverRelation.toUpperCase() == 'N/A'
          ? ''
          : caregiverRelation;
      demographics['next_of_kin'] = nextOfKin;

      await (widget.repository ?? AppDependencies.patientRepository)
          .updateProfile(demographics: demographics);

      if (mounted) {
        try {
          final queryClient = QueryClientProvider.of(context);
          queryClient.invalidateQueries(PatientQueryKeys.profileFull());
          queryClient.invalidateQueries(PatientQueryKeys.homeData());
        } catch (_) {
          // Ignore if modal is mounted outside QueryClientProvider in tests.
        }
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
      if (mounted) {
        final message = e is ApiException ? e.message : e.toString();
        setState(() => _error = message);
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      }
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
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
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
                              AppCopy.text('text.update_profile_d44bd129'),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: ProfilePalette.inkPrimary,
                              ),
                            ),
                            Text(
                              AppCopy.text(
                                'text.keep_your_medical_and_contact_information_curren_92976146',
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
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                    child: Form(
                      key: _formKey,
                      child: Column(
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
                          ProfileSectionLabel(title: AppCopy.label('Demographics')),
                          _buildTextField(
                            controller: _nameController,
                            label: AppCopy.text('text.name_fe07306'),
                            icon: Icons.person_outline,
                            validator: (v) =>
                                (v?.trim().isEmpty ?? true) ? AppCopy.label('Required') : null,
                          ),
                          const SizedBox(height: 14),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final isCompact = constraints.maxWidth < 380;

                              return isCompact
                                  ? Column(
                                      children: [
                                        _buildTextField(
                                          controller: _ageController,
                                          validator: validatePatientAge,
                                          label: AppCopy.text(
                                            'text.age_8ecbe13c',
                                          ),
                                          icon: Icons.calendar_today_outlined,
                                          keyboardType: TextInputType.number,
                                        ),
                                        const SizedBox(height: 14),
                                        _buildDropdownField(
                                          label: AppCopy.text(
                                            'text.gender_a72c0ba0',
                                          ),
                                          value: _selectedGender,
                                          items: ['Male', 'Female', 'Other'],
                                          onChanged: (v) => setState(
                                            () => _selectedGender = v,
                                          ),
                                        ),
                                      ],
                                    )
                                  : Row(
                                      children: [
                                        Expanded(
                                          child: _buildTextField(
                                            controller: _ageController,
                                            validator: validatePatientAge,
                                            label: AppCopy.text(
                                              'text.age_8ecbe13c',
                                            ),
                                            icon: Icons.calendar_today_outlined,
                                            keyboardType: TextInputType.number,
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: _buildDropdownField(
                                            label: AppCopy.text(
                                              'text.gender_a72c0ba0',
                                            ),
                                            value: _selectedGender,
                                            items: ['Male', 'Female', 'Other'],
                                            onChanged: (v) => setState(
                                              () => _selectedGender = v,
                                            ),
                                          ),
                                        ),
                                      ],
                                    );
                            },
                          ),
                          const SizedBox(height: 14),
                          _buildTextField(
                            controller: _phoneController,
                            label: AppCopy.text('text.phone_number_f25088d8'),
                            icon: Icons.phone_outlined,
                            keyboardType: TextInputType.phone,
                            helperText: AppCopy.text(
                              'text.91_is_added_automatically_10a7eeeb',
                            ),
                            validator: (v) => PhoneUtils.validate(
                              v,
                              label: AppCopy.text('text.phone_4930944f'),
                            ),
                          ),
                          const SizedBox(height: 22),
                          ProfileSectionLabel(title: AppCopy.label('Caregiver & kin')),
                          _buildTextField(
                            controller: _caregiverController,
                            label: AppCopy.label('Next of Kin / Caregiver Relation'),
                            icon: Icons.handshake_outlined,
                          ),
                          const SizedBox(height: 14),
                          _buildTextField(
                            controller: _kinNameController,
                            label: AppCopy.text(
                              'text.next_of_kin_name_eedb63ce',
                            ),
                            icon: Icons.family_restroom_outlined,
                          ),
                          const SizedBox(height: 14),
                          _buildTextField(
                            controller: _kinPhoneController,
                            label: AppCopy.text(
                              'text.kin_phone_number_7fc307d6',
                            ),
                            icon: Icons.contact_phone_outlined,
                            keyboardType: TextInputType.phone,
                            helperText: AppCopy.text(
                              'text.use_a_10_digit_indian_number_a56679a4',
                            ),
                            validator: (v) => PhoneUtils.validate(
                              v,
                              label: AppCopy.text('text.kin_phone_9521f96d'),
                            ),
                          ),
                          const SizedBox(height: 22),
                          ProfileSectionLabel(
                            title: AppCopy.label('Therapy configuration'),
                          ),
                          _buildTextField(
                            controller: _therapyStartController,
                            label: AppCopy.text(
                              'text.start_date_dd_mm_yyyy_60ab8a88',
                            ),
                            icon: Icons.date_range_outlined,
                            readOnly: true,
                            helperText: AppCopy.text(
                              'text.managed_by_your_doctor_not_editable_here_10f176b0',
                            ),
                            suffixIcon: const Icon(
                              Icons.lock_outline,
                              color: ProfilePalette.inkMuted,
                              size: 18,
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
    bool readOnly = false,
    VoidCallback? onTap,
    Widget? suffixIcon,
    String? helperText,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      readOnly: readOnly,
      onTap: onTap,
      style: const TextStyle(fontSize: 15, color: ProfilePalette.inkPrimary),
      decoration: profileInputDecoration(
        label: label,
        icon: icon,
        suffixIcon: suffixIcon,
        helperText: helperText,
      ),
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String? value,
    required List<String> items,
    required Function(String?) onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      items: items
          .map((i) => DropdownMenuItem(value: i, child: Text(AppCopy.label(i))))
          .toList(),
      onChanged: onChanged,
      decoration: profileInputDecoration(label: label),
    );
  }
}

/// The persisted patient age is optional, but provided values are integral 1-120.
String? validatePatientAge(String? value) {
  if (value == null || value.trim().isEmpty) return null;
  final age = int.tryParse(value.trim());
  if (age == null || age < 1 || age > 120) {
    return AppCopy.label('Enter a whole-number age between 1 and 120');
  }
  return null;
}
