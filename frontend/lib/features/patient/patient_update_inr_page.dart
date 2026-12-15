import 'dart:typed_data';

import 'package:frontend/core/config/app_properties.dart';
import 'package:flutter/material.dart';
import 'package:frontend/core/widgets/index.dart';
import 'package:frontend/app/routers.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/query/patient_query_keys.dart';
import 'package:frontend/core/widgets/common/file_preview_modal.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:intl/intl.dart';
import 'package:frontend/features/patient/data/patient_repository.dart';
import 'package:frontend/features/patient/utils/file_bytes_reader.dart';
import 'package:file_picker/file_picker.dart';

/// Client-side attachment limit matching the backend 10 MB upload cap.
const int maxInrAttachmentBytes = 10 * 1024 * 1024;

class PatientUpdateINRPage extends StatefulWidget {
  final PatientRepository? repository;
  final bool embedInShell;
  final ValueChanged<int>? onTabChanged;
  final Future<PlatformFile?> Function()? filePicker;

  const PatientUpdateINRPage({
    super.key,
    this.embedInShell = false,
    this.repository,
    this.onTabChanged,
    this.filePicker,
  });

  @override
  State<PatientUpdateINRPage> createState() => _PatientUpdateINRPageState();
}

class _PatientUpdateINRPageState extends State<PatientUpdateINRPage> {
  final int _currentNavIndex = 1;
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _inrValueController = TextEditingController();
  final TextEditingController _testDateController = TextEditingController();

