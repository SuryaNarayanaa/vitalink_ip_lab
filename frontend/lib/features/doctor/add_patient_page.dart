import 'package:frontend/core/config/app_properties.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:frontend/core/constants/layout.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/query/doctor_query_keys.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/utils/phone_utils.dart';
import 'package:frontend/features/doctor/data/doctor_repository.dart';
import 'package:frontend/features/doctor/models/doctor_profile_model.dart';
import 'package:styled_widget/styled_widget.dart';

class PatientMedicalHistoryDraft {
  final diagnosis = TextEditingController();
  final duration = TextEditingController();
  String unit = 'Days';

  Map<String, dynamic>? toPayload() {
    if (diagnosis.text.trim().isEmpty && duration.text.trim().isEmpty) {
      return null;
    }
    return {
      if (diagnosis.text.trim().isNotEmpty) 'diagnosis': diagnosis.text.trim(),
      if (duration.text.trim().isNotEmpty) ...{
        'duration_value': double.tryParse(duration.text.trim()),
        'duration_unit': unit,
      },
    };
  }

  void dispose() {
    diagnosis.dispose();
    duration.dispose();
  }
}

class AddPatientForm extends StatefulWidget {
  const AddPatientForm({super.key, this.onSuccess, this.repository});

  final VoidCallback? onSuccess;
  final DoctorRepository? repository;

  @override
  State<AddPatientForm> createState() => _AddPatientFormState();
}

class _AddPatientFormState extends State<AddPatientForm> {
  final _formKey = GlobalKey<FormState>();
  DoctorRepository get _repo =>
      widget.repository ?? AppDependencies.doctorRepository;

  final _nameCtrl = TextEditingController();
  final _opCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  final _targetMinCtrl = TextEditingController();
  final _targetMaxCtrl = TextEditingController();
  final _therapyStartCtrl = TextEditingController();
  final _kinNameCtrl = TextEditingController();
  final _kinContactCtrl = TextEditingController();

  final _monCtrl = TextEditingController();
  final _tueCtrl = TextEditingController();
  final _wedCtrl = TextEditingController();
  final _thuCtrl = TextEditingController();
  final _friCtrl = TextEditingController();
  final _satCtrl = TextEditingController();
  final _sunCtrl = TextEditingController();

  final _medicalHistories = <PatientMedicalHistoryDraft>[
    PatientMedicalHistoryDraft(),
  ];

