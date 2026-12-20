import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:frontend/core/config/app_properties.dart';
import 'package:frontend/core/motion/app_motion.dart';
import 'package:frontend/core/widgets/common/api_error_state.dart';
import 'package:frontend/core/widgets/common/file_preview_modal.dart';

/// Owns its controller until the route has actually unmounted, including exit animation.
/// Compact header, animated clinical sign-off card, auto-scroll on focus, and a
/// shadowed sticky footer keep Save review clear of the soft keyboard.
class ReportReviewSheet extends StatefulWidget {
  final String initialNotes;
  final String? summary;
  final String? queueLabel;
  final String? fileUrl;
  final bool isAlreadyReviewed;
  final Future<void> Function(String notes, bool markReviewed) onSave;

  const ReportReviewSheet({
    super.key,
    required this.initialNotes,
    required this.onSave,
    this.summary,
    this.queueLabel,
    this.fileUrl,
    this.isAlreadyReviewed = false,
  });

  @override
  State<ReportReviewSheet> createState() => _ReportReviewSheetState();
}

class _ReportReviewSheetState extends State<ReportReviewSheet> {
  late final TextEditingController _notes = TextEditingController(
    text: widget.initialNotes,
  );
  final FocusNode _notesFocus = FocusNode();
  final GlobalKey _notesFieldKey = GlobalKey();
  late bool _markReviewed = widget.isAlreadyReviewed;
  bool _saving = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _notesFocus.addListener(_onNotesFocusChange);
  }

  void _onNotesFocusChange() {
    if (!_notesFocus.hasFocus || !mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _notesFieldKey.currentContext;
      if (!mounted || ctx == null) return;
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.25,
        duration: AppMotion.duration(context, AppMotion.state),
        curve: AppMotion.easeOutQuart,
      );
    });
  }

  @override
  void dispose() {
    _notesFocus
      ..removeListener(_onNotesFocusChange)
      ..dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(_notes.text.trim(), _markReviewed);
      if (mounted) {
        if (!AppMotion.reduce(context)) HapticFeedback.mediumImpact();
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduce(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final keyboardOpen = bottomInset > 0;
    final summaryLines = (widget.summary ?? '')
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final isConfirming = _markReviewed && !widget.isAlreadyReviewed;

    return PopScope(
      canPop: !_saving,
      child: Material(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(bottom: bottomInset),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1D5DB),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(
                      20,
                      keyboardOpen ? 10 : 14,
                      20,
                      12,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                AppCopy.text('text.review_report_9ab46d2d'),
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF1E1E5E),
                                      fontSize: keyboardOpen ? 18 : 21,
                                    ),
                              ),
                            ),
                            if (widget.queueLabel != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEEF2FF),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  widget.queueLabel!,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF4F46E5),
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (summaryLines.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8F7FC),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFEAE7F5),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        summaryLines.first,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF1F2937),
                                        ),
                                      ),
                                      if (summaryLines.length > 1)
                                        Text(
                                          summaryLines.skip(1).join(' · '),
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF4F46E5),
                                            fontFeatures: [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                if (widget.fileUrl?.trim().isNotEmpty == true)
                                  TextButton.icon(
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.description_outlined,
                                      size: 16,
                                    ),
                                    label: Text(AppCopy.label('View attachment')),
                                    onPressed: _saving
                                        ? null
                                        : () => FilePreviewModal.show(
                                            context,
                                            fileUrl: widget.fileUrl!,
                                          ),
                                  ),
                              ],
                            ),
                          ),
                        ] else if (!keyboardOpen) ...[
                          const SizedBox(height: 6),
                          Text(
                            AppCopy.text(
                              'text.read_the_report_add_notes_and_explicitly_record__9f27f050',
                            ),
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ],
                        SizedBox(height: keyboardOpen ? 10 : 14),
                        KeyedSubtree(
                          key: _notesFieldKey,
                          child: TextField(
                            controller: _notes,
                            focusNode: _notesFocus,
                            enabled: !_saving,
                            maxLines: keyboardOpen ? 3 : 4,
                            maxLength: 4000,
                            scrollPadding: const EdgeInsets.only(bottom: 72),
                            decoration: InputDecoration(
                              isDense: keyboardOpen,
                              labelText: AppCopy.text(
                                'text.review_notes_78a36080',
                              ),
                              hintText: AppCopy.text(
                                'text.clinical_observations_and_instructions_d07af773',
                              ),
                              filled: true,
                              fillColor: const Color(0xFFF9FAFB),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: keyboardOpen ? 8 : 12),
                        AnimatedContainer(
                          duration: reduce ? Duration.zero : AppMotion.state,
                          curve: AppMotion.easeOutExpo,
                          decoration: BoxDecoration(
                            color: isConfirming
                                ? const Color(0xFFECFDF5)
                                : const Color(0xFFF9FAFB),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isConfirming
                                  ? const Color(0xFF10B981)
                                  : const Color(0xFFE5E7EB),
                              width: isConfirming ? 1.5 : 1,
                            ),
                          ),
                          child: Material(
                            type: MaterialType.transparency,
                            borderRadius: BorderRadius.circular(14),
                            clipBehavior: Clip.antiAlias,
                            child: SwitchListTile(
                              dense: keyboardOpen,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 2,
                              ),
                              secondary: Icon(
                                _markReviewed
                                    ? Icons.verified_rounded
                                    : Icons.assignment_turned_in_outlined,
                                color: _markReviewed
                                    ? const Color(0xFF059669)
                                    : const Color(0xFF6B7280),
                              ),
                              title: Text(
                                widget.isAlreadyReviewed
                                    ? AppCopy.label('Report already reviewed')
                                    : AppCopy.text(
                                        'text.record_report_review_d6af738a',
                                      ),
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: isConfirming
                                      ? const Color(0xFF065F46)
                                      : const Color(0xFF1F2937),
                                ),
                              ),
                              subtitle: keyboardOpen
                                  ? null
                                  : Text(
                                      widget.isAlreadyReviewed
                                          ? AppCopy.label('This report has already been recorded as reviewed.')
                                          : AppCopy.text(
                                              'text.confirms_you_have_reviewed_this_report_6e215a6a',
                                            ),
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                              value: _markReviewed,
                              activeThumbColor: const Color(0xFF059669),
                              onChanged: (_saving || widget.isAlreadyReviewed)
                                  ? null
                                  : (value) {
                                      if (!reduce) {
                                        HapticFeedback.selectionClick();
                                      }
                                      setState(() => _markReviewed = value);
                                    },
                            ),
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 8),
                          ApiErrorState(
                            error: _error,
                            onRetry: _save,
                            compact: true,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: const Border(
                      top: BorderSide(color: Color(0xFFE5E7EB)),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, -3),
                      ),
                    ],
                  ),
                  padding: EdgeInsets.fromLTRB(
                    20,
                    keyboardOpen ? 8 : 12,
                    20,
                    keyboardOpen ? 10 : 16,
                  ),
                  child: Row(
                    children: [
                      if (keyboardOpen) ...[
                        OutlinedButton(
                          onPressed: _saving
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
                      ],
                      Expanded(
                        child: AnimatedContainer(
                          duration: reduce ? Duration.zero : AppMotion.state,
                          curve: AppMotion.easeOutExpo,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: FilledButton(
                            onPressed: _saving ? null : _save,
                            style: FilledButton.styleFrom(
                              backgroundColor: isConfirming
                                  ? const Color(0xFF059669)
                                  : const Color(0xFF5940AB),
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: _saving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        isConfirming
                                            ? Icons.verified_rounded
                                            : Icons.save_outlined,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        AppCopy.text(
                                          'text.save_review_7041ccfc',
                                        ),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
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
}
