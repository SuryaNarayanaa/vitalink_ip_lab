import 'package:flutter/services.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:frontend/core/network/api_client.dart';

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
  final String? highlightReportId;
  final int focusNonce;
  final bool autofocusInr;

  const PatientUpdateINRPage({
    super.key,
    this.embedInShell = false,
    this.repository,
    this.onTabChanged,
    this.filePicker,
    this.highlightReportId,
    this.focusNonce = 0,
    this.autofocusInr = true,
  });

  @override
  State<PatientUpdateINRPage> createState() => _PatientUpdateINRPageState();
}

class _PatientUpdateINRPageState extends State<PatientUpdateINRPage> {
  final int _currentNavIndex = 1;
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _inrValueController = TextEditingController();
  final TextEditingController _testDateController = TextEditingController();
  final FocusNode _inrFocusNode = FocusNode();
  final Map<String, GlobalKey> _reportKeys = <String, GlobalKey>{};

  final _expanded = <String>{};
  bool _submitting = false;
  double? _progress;
  String? _failure;
  ({String inrValue, String testDate})? _lastSubmitted;
  String? _pendingHighlightReportId;

  void _onProgress(int sent, int total) {
    if (!mounted || total <= 0) return;
    final fraction = (sent / total).clamp(0.0, 1.0);
    if (_progress == null ||
        (fraction * 100).floor() != (_progress! * 100).floor()) {
      setState(() => _progress = fraction);
    }
  }