  PlatformFile? _selectedFile;
  Uint8List? _selectedFileBytes;
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _testDateController.text = DateFormat('dd-MM-yyyy').format(_selectedDate);
  }

  @override
  void dispose() {
    _inrValueController.dispose();
    _testDateController.dispose();
    super.dispose();
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
  }

  Future<void> _pickFile() async {
    try {
      PlatformFile? file;
      if (widget.filePicker != null) {
        file = await widget.filePicker!();
      } else {
        final result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
          withData: true,
        );
        file = result?.files.first;
      }

      if (file == null) return;

      Uint8List? bytes = file.bytes;
      if (bytes == null && file.path != null && file.path!.isNotEmpty) {
        bytes = await readFileBytesFromPath(file.path);
      }

      final fileSize = bytes?.length ?? file.size;
      if (fileSize > maxInrAttachmentBytes) {
        _showErrorSnackBar(
          'File is too large. Maximum allowed size is 10 MB.',
        );
        return;
      }

      if (!mounted) return;
      setState(() {
        _selectedFile = file;
        _selectedFileBytes = bytes;
      });
    } catch (e) {
      _showErrorSnackBar('Could not select file: $e');
    }
  }

  Future<void> _submitReport(
    MutationResult<void, Map<String, dynamic>> mutation,
  ) async {
    if (!_formKey.currentState!.validate()) return;

    List<int>? fileBytes;
    String? fileName;

    if (_selectedFile != null) {
      Uint8List? bytes = _selectedFileBytes ?? _selectedFile!.bytes;
      if (bytes == null &&
          _selectedFile!.path != null &&
          _selectedFile!.path!.isNotEmpty) {
        try {
          bytes = await readFileBytesFromPath(_selectedFile!.path);
        } catch (_) {
          bytes = null;
        }
      }

      if (bytes == null || bytes.isEmpty) {
        _showErrorSnackBar(
          'Unable to read the selected file. Please choose another file or remove the attachment.',
        );
        return;
      }
      if (bytes.length > maxInrAttachmentBytes) {
        _showErrorSnackBar(
          'File is too large. Maximum allowed size is 10 MB.',
        );
        return;
      }

      fileBytes = bytes;
      fileName = _selectedFile!.name;
    }

    mutation.mutate({
      'inr_value': _inrValueController.text.trim(),
      'test_date': _testDateController.text,
      'file_bytes': fileBytes,
      'file_name': fileName,
    });
  }

  Future<void> _showDatePicker(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: const Color(0xFF0084FF),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black87,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _testDateController.text = DateFormat('dd-MM-yyyy').format(picked);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return UseMutation<void, Map<String, dynamic>>(
      options: MutationOptions<void, Map<String, dynamic>>(
        mutationFn: (variables) =>
            (widget.repository ?? AppDependencies.patientRepository)
                .submitINRReport(
                  inrValue: variables['inr_value'],
                  testDate: variables['test_date'],
                  fileBytes: variables['file_bytes'],
                  fileName: variables['file_name'],
                ),
        onSuccess: (data, variables) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppCopy.text('text.report_submitted_successfully_d47538ca'),
              ),
              backgroundColor: Colors.green,
            ),
          );
          // Invalidate queries to refetch updated data
          final queryClient = QueryClientProvider.of(context);
          queryClient.invalidateQueries(PatientQueryKeys.homeData());
          queryClient.invalidateQueries(PatientQueryKeys.recordsFull());
          queryClient.invalidateQueries(PatientQueryKeys.profileFull());

          queryClient.invalidateQueries(PatientQueryKeys.inrHistory());
          setState(() {
            _inrValueController.clear();
            _selectedFile = null;
            _selectedFileBytes = null;
            _selectedDate = DateTime.now();
            _testDateController.text = DateFormat(
              'dd-MM-yyyy',
            ).format(_selectedDate);
          });
        },
        onError: (error, variables) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(error.toString()),
              backgroundColor: Colors.red,
            ),
          );
        },
      ),
      builder: (context, mutation) {
        return _buildPageContainer(
          bodyDecoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFC8B5E1), Color(0xFFF8C7D7)],
            ),
          ),
          body: RefreshIndicator(
            onRefresh: () async {
              QueryClientProvider.of(
                context,
              ).invalidateQueries(PatientQueryKeys.inrHistory());
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: PortalLayout.pagePadding(
                embedInShell: widget.embedInShell,
                top: PortalLayout.pageTopComfortable,
                horizontal: PortalLayout.pageGutter + AppSpacing.xs,
              ),
            child: Column(
              children: [
                Form(
                  key: _formKey,
                  child: Container(
                    padding: const EdgeInsets.all(PortalLayout.sectionGap),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(
                        PortalLayout.cardRadius + 4,
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppCopy.text('text.inr_value_597be61f'),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.black87,
                          ),
                        ),
                        PortalLayout.fieldSpacer,
                        TextFormField(
                          controller: _inrValueController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: _inputDecoration('Enter INR value'),
                          validator: validateUpdateInrValue,
                        ),
                        PortalLayout.sectionSpacer,
                        Text(
                          AppCopy.text('text.date_of_test_3748fdec'),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.black87,
                          ),
                        ),
                        PortalLayout.fieldSpacer,
                        TextFormField(
                          controller: _testDateController,
                          readOnly: true,
                          onTap: () => _showDatePicker(context),
                          decoration: _inputDecoration('dd-mm-yyyy').copyWith(
                            suffixIcon: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: PortalLayout.itemGap,
                              ),
                              child: Icon(
                                Icons.calendar_month,
                                color: Colors.black54,
                              ),
                            ),
                          ),
                        ),
                        PortalLayout.sectionSpacer,
                        Text(
                          AppCopy.text('text.upload_document_ed31751d'),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.black87,
                          ),
                        ),
                        PortalLayout.fieldSpacer,
                        Semantics(
                          button: true,
                          label: _selectedFile != null
                              ? 'Selected file ${_selectedFile!.name}. Tap to change.'
                              : AppCopy.text('text.select_a_file_60669be0'),
                          child: Material(
                            color: const Color(
                              0xFFF0E5F5,
                            ).withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(
                              PortalLayout.controlRadius,
                            ),
                            child: InkWell(
                              onTap: _pickFile,
                              borderRadius: BorderRadius.circular(
                                PortalLayout.controlRadius,
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: PortalLayout.cardPadding,
                                  vertical: PortalLayout.itemGap,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                    PortalLayout.controlRadius,
                                  ),
                                  border: Border.all(color: Colors.black12),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.attach_file,
                                      color: Colors.black54,
                                      size: 20,
                                    ),
                                    PortalLayout.columnSpacer,
                                    Expanded(
                                      child: Text(
                                        _selectedFile?.name ??
                                            AppCopy.text(
                                              'text.select_a_file_60669be0',
                                            ),
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: _selectedFile != null
                                              ? Colors.black87
                                              : Colors.black54,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                    if (_selectedFile != null)
                                      IconButton(
                                        key: const ValueKey(
                                          'clear-selected-file',
                                        ),
                                        tooltip: 'Remove file',
                                        icon: const Icon(
                                          Icons.close,
                                          size: 20,
                                          color: Colors.black54,
                                        ),
                                        onPressed: () {
                                          setState(() {
                                            _selectedFile = null;
                                            _selectedFileBytes = null;
                                          });
                                        },
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: ElevatedButton(
                            onPressed: mutation.isLoading
                                ? null
                                : () => _submitReport(mutation),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0084FF),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                            child: mutation.isLoading
                                ? const CircularProgressIndicator(
                                    color: Colors.white,
                                  )
                                : Text(
                                    AppCopy.text(
                                      'text.submit_inr_report_fa005c04',
                                    ),
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                _buildReportsHistory(),
              ],
            ),
          ),
          ),
        );
      },
    );
  }

  Widget _buildPageContainer({
    required Widget body,
    Decoration? bodyDecoration,
  }) {
    if (widget.embedInShell) {
      return body;
    }

    return PatientScaffold(
      pageTitle: AppCopy.text('text.update_inr_6061f393'),
      currentNavIndex: _currentNavIndex,
      onNavChanged: _handleNav,
      bodyDecoration: bodyDecoration,
      body: body,
    );
  }

  void _handleNav(int index) {
    if (index == _currentNavIndex) return;
    if (widget.embedInShell) {
      widget.onTabChanged?.call(index);
      return;
    }
    switch (index) {
      case 0:
        Navigator.of(context).pushReplacementNamed(AppRoutes.patient);
        break;
      case 1:
        break;
      case 2:
        Navigator.of(context).pushReplacementNamed(AppRoutes.patientTakeDosage);
        break;
      case 3:
        Navigator.of(
          context,
        ).pushReplacementNamed(AppRoutes.patientHealthReports);
        break;
      case 4:
        Navigator.of(context).pushReplacementNamed(AppRoutes.patientProfile);
        break;
    }
  }

  Widget _buildReportsHistory() {
    return UseQuery<List<Map<String, dynamic>>>(
      options: QueryOptions(
        queryKey: PatientQueryKeys.inrHistory(),
        refetchOnWindowFocus: false,
        queryFn: () => (widget.repository ?? AppDependencies.patientRepository)
            .getINRHistory(includeUrls: true),
      ),
      builder: (context, query) {
        if (query.isLoading) {
          return Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
            ),
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        if (query.isError) {
          return Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
            ),
            child: ApiErrorState(
              error: query.error,
              onRetry: () => query.refetch(),
              compact: true,
              title: AppCopy.text('text.could_not_load_reports_57d14072'),
            ),
          );
        }

        final reports = query.data ?? [];

        if (reports.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.description_outlined,
                  size: 48,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 16),
                Text(
                  AppCopy.text('text.no_reports_yet_6d674c9b'),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  AppCopy.text(
                    'text.your_submitted_reports_will_appear_here_d91d7b99',
                  ),
                  style: TextStyle(fontSize: 14, color: Colors.black45),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.history, size: 22, color: const Color(0xFF6B7280)),
                  const SizedBox(width: 10),
                  Text(
                    AppCopy.text('text.previous_reports_63f1b9a3'),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1F2937),
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              ...reports.map((report) => _buildReportCard(report)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildReportCard(Map<String, dynamic> report) {
    final inrRaw = report['inr'];
    final inr = (inrRaw is num) ? inrRaw.toDouble() : 0.0;
    final isCritical = report['isCritical'] == true;
    final status = (report['status'] as String?)?.trim() ?? '';
    final notes = (report['notes'] as String?) ?? '';
    final hasNotes = notes.isNotEmpty;
    final fileUrl = (report['fileUrl'] as String?) ?? '';
    final hasFile = fileUrl.isNotEmpty;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    AppCopy.text(
                      'text.inr_value1_83b20cf6',
                      arguments: {
                        'value1': (inr.toStringAsFixed(1)).toString(),
                      },
                    ),
                    style: const TextStyle(
                      color: Color(0xFF1F2937),
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                if (status.isNotEmpty && !isCritical) ...[
                  const SizedBox(width: 8),
                  _buildStatusChip(status),
                ],
                if (isCritical) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.priority_high,
                          color: Color(0xFFB91C1C),
                          size: 15,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          AppCopy.text('text.needs_attention_65496a3c'),
                          style: const TextStyle(
                            color: Color(0xFFB91C1C),
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            (report['date'] as String?) ?? '',
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF6B7280),
              fontWeight: FontWeight.w500,
            ),
          ),
          if (hasNotes) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.medical_services_outlined,
                        size: 16,
                        color: const Color(0xFF6B7280),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        AppCopy.text('text.doctor_s_feedback_6809e6f3'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF374151),
                          letterSpacing: -0.2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    notes,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF6B7280),
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (hasFile) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  final dateLabel = (report['date'] as String?) ?? 'report';
                  final uriPath = Uri.tryParse(fileUrl)?.path ?? fileUrl;
                  final ext = uriPath.contains('.')
                      ? uriPath.split('.').last.toLowerCase()
                      : 'pdf';
                  final safeExt = ['pdf', 'jpg', 'jpeg', 'png'].contains(ext)
                      ? ext
                      : 'pdf';
                  FilePreviewModal.show(
                    context,
                    fileUrl: fileUrl,
                    fileName: 'INR_Report_$dateLabel.$safeExt',
                  );
                },
                icon: const Icon(Icons.description_outlined, size: 18),
                label: Text(
                  AppCopy.text('text.view_report_81b331b2'),
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF374151),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    final normalized = status.toLowerCase();
    final Color bgColor;
    final Color fgColor;
    if (normalized == 'normal') {
      bgColor = const Color(0xFFDCFCE7);
      fgColor = const Color(0xFF166534);
    } else if (normalized == 'low' || normalized == 'high') {
      bgColor = const Color(0xFFFEF3C7);
      fgColor = const Color(0xFF92400E);
    } else {
      bgColor = const Color(0xFFF3F4F6);
      fgColor = const Color(0xFF374151);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: fgColor,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.black45, fontSize: 14),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF0084FF), width: 1.5),
      ),
    );
  }
}

/// Client check matching [reportSchema]: a positive decimal INR in (0, 20].
String? validateUpdateInrValue(String? value) {
  if (value == null || value.trim().isEmpty) {
    return AppCopy.text('text.please_enter_inr_value_c98e7dd3');
  }
  final trimmed = value.trim();
  if (!RegExp(r'^\d+(?:\.\d+)?$').hasMatch(trimmed)) {
    return AppCopy.text('text.please_enter_a_valid_number_a25ec665');
  }
  final parsed = double.parse(trimmed);
  if (!parsed.isFinite || parsed <= 0 || parsed > 20) {
    return AppCopy.text('text.inr_value_must_be_between_0_and_20_d3b161d0');
  }
  return null;
}
