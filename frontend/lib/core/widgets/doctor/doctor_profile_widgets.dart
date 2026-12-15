import 'package:frontend/core/config/app_properties.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/query/doctor_query_keys.dart';
import 'package:frontend/app/routers.dart';
import 'package:frontend/core/utils/phone_utils.dart';
import 'package:frontend/features/doctor/data/doctor_repository.dart';
import 'package:frontend/features/doctor/models/doctor_profile_model.dart';
import 'package:frontend/core/widgets/index.dart';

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

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final hasValidAvatar = _hasValidPictureUrl(profile.profilePictureUrl);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Profile Avatar
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFF7643), Color(0xFFFF9F88)],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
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
        PortalLayout.sectionSpacerTight,

        // Doctor Name
        Text(
          profile.name,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: Colors.black87,
          ),
          textAlign: TextAlign.center,
        ),
        PortalLayout.labelSpacer,

        // Department Badge
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: PortalLayout.cardPadding,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFFFF7643).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFFF7643), width: 1.5),
          ),
          child: Text(
            profile.department,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFFFF7643),
            ),
          ),
        ),
        PortalLayout.sectionSpacer,

        // Info Cards — tight group
        DoctorInfoCard(
          icon: Icons.people,
          label: AppCopy.text('text.patients_7364b4f7'),
          value: profile.patientsCount.toString(),
          color: const Color(0xFF6366F1),
        ),
        PortalLayout.itemSpacer,

        if (profile.contactNumber != null) ...[
          DoctorInfoCard(
            icon: Icons.phone,
            label: AppCopy.text('text.contact_73ac94c3'),
            value: profile.contactNumber!,
            color: const Color(0xFF10B981),
          ),
          PortalLayout.itemSpacer,
        ],

        // Profile Details Section
        DoctorProfileDetails(profile: profile),
        PortalLayout.sectionSpacer,

        // Action Buttons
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

  const DoctorAvatarPlaceholder({super.key, required this.name});

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final parts = name.trim().split(' ').where((e) => e.isNotEmpty).toList();
    String initials;
    if (parts.isEmpty) {
      initials = '?';
    } else if (parts.length == 1) {
      initials = parts[0][0].toUpperCase();
    } else {
      initials = '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return Center(
      child: Text(
        initials,
        style: const TextStyle(
          fontSize: 48,
          fontWeight: FontWeight.w700,
          color: Colors.white,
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
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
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
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppCopy.text('text.profile_information_8209ba9c'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 14),
          DoctorDetailRow(
            label: AppCopy.text('text.name_fe07306'),
            value: profile.name,
          ),
          const SizedBox(height: 12),
          DoctorDetailRow(
            label: AppCopy.text('text.department_90770c67'),
            value: profile.department,
          ),
          if (profile.contactNumber != null) ...[
            const SizedBox(height: 12),
            DoctorDetailRow(
              label: AppCopy.text('text.contact_73ac94c3'),
              value: profile.contactNumber!,
            ),
          ],
          const SizedBox(height: 12),
          DoctorDetailRow(
            label: AppCopy.text('text.total_patients_170282a9'),
            value: profile.patientsCount.toString(),
          ),
        ],
      ),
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
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: Colors.black54,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
        ),
      ],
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
        ElevatedButton.icon(
          onPressed: () {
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
          icon: const Icon(Icons.edit),
          label: Text(AppCopy.text('text.edit_profile_44227f2c')),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFF7643),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => _showLogoutConfirmation(context),
          icon: const Icon(Icons.logout),
          label: Text(AppCopy.text('text.logout_877a6a0b')),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.red,
            side: const BorderSide(color: Colors.red, width: 1.5),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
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
            backgroundColor: Color(0xFF10B981),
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
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return PopScope(
      canPop: !_isLoading,
      child: Container(
        margin: EdgeInsets.only(bottom: bottomInset),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Handle bar
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5E7EB),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Header
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF7643).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.edit,
                        color: Color(0xFFFF7643),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppCopy.text('text.edit_profile_44227f2c'),
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1F2937),
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            AppCopy.text(
                              'text.update_your_profile_information_bcf9318c',
                            ),
                            style: TextStyle(
                              fontSize: 14,
                              color: Color(0xFF6B7280),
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
                      icon: const Icon(Icons.close, color: Color(0xFF6B7280)),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Error message
                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Color(0xFFDC2626),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _error!,
                            style: const TextStyle(
                              color: Color(0xFFDC2626),
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Name field
                _buildTextField(
                  controller: _nameController,
                  label: AppCopy.text('text.name_fe07306'),
                  icon: Icons.person_outline,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return AppCopy.text('text.name_is_required_446a223b');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Department field
                _buildTextField(
                  controller: _departmentController,
                  label: AppCopy.text('text.department_90770c67'),
                  icon: Icons.business_outlined,
                ),
                const SizedBox(height: 16),

                // Contact field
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
                const SizedBox(height: 24),

                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isLoading
                            ? null
                            : () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF6B7280),
                          side: const BorderSide(color: Color(0xFFE5E7EB)),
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
                          backgroundColor: const Color(0xFFFF7643),
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: const Color(0xFFFFB99A),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(AppCopy.text('text.save_changes_174a0119')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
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
      style: const TextStyle(fontSize: 15, color: Color(0xFF1F2937)),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Color(0xFF6B7280), fontSize: 14),
        prefixIcon: Icon(icon, color: const Color(0xFF9CA3AF), size: 22),
        helperText: helperText,
        filled: true,
        fillColor: const Color(0xFFF9FAFB),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFFF7643), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFDC2626)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFDC2626), width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
    );
  }
}