  void _preview(PlatformFile file, Uint8List bytes) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (context) => Scaffold(
          appBar: AppBar(title: Text(file.name)),
          body: file.extension?.toLowerCase() == 'pdf'
              ? PdfViewer.data(
                  bytes,
                  sourceName: 'draft-${identityHashCode(bytes)}',
                )
              : Center(
                  child: InteractiveViewer(
                    child: Image.memory(
                      bytes,
                      errorBuilder: (_, _, _) =>
                          Text(AppCopy.label('Image preview unavailable')),
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  PlatformFile? _selectedFile;
  Uint8List? _selectedFileBytes;
  DateTime _selectedDate = DateTime.now();

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  void initState() {
    super.initState();
    _testDateController.text = DateFormat(
      'dd-MM-yyyy',
      'en_US',
    ).format(_selectedDate);
    _pendingHighlightReportId = widget.highlightReportId?.trim();
    if (_pendingHighlightReportId != null &&
        _pendingHighlightReportId!.isNotEmpty) {
      _expanded.add(_pendingHighlightReportId!);
    } else if (widget.autofocusInr) {
      _requestInrFocus();
    }
  }

  @override
  void didUpdateWidget(covariant PatientUpdateINRPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextHighlight = widget.highlightReportId?.trim();
    if (nextHighlight != null &&
        nextHighlight.isNotEmpty &&
        (nextHighlight != oldWidget.highlightReportId?.trim() ||
            widget.focusNonce != oldWidget.focusNonce)) {
      _pendingHighlightReportId = nextHighlight;
      _expanded.add(nextHighlight);
      _scrollToHighlightedReport();
    } else if (widget.focusNonce != oldWidget.focusNonce &&
        widget.autofocusInr &&
        (nextHighlight == null || nextHighlight.isEmpty)) {
      _requestInrFocus();
    }
  }

  void _requestInrFocus() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _inrFocusNode.requestFocus();
    });
  }

  void _scrollToHighlightedReport() {
    final targetId = _pendingHighlightReportId;
    if (targetId == null || targetId.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _pendingHighlightReportId != targetId) return;
      final ctx = _reportKeys[targetId]?.currentContext;
      if (ctx == null) return;
      _pendingHighlightReportId = null;
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.12,
        duration: AppMotion.duration(context, AppMotion.layout),
        curve: AppMotion.easeOutQuart,
      );
    });
  }

  @override
  void dispose() {
    _inrFocusNode.dispose();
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
        _showErrorSnackBar(AppCopy.label('File is too large. Maximum allowed size is 10 MB.'));
        return;
      }

      if (!mounted) return;
      setState(() {
        _failure = null;
        _selectedFile = file;
        _selectedFileBytes = bytes;
      });
    } catch (e) {
      _showErrorSnackBar(AppCopy.label('Could not select file: {value1}', {'value1': (e).toString()}));
    }
  }

  Future<void> _submitReport(
    MutationResult<void, Map<String, dynamic>> mutation,
  ) async {
    if (_submitting ||
        mutation.isLoading ||
        !_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _submitting = true);
    try {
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
            AppCopy.label('Unable to read the selected file. Please choose another file or remove the attachment.'),
          );
          return;
        }
        if (bytes.length > maxInrAttachmentBytes) {
          _showErrorSnackBar(
            AppCopy.label('File is too large. Maximum allowed size is 10 MB.'),
          );
          return;
        }

        fileBytes = bytes;
        fileName = _selectedFile!.name;
      }

      if (!mounted || mutation.isLoading) return;
      FocusScope.of(context).unfocus();
      setState(() {
        _progress = null;
        _failure = null;
      });
      try {
        await mutation.mutate({
          'inr_value': _inrValueController.text.trim(),
          'test_date': _testDateController.text,
          'file_bytes': fileBytes,
          'file_name': fileName,
        });
      } on Exception {
        // UseMutation delivers the failure to onError before rethrowing.
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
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
        _testDateController.text = DateFormat('dd-MM-yyyy', 'en_US').format(picked);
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
                  onSendProgress: _onProgress,
                ),
        onSuccess: (data, variables) {
          if (!mounted) return;
          final submittedInr = variables['inr_value']?.toString().trim() ?? '';
          final submittedDate = variables['test_date']?.toString().trim() ?? '';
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
            _progress = null;
            _failure = null;
            _lastSubmitted = (
              inrValue: submittedInr,
              testDate: submittedDate,
            );
            _inrValueController.clear();
            _selectedFile = null;
            _selectedFileBytes = null;
            _selectedDate = DateTime.now();
            _testDateController.text = DateFormat(
              'dd-MM-yyyy',
              'en_US',
            ).format(_selectedDate);
          });
        },
        onError: (error, variables) {
          if (!mounted) return;
          setState(() {
            _progress = null;
            _failure = error is ApiException
                ? error.message
                : AppCopy.label('Could not confirm submission. Check previous reports before retrying.');
          });
        },
      ),
      builder: (context, mutation) {
        final reduce = AppMotion.reduce(context);
        final busy = _submitting || mutation.isLoading;
        final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
        final bytes = _selectedFileBytes;
        final isPdf =
            _selectedFile?.extension?.toLowerCase() == 'pdf' ||
            (_selectedFile?.name.toLowerCase().endsWith('.pdf') ?? false);
        final progressValue = (_progress ?? 0.0).clamp(0.0, 1.0);
        final progressPct = (progressValue * 100).floor();
        final busyLabel = _selectedFile == null
            ? AppCopy.label('Submitting report…')
            : _progress == null
            ? AppCopy.label('Preparing upload…')
            : _progress == 1
            ? AppCopy.label('Saving report…')
            : AppCopy.label('Uploading {value1}%…', {'value1': (progressPct).toString()});

        final submit = SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: busy ? null : () => _submitReport(mutation),
            style: ElevatedButton.styleFrom(
              backgroundColor: _failure != null
                  ? const Color(0xFFDC2626)
                  : const Color(0xFF0084FF),
              disabledBackgroundColor: const Color(
                0xFF0084FF,
              ).withValues(alpha: 0.72),
              foregroundColor: Colors.white,
              disabledForegroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
            child: busy
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          busyLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_failure != null) ...[
                        const Icon(Icons.refresh_rounded, size: 18),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: Text(
                          _failure != null
                              ? AppCopy.label('Retry submission')
                              : AppCopy.text('text.submit_inr_report_fa005c04'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        );
        return _buildPageContainer(
          bodyDecoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFC8B5E1), Color(0xFFF8C7D7)],
            ),
          ),
          body: Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    QueryClientProvider.of(
                      context,
                    ).invalidateQueries(PatientQueryKeys.inrHistory());
                  },
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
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
                            padding: const EdgeInsets.all(
                              PortalLayout.sectionGap,
                            ),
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
                                  focusNode: _inrFocusNode,
                                  enabled: !busy,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) =>
                                      _submitReport(mutation),
                                  onChanged: (_) {
                                    if (_lastSubmitted != null ||
                                        _failure != null) {
                                      setState(() {
                                        _lastSubmitted = null;
                                        _failure = null;
                                      });
                                    }
                                  },
                                  scrollPadding: const EdgeInsets.only(
                                    bottom: 88,
                                  ),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: _inputDecoration(
                                    AppCopy.label('Enter INR value'),
                                  ),
                                  validator: validateUpdateInrValue,
                                ),
                                PortalLayout.sectionSpacer,
                                Row(
                                  children: [
                                    Text(
                                      AppCopy.text('text.date_of_test_3748fdec'),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    if (_isSameDay(
                                      _selectedDate,
                                      DateTime.now(),
                                    )) ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEEF2FF),
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFFC7D2FE),
                                          ),
                                        ),
                                        child: Text(
                                          AppCopy.label('Today'),
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF4338CA),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                PortalLayout.fieldSpacer,
                                TextFormField(
                                  controller: _testDateController,
                                  enabled: !busy,
                                  readOnly: true,
                                  onTap: () => _showDatePicker(context),
                                  decoration: _inputDecoration('dd-mm-yyyy')
                                      .copyWith(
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
                                  AppCopy.label('Attach report (optional)'),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black87,
                                  ),
                                ),
                                PortalLayout.fieldSpacer,
                                Semantics(
                                  button: true,
                                  label: _selectedFile != null
                                      ? AppCopy.label('Selected file {value1}. Tap to change.', {'value1': (_selectedFile!.name).toString()})
                                      : AppCopy.text(
                                          'text.select_a_file_60669be0',
                                        ),
                                  child: Material(
                                    color: _selectedFile != null
                                        ? Colors.white
                                        : const Color(
                                            0xFFF0E5F5,
                                          ).withValues(alpha: 0.55),
                                    borderRadius: BorderRadius.circular(14),
                                    clipBehavior: Clip.antiAlias,
                                    child: InkWell(
                                      onTap: busy ? null : _pickFile,
                                      borderRadius: BorderRadius.circular(14),
                                      child: AnimatedContainer(
                                        duration: reduce
                                            ? Duration.zero
                                            : AppMotion.state,
                                        curve: AppMotion.easeOutExpo,
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          border: Border.all(
                                            color: _failure != null
                                                ? const Color(0xFFFCA5A5)
                                                : _selectedFile != null
                                                ? const Color(
                                                    0xFF6366F1,
                                                  ).withValues(alpha: 0.3)
                                                : Colors.black12,
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            Row(
                                              children: [
                                                if (_selectedFile != null)
                                                  Container(
                                                    width: 42,
                                                    height: 42,
                                                    decoration: BoxDecoration(
                                                      color: isPdf
                                                          ? const Color(
                                                              0xFFFEF2F2,
                                                            )
                                                          : const Color(
                                                              0xFFEEF2FF,
                                                            ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            10,
                                                          ),
                                                      border: Border.all(
                                                        color: isPdf
                                                            ? const Color(
                                                                0xFFFECACA,
                                                              )
                                                            : const Color(
                                                                0xFFC7D2FE,
                                                              ),
                                                      ),
                                                    ),
                                                    clipBehavior:
                                                        Clip.antiAlias,
                                                    child:
                                                        !isPdf &&
                                                            bytes != null &&
                                                            bytes.isNotEmpty
                                                        ? Image.memory(
                                                            bytes,
                                                            fit: BoxFit.cover,
                                                            errorBuilder:
                                                                (
                                                                  _,
                                                                  _,
                                                                  _,
                                                                ) => const Icon(
                                                                  Icons
                                                                      .image_outlined,
                                                                  size: 20,
                                                                  color: Color(
                                                                    0xFF4F46E5,
                                                                  ),
                                                                ),
                                                          )
                                                        : Icon(
                                                            isPdf
                                                                ? Icons
                                                                      .picture_as_pdf_rounded
                                                                : Icons
                                                                      .image_outlined,
                                                            size: 20,
                                                            color: isPdf
                                                                ? const Color(
                                                                    0xFFDC2626,
                                                                  )
                                                                : const Color(
                                                                    0xFF4F46E5,
                                                                  ),
                                                          ),
                                                  )
                                                else
                                                  const Padding(
                                                    padding:
                                                        EdgeInsets.symmetric(
                                                          horizontal: 4,
                                                        ),
                                                    child: Icon(
                                                      Icons.attach_file,
                                                      color: Colors.black54,
                                                      size: 20,
                                                    ),
                                                  ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        _selectedFile?.name ??
                                                            AppCopy.text(
                                                              'text.select_a_file_60669be0',
                                                            ),
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          color:
                                                              _selectedFile !=
                                                                  null
                                                              ? const Color(
                                                                  0xFF111827,
                                                                )
                                                              : Colors.black54,
                                                          fontSize: 14.5,
                                                          fontWeight:
                                                              _selectedFile !=
                                                                  null
                                                              ? FontWeight.w600
                                                              : FontWeight.w500,
                                                        ),
                                                      ),
                                                      if (_selectedFile !=
                                                              null &&
                                                          bytes != null &&
                                                          bytes.isNotEmpty) ...[
                                                        const SizedBox(
                                                          height: 4,
                                                        ),
                                                        InkWell(
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                999,
                                                              ),
                                                          onTap: busy
                                                              ? null
                                                              : () => _preview(
                                                                  _selectedFile!,
                                                                  bytes,
                                                                ),
                                                          child: Container(
                                                            padding:
                                                                const EdgeInsets.symmetric(
                                                                  horizontal: 8,
                                                                  vertical: 3,
                                                                ),
                                                            decoration: BoxDecoration(
                                                              color:
                                                                  const Color(
                                                                    0xFFEEF2FF,
                                                                  ),
                                                              borderRadius:
                                                                  BorderRadius.circular(
                                                                    999,
                                                                  ),
                                                            ),
                                                            child: Row(
                                                              mainAxisSize:
                                                                  MainAxisSize
                                                                      .min,
                                                              children: [
                                                                const Icon(
                                                                  Icons
                                                                      .visibility_outlined,
                                                                  size: 13,
                                                                  color: Color(
                                                                    0xFF4F46E5,
                                                                  ),
                                                                ),
                                                                const SizedBox(
                                                                  width: 4,
                                                                ),
                                                                Text(
                                                                  AppCopy.label('Preview · {value1} KB', {'value1': ((bytes.length / 1024).ceil()).toString()}),
                                                                  style: const TextStyle(
                                                                    fontSize:
                                                                        11.5,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w700,
                                                                    color: Color(
                                                                      0xFF4F46E5,
                                                                    ),
                                                                    fontFeatures: [
                                                                      FontFeature.tabularFigures(),
                                                                    ],
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ],
                                                  ),
                                                ),
                                                if (_selectedFile != null)
                                                  IconButton(
                                                    key: const ValueKey(
                                                      'clear-selected-file',
                                                    ),
                                                    tooltip: AppCopy.label('Remove file'),
                                                    visualDensity:
                                                        VisualDensity.compact,
                                                    icon: const Icon(
                                                      Icons.close_rounded,
                                                      size: 20,
                                                      color: Color(0xFF6B7280),
                                                    ),
                                                    onPressed: busy
                                                        ? null
                                                        : () {
                                                            setState(() {
                                                              _failure = null;
                                                              _selectedFile =
                                                                  null;
                                                              _selectedFileBytes =
                                                                  null;
                                                            });
                                                          },
                                                  ),
                                              ],
                                            ),
                                            AnimatedSize(
                                              duration: reduce
                                                  ? Duration.zero
                                                  : AppMotion.state,
                                              curve: AppMotion.easeOutQuart,
                                              alignment: Alignment.topCenter,
                                              child:
                                                  (busy &&
                                                      _selectedFile != null)
                                                  ? Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                            top: 12,
                                                          ),
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .stretch,
                                                        children: [
                                                          Row(
                                                            children: [
                                                              Expanded(
                                                                child: Text(
                                                                  _progress == 1
                                                                      ? AppCopy.label('Upload sent · Saving report…')
                                                                      : _progress ==
                                                                            null
                                                                      ? AppCopy.label('Preparing upload…')
                                                                      : AppCopy.label('Uploading attachment…'),
                                                                  style: const TextStyle(
                                                                    fontSize:
                                                                        12,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w600,
                                                                    color: Color(
                                                                      0xFF374151,
                                                                    ),
                                                                  ),
                                                                ),
                                                              ),
                                                              if (_progress !=
                                                                  null)
                                                                Text(
                                                                  '$progressPct%',
                                                                  style: const TextStyle(
                                                                    fontSize:
                                                                        12,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w800,
                                                                    color: Color(
                                                                      0xFF4F46E5,
                                                                    ),
                                                                    fontFeatures: [
                                                                      FontFeature.tabularFigures(),
                                                                    ],
                                                                  ),
                                                                ),
                                                            ],
                                                          ),
                                                          const SizedBox(
                                                            height: 6,
                                                          ),
                                                          ClipRRect(
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  999,
                                                                ),
                                                            child:
                                                                _progress ==
                                                                    null
                                                                ? const LinearProgressIndicator(
                                                                    minHeight:
                                                                        7,
                                                                  )
                                                                : TweenAnimationBuilder<
                                                                    double
                                                                  >(
                                                                    tween:
                                                                        Tween<
                                                                          double
                                                                        >(
                                                                          end:
                                                                              progressValue,
                                                                        ),
                                                                    duration:
                                                                        reduce
                                                                        ? Duration
                                                                              .zero
                                                                        : AppMotion
                                                                              .instant,
                                                                    curve: AppMotion
                                                                        .easeOutQuart,
                                                                    builder: (_, v, _) => LayoutBuilder(
                                                                      builder: (_, c) => Container(
                                                                        height:
                                                                            7,
                                                                        color: const Color(
                                                                          0xFFE5E7EB,
                                                                        ),
                                                                        alignment:
                                                                            Alignment.centerLeft,
                                                                        child: Container(
                                                                          width:
                                                                              c.maxWidth *
                                                                              v,
                                                                          height:
                                                                              7,
                                                                          decoration: const BoxDecoration(
                                                                            gradient: LinearGradient(
                                                                              colors: [
                                                                                Color(
                                                                                  0xFF0084FF,
                                                                                ),
                                                                                Color(
                                                                                  0xFF6366F1,
                                                                                ),
                                                                              ],
                                                                            ),
                                                                          ),
                                                                        ),
                                                                      ),
                                                                    ),
                                                                  ),
                                                          ),
                                                        ],
                                                      ),
                                                    )
                                                  : const SizedBox(
                                                      width: double.infinity,
                                                    ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                AnimatedSize(
                                  duration: reduce
                                      ? Duration.zero
                                      : AppMotion.state,
                                  curve: AppMotion.easeOutQuart,
                                  alignment: Alignment.topCenter,
                                  child: _failure != null
                                      ? Semantics(
                                          liveRegion: true,
                                          child: Container(
                                            margin: const EdgeInsets.only(
                                              top: 12,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 10,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFFEF2F2),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                color: const Color(0xFFFECACA),
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  Icons.error_outline_rounded,
                                                  size: 18,
                                                  color: Theme.of(
                                                    context,
                                                  ).colorScheme.error,
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    _failure!,
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: Theme.of(
                                                        context,
                                                      ).colorScheme.error,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        )
                                      : const SizedBox(width: double.infinity),
                                ),
                                AnimatedSize(
                                  duration: reduce
                                      ? Duration.zero
                                      : AppMotion.state,
                                  curve: AppMotion.easeOutQuart,
                                  alignment: Alignment.topCenter,
                                  child: _lastSubmitted != null
                                      ? Semantics(
                                          liveRegion: true,
                                          child: Container(
                                            key: const ValueKey(
                                              'inr-submitted-confirmation',
                                            ),
                                            margin: const EdgeInsets.only(
                                              top: 14,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 12,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFECFDF5),
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              border: Border.all(
                                                color: const Color(0xFF6EE7B7),
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                const Icon(
                                                  Icons.check_circle_rounded,
                                                  size: 20,
                                                  color: Color(0xFF059669),
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        'INR ${_lastSubmitted!.inrValue} · ${_lastSubmitted!.testDate}',
                                                        style: const TextStyle(
                                                          fontSize: 14,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          color: Color(
                                                            0xFF065F46,
                                                          ),
                                                          fontFeatures: [
                                                            FontFeature.tabularFigures(),
                                                          ],
                                                        ),
                                                      ),
                                                      const SizedBox(height: 2),
                                                      Text(
                                                        AppCopy.label(
                                                          'Awaiting doctor review',
                                                        ),
                                                        style: const TextStyle(
                                                          fontSize: 12.5,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: Color(
                                                            0xFF047857,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                IconButton(
                                                  tooltip: AppCopy.label(
                                                    'Dismiss',
                                                  ),
                                                  visualDensity:
                                                      VisualDensity.compact,
                                                  onPressed: () => setState(
                                                    () => _lastSubmitted = null,
                                                  ),
                                                  icon: const Icon(
                                                    Icons.close_rounded,
                                                    size: 18,
                                                    color: Color(0xFF065F46),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        )
                                      : const SizedBox(width: double.infinity),
                                ),
                                const SizedBox(height: AppSpacing.xl),
                                if (!keyboard) submit,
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
              ),
              if (keyboard)
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.96),
                    border: const Border(
                      top: BorderSide(color: Color(0xFFE5E7EB)),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 10,
                        offset: const Offset(0, -3),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      OutlinedButton(
                        onPressed: busy
                            ? null
                            : () => FocusScope.of(context).unfocus(),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Icon(
                          Icons.keyboard_hide_rounded,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: submit),
                    ],
                  ),
                ),
            ],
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
        if (_pendingHighlightReportId != null && reports.isNotEmpty) {
          _scrollToHighlightedReport();
        }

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
    final reviewStatus =
        (report['reviewStatus'] ?? report['review_status'])?.toString().trim() ??
        '';
    final notes = (report['notes'] as String?) ?? '';
    final hasNotes = notes.isNotEmpty;
    final fileUrl = (report['fileUrl'] as String?) ?? '';
    final hasFile = fileUrl.isNotEmpty;
    final id = report['id']?.toString() ?? '${report['date']}/$inr';
    final expanded = _expanded.contains(id);
    final isHighlighted =
        widget.highlightReportId != null && widget.highlightReportId == id;
    final cardKey = _reportKeys.putIfAbsent(id, () => GlobalKey());
    final reduce = AppMotion.reduce(context);
    void toggle() {
      if (!reduce) HapticFeedback.selectionClick();
      setState(() {
        if (!_expanded.remove(id)) _expanded.add(id);
      });
    }

    return KeyedSubtree(
      key: cardKey,
      child: Semantics(
      expanded: hasFile || hasNotes ? expanded : null,
      child: AnimatedContainer(
        key: ValueKey(id),
        duration: reduce ? Duration.zero : AppMotion.state,
        curve: AppMotion.easeOutExpo,
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: (expanded || isHighlighted)
                ? const Color(0xFF6366F1).withValues(alpha: 0.45)
                : Colors.black.withValues(alpha: 0.08),
            width: (expanded || isHighlighted) ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: expanded
                  ? const Color(0xFF6366F1).withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.04),
              blurRadius: expanded ? 16 : 10,
              offset: Offset(0, expanded ? 6 : 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: hasFile || hasNotes ? toggle : null,
            child: Padding(
              padding: const EdgeInsets.all(18),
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
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        if (status.isNotEmpty && !isCritical) ...[
                          const SizedBox(width: 8),
                          _buildStatusChip(status),
                        ],
                        if (reviewStatus == 'pending') ...[
                          const SizedBox(width: 8),
                          _buildReviewStatusChip(reviewed: false),
                        ] else if (reviewStatus == 'reviewed' &&
                            status.toLowerCase() != 'reviewed') ...[
                          const SizedBox(width: 8),
                          _buildReviewStatusChip(reviewed: true),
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
                              border: Border.all(
                                color: const Color(0xFFFECACA),
                              ),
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
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          (report['date'] as String?) ?? '',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF6B7280),
                            fontWeight: FontWeight.w600,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      if (hasNotes || hasFile)
                        AnimatedContainer(
                          duration: reduce ? Duration.zero : AppMotion.state,
                          curve: AppMotion.easeOutExpo,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: expanded
                                ? const Color(0xFFEEF2FF)
                                : const Color(0xFFF9FAFB),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: expanded
                                  ? const Color(0xFFC7D2FE)
                                  : const Color(0xFFE5E7EB),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                expanded
                                    ? AppCopy.label('Hide details')
                                    : hasNotes && hasFile
                                    ? AppCopy.label('Notes and attachment')
                                    : hasNotes
                                    ? AppCopy.label('Doctor notes')
                                    : AppCopy.label('Attachment'),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: expanded
                                      ? const Color(0xFF4F46E5)
                                      : const Color(0xFF4B5563),
                                ),
                              ),
                              const SizedBox(width: 4),
                              AnimatedRotation(
                                turns: expanded ? 0.5 : 0,
                                duration: AppMotion.duration(
                                  context,
                                  AppMotion.state,
                                ),
                                curve: AppMotion.easeOutExpo,
                                child: Icon(
                                  Icons.expand_more_rounded,
                                  size: 16,
                                  color: expanded
                                      ? const Color(0xFF4F46E5)
                                      : const Color(0xFF6B7280),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  if (hasNotes || hasFile)
                    AnimatedSize(
                      alignment: Alignment.topCenter,
                      curve: AppMotion.easeOutQuart,
                      duration: AppMotion.duration(context, AppMotion.state),
                      child: AnimatedOpacity(
                        opacity: expanded ? 1.0 : 0.0,
                        duration: AppMotion.duration(
                          context,
                          AppMotion.instant,
                        ),
                        child: expanded
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (hasNotes) ...[
                                    const SizedBox(height: 14),
                                    Container(
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF9FAFB),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: Colors.black.withValues(
                                            alpha: 0.08,
                                          ),
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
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
                                                AppCopy.text(
                                                  'text.doctor_s_feedback_6809e6f3',
                                                ),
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
                                          final dateLabel =
                                              (report['date'] as String?) ??
                                              'report';
                                          final uriPath =
                                              Uri.tryParse(fileUrl)?.path ??
                                              fileUrl;
                                          final ext = uriPath.contains('.')
                                              ? uriPath
                                                    .split('.')
                                                    .last
                                                    .toLowerCase()
                                              : 'pdf';
                                          final safeExt =
                                              [
                                                'pdf',
                                                'jpg',
                                                'jpeg',
                                                'png',
                                              ].contains(ext)
                                              ? ext
                                              : 'pdf';
                                          FilePreviewModal.show(
                                            context,
                                            fileUrl: fileUrl,
                                            fileName:
                                                'INR_Report_$dateLabel.$safeExt',
                                          );
                                        },
                                        icon: const Icon(
                                          Icons.description_outlined,
                                          size: 18,
                                        ),
                                        label: Text(
                                          AppCopy.text(
                                            'text.view_report_81b331b2',
                                          ),
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14,
                                          ),
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(
                                            0xFF374151,
                                          ),
                                          foregroundColor: Colors.white,
                                          elevation: 0,
                                          shadowColor: Colors.transparent,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 14,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              )
                            : const SizedBox(width: double.infinity),
                      ),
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

  Widget _buildReviewStatusChip({required bool reviewed}) {
    final bgColor = reviewed
        ? const Color(0xFFECFDF5)
        : const Color(0xFFEEF2FF);
    final fgColor = reviewed
        ? const Color(0xFF065F46)
        : const Color(0xFF4338CA);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            reviewed ? Icons.verified_rounded : Icons.schedule_rounded,
            size: 13.5,
            color: fgColor,
          ),
          const SizedBox(width: 4),
          Text(
            reviewed
                ? AppCopy.label('Reviewed')
                : AppCopy.label('Awaiting doctor review'),
            style: TextStyle(
              color: fgColor,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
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
