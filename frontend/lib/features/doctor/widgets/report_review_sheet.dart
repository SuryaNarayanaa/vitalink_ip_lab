import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:frontend/core/config/app_properties.dart';
import 'package:frontend/core/motion/app_motion.dart';
import 'package:frontend/core/widgets/common/api_error_state.dart';
import 'package:frontend/core/widgets/common/file_preview_modal.dart';

/// Owns its controller until the route has actually unmounted, including exit animation.
/// Compact header, explicit review outcomes (Cancel / Save notes only / Save and mark
/// reviewed), auto-scroll on focus, and a shadowed sticky footer keep actions clear of
/// the soft keyboard while preventing accidental or no-op saves.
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
  bool _saving = false;
  bool _savingMarkReviewed = false;
  bool _lastAttemptMarkReviewed = false;
  Object? _error;

  bool get _notesChanged => _notes.text.trim() != widget.initialNotes.trim();

  @override
  void initState() {
    super.initState();
    _notesFocus.addListener(_onNotesFocusChange);
    _notes.addListener(_onNotesTextChange);
  }

  void _onNotesTextChange() {
    if (!mounted) return;
    setState(() {
      if (_error != null) _error = null;
    });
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
    _notes
      ..removeListener(_onNotesTextChange)
      ..dispose();
    super.dispose();
  }

  Future<void> _save({required bool markReviewed}) async {
    if (_saving) return;
    if (!markReviewed && !_notesChanged) return;
    setState(() {
      _saving = true;
      _savingMarkReviewed = markReviewed;
      _lastAttemptMarkReviewed = markReviewed;
      _error = null;
    });
    try {
      await widget.onSave(_notes.text.trim(), markReviewed);
      if (mounted) {
        if (!AppMotion.reduce(context)) HapticFeedback.mediumImpact();
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _savingMarkReviewed = false;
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
    final canSaveNotesOnly = _notesChanged && !_saving;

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
                            scrollPadding: const EdgeInsets.only(bottom: 88),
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
                        if (!keyboardOpen) ...[
                          const SizedBox(height: 10),
                          AnimatedContainer(
                            duration: reduce ? Duration.zero : AppMotion.state,
                            curve: AppMotion.easeOutExpo,
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: widget.isAlreadyReviewed
                                  ? const Color(0xFFECFDF5)
                                  : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: widget.isAlreadyReviewed
                                    ? const Color(0xFFA7F3D0)
                                    : const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  widget.isAlreadyReviewed
                                      ? Icons.verified_rounded
                                      : Icons.pending_actions_rounded,
                                  size: 18,
                                  color: widget.isAlreadyReviewed
                                      ? const Color(0xFF059669)
                                      : const Color(0xFF4F46E5),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    widget.isAlreadyReviewed
                                        ? AppCopy.label(
                                            'This report has already been recorded as reviewed.',
                                          )
                                        : AppCopy.label(
                                            'Saving notes only keeps this report pending. Use Save and mark reviewed to complete review.',
                                          ),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      height: 1.35,
                                      fontWeight: FontWeight.w500,
                                      color: widget.isAlreadyReviewed
                                          ? const Color(0xFF065F46)
                                          : const Color(0xFF475569),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (_error != null) ...[
                          const SizedBox(height: 8),
                          ApiErrorState(
                            error: _error,
                            onRetry: () => _save(
                              markReviewed: _lastAttemptMarkReviewed,
                            ),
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
                  child: widget.isAlreadyReviewed
                      ? _buildAlreadyReviewedFooter(
                          keyboardOpen: keyboardOpen,
                          canSaveNotesOnly: canSaveNotesOnly,
                        )
                      : _buildPendingFooter(
                          keyboardOpen: keyboardOpen,
                          canSaveNotesOnly: canSaveNotesOnly,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAlreadyReviewedFooter({
    required bool keyboardOpen,
    required bool canSaveNotesOnly,
  }) {
    return Row(
      children: [
        if (keyboardOpen) ...[
          _buildKeyboardDismissButton(),
          const SizedBox(width: 10),
        ] else ...[
          OutlinedButton(
            onPressed: _saving ? null : () => Navigator.of(context).pop(false),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(AppCopy.text('text.cancel_35afca3b')),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: FilledButton(
            key: const ValueKey('save-notes-only'),
            onPressed: canSaveNotesOnly
                ? () => _save(markReviewed: false)
                : null,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF5940AB),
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
                      const Icon(Icons.save_outlined, size: 18),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          AppCopy.label('Save notes'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildPendingFooter({
    required bool keyboardOpen,
    required bool canSaveNotesOnly,
  }) {
    final markReviewedButton = FilledButton(
      key: const ValueKey('save-and-mark-reviewed'),
      onPressed: _saving ? null : () => _save(markReviewed: true),
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFF059669),
        padding: EdgeInsets.symmetric(
          vertical: keyboardOpen ? 13 : 15,
          horizontal: 14,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: (_saving && _savingMarkReviewed)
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
                const Icon(Icons.verified_rounded, size: 18),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    AppCopy.label('Save and mark reviewed'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
    );

    final saveNotesButton = OutlinedButton(
      key: const ValueKey('save-notes-only'),
      onPressed: canSaveNotesOnly ? () => _save(markReviewed: false) : null,
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF4338CA),
        padding: EdgeInsets.symmetric(
          vertical: keyboardOpen ? 13 : 13,
          horizontal: 12,
        ),
        side: BorderSide(
          color: canSaveNotesOnly
              ? const Color(0xFF6366F1)
              : const Color(0xFFE5E7EB),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: (_saving && !_savingMarkReviewed)
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(
              AppCopy.label('Save notes only'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
    );

    if (keyboardOpen) {
      return Row(
        children: [
          _buildKeyboardDismissButton(),
          const SizedBox(width: 8),
          Flexible(flex: 4, child: saveNotesButton),
          const SizedBox(width: 8),
          Expanded(flex: 6, child: markReviewedButton),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        markReviewedButton,
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _saving
                    ? null
                    : () => Navigator.of(context).pop(false),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF4B5563),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  side: const BorderSide(color: Color(0xFFD1D5DB)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  AppCopy.text('text.cancel_35afca3b'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(flex: 2, child: saveNotesButton),
          ],
        ),
      ],
    );
  }

  Widget _buildKeyboardDismissButton() {
    return OutlinedButton(
      onPressed: _saving ? null : () => FocusScope.of(context).unfocus(),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: const Icon(Icons.keyboard_hide_rounded, size: 20),
    );
  }
}