  String _gender = 'Male';
  String? _therapy;
  final Map<String, bool> _dayEnabled = {
    'Mon': false,
    'Tue': false,
    'Wed': false,
    'Thu': false,
    'Fri': false,
    'Sat': false,
    'Sun': false,
  };
  DateTime? _therapyStartDate;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _opCtrl.dispose();
    _ageCtrl.dispose();
    _contactCtrl.dispose();
    _targetMinCtrl.dispose();
    _targetMaxCtrl.dispose();
    _therapyStartCtrl.dispose();
    _kinNameCtrl.dispose();
    _kinContactCtrl.dispose();
    _monCtrl.dispose();
    _tueCtrl.dispose();
    _wedCtrl.dispose();
    _thuCtrl.dispose();
    _friCtrl.dispose();
    _satCtrl.dispose();
    _sunCtrl.dispose();
    for (final entry in _medicalHistories) {
      entry.dispose();
    }
    super.dispose();
  }

  Map<String, dynamic> _buildPayload() {
    double? numFromCtrl(TextEditingController c) {
      final v = c.text.trim();
      if (v.isEmpty) return null;
      return double.tryParse(v);
    }

    Map<String, double>? dosage() {
      final map = <String, double>{};
      void add(String key, String dayLabel, TextEditingController c) {
        if (_dayEnabled[dayLabel] != true) return;
        final v = numFromCtrl(c);
        if (v != null) map[key] = v;
      }

      add('monday', 'Mon', _monCtrl);
      add('tuesday', 'Tue', _tueCtrl);
      add('wednesday', 'Wed', _wedCtrl);
      add('thursday', 'Thu', _thuCtrl);
      add('friday', 'Fri', _friCtrl);
      add('saturday', 'Sat', _satCtrl);
      add('sunday', 'Sun', _sunCtrl);
      return map.isEmpty ? null : map;
    }

    final medicalHistory = _medicalHistories
        .map((entry) => entry.toPayload())
        .whereType<Map<String, dynamic>>()
        .toList();

    final payload = <String, dynamic>{
      'name': _nameCtrl.text.trim(),
      'op_num': _opCtrl.text.trim(),
      'age': _ageCtrl.text.trim().isEmpty
          ? null
          : int.tryParse(_ageCtrl.text.trim()),
      'gender': _gender,
      'contact_no': PhoneUtils.formatForApi(_contactCtrl.text),
      'target_inr_min': numFromCtrl(_targetMinCtrl),
      'target_inr_max': numFromCtrl(_targetMaxCtrl),
      'therapy': _therapy,
      'therapy_start_date': _therapyStartCtrl.text.trim().isEmpty
          ? null
          : _therapyStartCtrl.text.trim(),
      'prescription': dosage(),
      'medical_history': medicalHistory.isEmpty ? null : medicalHistory,
      'kin_name': _kinNameCtrl.text.trim().isEmpty
          ? null
          : _kinNameCtrl.text.trim(),
      'kin_contact_number': PhoneUtils.formatForApi(_kinContactCtrl.text),
    };

    payload.removeWhere((key, value) => value == null);
    return payload;
  }

  void _resetForm() {
    _nameCtrl.clear();
    _opCtrl.clear();
    _ageCtrl.clear();
    _contactCtrl.clear();
    _targetMinCtrl.clear();
    _targetMaxCtrl.clear();
    _therapyStartCtrl.clear();
    _kinNameCtrl.clear();
    _kinContactCtrl.clear();
    _monCtrl.clear();
    _tueCtrl.clear();
    _wedCtrl.clear();
    _thuCtrl.clear();
    _friCtrl.clear();
    _satCtrl.clear();
    _sunCtrl.clear();
    for (final entry in _medicalHistories) {
      entry.dispose();
    }
    _medicalHistories
      ..clear()
      ..add(PatientMedicalHistoryDraft());
    _gender = 'Male';
    _therapy = null;
    _therapyStartDate = null;
    for (final key in _dayEnabled.keys) {
      _dayEnabled[key] = false;
    }
    _formKey.currentState?.reset();
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _pickTherapyDate() async {
    final now = DateTime.now();
    final initial = _therapyStartDate ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1950),
      lastDate: DateTime(now.year + 5),
      helpText: AppCopy.label('Select therapy start date'),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(
              context,
            ).colorScheme.copyWith(primary: const Color(0xFF6B5FB3)),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );

    if (picked != null) {
      _therapyStartDate = picked;
      final formatted =
          '${picked.day.toString().padLeft(2, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.year}';
      _therapyStartCtrl.text = formatted;
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return UseMutation<Map<String, dynamic>, Map<String, dynamic>>(
      options: MutationOptions<Map<String, dynamic>, Map<String, dynamic>>(
        mutationFn: _repo.addPatient,
        onSuccess: (data, variables) async {
          if (!context.mounted) return;
          final queryClient = QueryClientProvider.of(context);
          queryClient.invalidateQueries(DoctorQueryKeys.patients());
          queryClient.invalidateQueries(DoctorQueryKeys.profile());
          final temporaryPassword = data['temporary_password'] as String?;
          if (temporaryPassword != null && context.mounted) {
            await showDialog<void>(
              context: context,
              barrierDismissible: false,
              builder: (dialogContext) => AlertDialog(
                title: Text(
                  AppCopy.text('text.patient_account_created_5e5117e9'),
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppCopy.text(
                        'text.share_this_one_time_password_with_the_patient_th_4e068ba0',
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      AppCopy.text('text.temporary_password_a3435015'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(child: SelectableText(temporaryPassword)),
                        IconButton(
                          tooltip: AppCopy.label('Copy password'),
                          icon: const Icon(Icons.copy_rounded, size: 20),
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: temporaryPassword),
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    AppCopy.label('Temporary password copied to clipboard'),
                                  ),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                actions: [
                  TextButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: temporaryPassword),
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              AppCopy.label('Temporary password copied to clipboard'),
                            ),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: Text(AppCopy.label('Copy password')),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: Text(
                      AppCopy.text('text.i_have_recorded_it_securely_493ad4f3'),
                    ),
                  ),
                ],
              ),
            );
          }
          if (!context.mounted) return;
          _resetForm();
          widget.onSuccess?.call();
        },
        onError: (error, variables) {
          if (!context.mounted) return;
          final message = error is ApiException
              ? error.message
              : error.toString();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppCopy.text(
                  'text.failed_value1_bf6fa26',
                  arguments: {'value1': (message).toString()},
                ),
              ),
            ),
          );
        },
      ),
      builder: (context, mutation) {
        final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
        return ScrollConfiguration(
          behavior: const MaterialScrollBehavior().copyWith(
            physics: const BouncingScrollPhysics(),
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              PortalLayout.pageGutter,
              PortalLayout.pageTop,
              PortalLayout.pageGutter,
              PortalLayout.pageBottomShell + keyboardInset,
            ),
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _DoctorGreeting(repository: _repo),
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.96),
                    borderRadius: BorderRadius.circular(
                      PortalLayout.cardRadius + 4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _sectionTitle(AppCopy.label('Patient Details')),
                            _buildTextField(
                              _nameCtrl,
                              AppCopy.label('Name'),
                              hint: AppCopy.label('Enter patient name'),
                              isRequired: true,
                            ),
                            _buildTextField(
                              _opCtrl,
                              AppCopy.label('OP Number'),
                              hint: AppCopy.label('Enter OP number'),
                              isRequired: true,
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildTextField(
                                    _ageCtrl,
                                    AppCopy.label('Age'),
                                    hint: AppCopy.label('Enter patient age'),
                                    keyboard: TextInputType.number,
                                    numeric: true,
                                    integerOnly: true,
                                    min: 1,
                                    max: 120,
                                  ),
                                ),
                                PortalLayout.columnSpacer,
                                Expanded(
                                  child: _buildDropdown(
                                    AppCopy.label('Gender'),
                                    _gender,
                                    ['Male', 'Female', 'Other'],
                                    (v) => setState(() => _gender = v),
                                    isRequired: true,
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildTextField(
                                    _targetMinCtrl,
                                    AppCopy.label('Target INR Min'),
                                    hint: AppCopy.label('Min'),
                                    isRequired: true,
                                    numeric: true,
                                    min: 0,
                                    minExclusive: true,
                                    keyboard:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                  ),
                                ),
                                PortalLayout.columnSpacer,
                                Expanded(
                                  child: _buildTextField(
                                    _targetMaxCtrl,
                                    AppCopy.label('Target INR Max'),
                                    hint: AppCopy.label('Max'),
                                    isRequired: true,
                                    numeric: true,
                                    min: 0,
                                    minExclusive: true,
                                    greaterThan: _targetMinCtrl,
                                    keyboard:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                            _buildDropdown(
                              AppCopy.label('Therapy'),
                              _therapy,
                              _therapyOptions,
                              (v) => setState(() => _therapy = v),
                              isRequired: true,
                            ),
                            PortalLayout.fieldSpacer,
                            _medicalHistoryCard(),
                            PortalLayout.sectionSpacerTight,
                            _buildDateField(
                              controller: _therapyStartCtrl,
                              label: AppCopy.text(
                                'text.therapy_start_date_120b2732',
                              ),
                              hint: 'dd-mm-yyyy',
                              isRequired: true,
                              onTap: _pickTherapyDate,
                            ),
                            PortalLayout.itemSpacer,
                            _sectionTitle(AppCopy.label('Prescription (Optional)')),
                            _dosageList(),
                            PortalLayout.sectionSpacerTight,
                            _buildTextField(
                              _contactCtrl,
                              AppCopy.label('Contact'),
                              hint: AppCopy.label('10-digit Indian number (+91 automatic)'),
                              isRequired: true,
                              keyboard: TextInputType.phone,
                              validator: (value) => PhoneUtils.validate(
                                value,
                                label: AppCopy.text('text.contact_73ac94c3'),
                                required: true,
                              ),
                            ),
                            _buildTextField(
                              _kinNameCtrl,
                              AppCopy.label('Kin Name'),
                              hint: AppCopy.label('Enter Kin name'),
                              isRequired: true,
                            ),
                            _buildTextField(
                              _kinContactCtrl,
                              AppCopy.label('Kin Contact'),
                              hint: AppCopy.label('10-digit Indian number'),
                              isRequired: true,
                              keyboard: TextInputType.phone,
                              validator: (value) => PhoneUtils.validate(
                                value,
                                label: AppCopy.text(
                                  'text.kin_contact_996558b9',
                                ),
                                required: true,
                              ),
                            ),
                            PortalLayout.itemSpacer,
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: mutation.isLoading
                                    ? null
                                    : () {
                                        if (_formKey.currentState?.validate() ??
                                            false) {
                                          mutation.mutate(_buildPayload());
                                        }
                                      },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: Colors.black,
                                  elevation: 0,
                                  side: const BorderSide(
                                    color: Colors.black87,
                                    width: 1,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: PortalLayout.cardPadding,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      PortalLayout.controlRadius,
                                    ),
                                  ),
                                ),
                                child: mutation.isLoading
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(
                                        AppCopy.text(
                                          'text.add_patient_243c1f9d',
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ).padding(all: PortalLayout.cardPaddingComfortable),
                      ),
                    ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(
      bottom: AppSpacing.xs,
      top: PortalLayout.itemGap,
    ),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: Colors.black87,
      ),
    ),
  );

  Widget _medicalHistoryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(PortalLayout.itemGap),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F7FB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppCopy.text('text.medical_history_880a54f4'),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 10),
          for (final entry in _medicalHistories)
            Column(
              key: ObjectKey(entry),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_medicalHistories.length > 1)
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      tooltip:
                          AppCopy.label('Remove medical history {value1}', {'value1': (_medicalHistories.indexOf(entry) + 1).toString()}),
                      onPressed: () {
                        setState(() => _medicalHistories.remove(entry));
                        entry.dispose();
                      },
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                  ),
                _buildTextField(
                  entry.diagnosis,
                  AppCopy.label('Diagnosis'),
                  hint: AppCopy.label('Enter diagnosis'),
                ),
                Row(
                  children: [
                    Expanded(
                      child: _buildTextField(
                        entry.duration,
                        AppCopy.label('Duration'),
                        hint: AppCopy.label('Duration'),
                        keyboard: TextInputType.number,
                        numeric: true,
                        min: 0,
                        minExclusive: true,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildDropdown(
                        AppCopy.label('Unit'),
                        entry.unit,
                        _durationUnits,
                        (v) => setState(() => entry.unit = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
            ),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _medicalHistories.length >= 50
                  ? null
                  : () => setState(
                      () => _medicalHistories.add(PatientMedicalHistoryDraft()),
                    ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                side: const BorderSide(color: Colors.black87, width: 1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                AppCopy.text('text.add_medical_history_4e7a88da'),
                style: TextStyle(
                  color: Colors.black87,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label, {
    String? hint,
    bool isRequired = false,
    TextInputType keyboard = TextInputType.text,
    bool readOnly = false,
    bool numeric = false,
    bool integerOnly = false,
    double? min,
    double? max,
    bool minExclusive = false,
    TextEditingController? greaterThan,
    VoidCallback? onTap,
    Widget? suffix,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isRequired ? '$label *' : label,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboard,
          readOnly: readOnly,
          onTap: onTap,
          validator: (value) {
            if (validator != null) return validator(value);
            if (isRequired && (value == null || value.trim().isEmpty)) {
              return AppCopy.text(
                'text.value1_is_required_cffdebb0',
                arguments: {'value1': (label).toString()},
              );
            }
            final text = value?.trim() ?? '';
            if (numeric && text.isNotEmpty) {
              final parsed = double.tryParse(text);
              if (parsed == null || !parsed.isFinite) {
                return AppCopy.text(
                  'text.value1_must_be_a_valid_number_1467724b',
                  arguments: {'value1': (label).toString()},
                );
              }
              if (integerOnly && parsed != parsed.truncateToDouble()) {
                return AppCopy.text(
                  'text.value1_must_be_a_whole_number_eaa79d14',
                  arguments: {'value1': (label).toString()},
                );
              }
              if (min != null &&
                  (minExclusive ? parsed <= min : parsed < min)) {
                return minExclusive
                    ? AppCopy.text(
                        'text.value1_must_be_greater_than_value2_38ff926b',
                        arguments: {
                          'value1': (label).toString(),
                          'value2': (min).toString(),
                        },
                      )
                    : AppCopy.text(
                        'text.value1_must_be_at_least_value2_4ac0fdf0',
                        arguments: {
                          'value1': (label).toString(),
                          'value2': (min).toString(),
                        },
                      );
              }
              if (max != null && parsed > max) {
                return AppCopy.text(
                  'text.value1_must_not_exceed_value2_10907cc',
                  arguments: {
                    'value1': (label).toString(),
                    'value2': (max).toString(),
                  },
                );
              }
              final comparison = greaterThan == null
                  ? null
                  : double.tryParse(greaterThan.text.trim());
              if (comparison != null && parsed <= comparison) {
                return AppCopy.text(
                  'text.value1_must_be_greater_than_target_inr_min_e9ad43ae',
                  arguments: {'value1': (label).toString()},
                );
              }
            }
            return null;
          },
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: Colors.white,
            suffixIcon: suffix,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF6B5FB3)),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
          ),
        ),
      ],
    ).padding(bottom: 12);
  }

  Widget _buildDateField({
    required TextEditingController controller,
    required String label,
    String? hint,
    bool isRequired = false,
    required VoidCallback onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isRequired ? '$label *' : label,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          readOnly: true,
          onTap: onTap,
          validator: (value) {
            if (isRequired && (value == null || value.trim().isEmpty)) {
              return AppCopy.text(
                'text.value1_is_required_cffdebb0',
                arguments: {'value1': (label).toString()},
              );
            }
            return null;
          },
          decoration: InputDecoration(
            hintText: hint,
            suffixIcon: const Icon(
              Icons.calendar_today,
              color: Color(0xFF6B7280),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF6B5FB3)),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
          ),
        ),
      ],
    ).padding(bottom: 12);
  }

  Widget _buildDropdown(
    String label,
    String? value,
    List<String> items,
    ValueChanged<String> onChanged, {
    bool isRequired = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isRequired ? '$label *' : label,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          icon: Icon(
            Icons.keyboard_arrow_down,
            color: Colors.grey[700],
            size: 24,
          ),
          validator: (selectedValue) {
            if (isRequired &&
                (selectedValue == null || selectedValue.trim().isEmpty)) {
              return AppCopy.text(
                'text.value1_is_required_cffdebb0',
                arguments: {'value1': (label).toString()},
              );
            }
            return null;
          },
          decoration: InputDecoration(
            hintText: AppCopy.text('text.select_3e892b4d'),
            hintStyle: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF6B5FB3)),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
          ),
          items: items
              .map(
                (e) => DropdownMenuItem<String>(
                  value: e,
                  child: Text(
                    AppCopy.label(e),
                    style: const TextStyle(
                      color: Colors.black87,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
          dropdownColor: Colors.white,
          borderRadius: BorderRadius.circular(12),
          menuMaxHeight: 300,
        ),
      ],
    ).padding(bottom: 12);
  }

  Widget _dosageList() {
    return Column(
      children: [
        _dayDose('Mon', _monCtrl),
        _dayDose('Tue', _tueCtrl),
        _dayDose('Wed', _wedCtrl),
        _dayDose('Thu', _thuCtrl),
        _dayDose('Fri', _friCtrl),
        _dayDose('Sat', _satCtrl),
        _dayDose('Sun', _sunCtrl),
      ],
    );
  }

  Widget _dayDose(String day, TextEditingController ctrl) {
    final enabled = _dayEnabled[day] ?? false;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Semantics(
            label: AppCopy.label('Enable {value1} dosage', {'value1': (AppCopy.label(day)).toString()}),
            toggled: enabled,
            child: Switch(
              value: enabled,
              onChanged: (v) => setState(() => _dayEnabled[day] = v),
              activeThumbColor: const Color(0xFF30C86B),
              activeTrackColor: const Color(0xFFE7F7EF),
              materialTapTargetSize: MaterialTapTargetSize.padded,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 48,
            child: Text(
              AppCopy.label(day),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          const Spacer(),
          SizedBox(
            width: 100,
            child: TextFormField(
              controller: ctrl,
              enabled: enabled,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (value) {
                if (!enabled) return null;
                final text = value?.trim() ?? '';
                if (text.isEmpty) {
                  return AppCopy.text(
                    'text.value1_dose_is_required_6246576b',
                    arguments: {'value1': (day).toString()},
                  );
                }
                final dose = double.tryParse(text);
                if (dose == null || !dose.isFinite) {
                  return AppCopy.text(
                    'text.value1_dose_must_be_numeric_b8a39b73',
                    arguments: {'value1': (day).toString()},
                  );
                }
                if (dose <= 0) {
                  return AppCopy.text(
                    'text.value1_dose_must_be_greater_than_0_230574d9',
                    arguments: {'value1': (day).toString()},
                  );
                }
                return null;
              },
              decoration: InputDecoration(
                hintText: AppCopy.text('text.mg_6a2e2dcd'),
                suffixText: 'mg',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFF6B5FB3)),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<String> get _therapyOptions => const [
    'Warfarin',
    'Heparin',
    'Dabigatran',
    'Rivaroxaban',
    'Acitrom',
  ];

  List<String> get _durationUnits => const ['Days', 'Weeks', 'Months', 'Years'];
}

class AddPatientPage extends StatelessWidget {
  const AddPatientPage({super.key, this.repository});

  final DoctorRepository? repository;

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(AppCopy.text('text.add_patient_243c1f9d')),
        backgroundColor: const Color(0xFFC8B5E1),
        foregroundColor: const Color(0xFF1F2937),
        elevation: 0,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFC8B5E1), Color(0xFFF8C7D7)],
          ),
        ),
        child: SafeArea(
          top: false,
          child: AddPatientForm(repository: repository),
        ),
      ),
    );
  }
}

class _DoctorGreeting extends StatelessWidget {
  const _DoctorGreeting({this.repository});

  final DoctorRepository? repository;

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final repo = repository ?? AppDependencies.doctorRepository;
    return UseQuery<DoctorProfileModel>(
      options: QueryOptions<DoctorProfileModel>(
        queryKey: DoctorQueryKeys.profile(),
        queryFn: repo.getDoctorProfile,
      ),
      builder: (context, query) {
        final doctorName = query.isSuccess ? query.data?.name.trim() : null;
        if (doctorName == null ||
            doctorName.isEmpty ||
            doctorName.toLowerCase() == 'unknown') {
          return const SizedBox.shrink();
        }

        return Text(
          AppCopy.text(
            'text.welcome_value1_3fdf1edb',
            arguments: {'value1': (doctorName).toString()},
          ),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ).padding(bottom: 14);
      },
    );
  }
}
