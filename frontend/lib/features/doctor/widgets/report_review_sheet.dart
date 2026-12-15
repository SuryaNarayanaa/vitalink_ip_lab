import 'package:frontend/core/config/app_properties.dart';
import 'package:flutter/material.dart';
import 'package:frontend/core/widgets/common/api_error_state.dart';

/// Owns its controller until the route has actually unmounted, including exit animation.
class ReportReviewSheet extends StatefulWidget {
  final String initialNotes;
  final bool isAlreadyReviewed;
  final Future<void> Function(String notes, bool markReviewed) onSave;
  const ReportReviewSheet({
    super.key,
    required this.initialNotes,
    required this.onSave,
    this.isAlreadyReviewed = false,
  });

  @override
  State<ReportReviewSheet> createState() => _ReportReviewSheetState();
}

class _ReportReviewSheetState extends State<ReportReviewSheet> {
  late final TextEditingController _notes = TextEditingController(
    text: widget.initialNotes,
  );
  late bool _markReviewed = widget.isAlreadyReviewed;
  bool _saving = false;
  Object? _error;

  @override
  void dispose() {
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
      if (mounted) Navigator.of(context).pop(true);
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
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: Material(
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            24 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppCopy.text('text.review_report_9ab46d2d'),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1E1E5E),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppCopy.text(
                  'text.read_the_report_add_notes_and_explicitly_record__9f27f050',
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _notes,
                enabled: !_saving,
                maxLines: 4,
                maxLength: 4000,
                decoration: InputDecoration(
                  labelText: AppCopy.text('text.review_notes_78a36080'),
                  hintText: AppCopy.text(
                    'text.clinical_observations_and_instructions_d07af773',
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF9FAFB),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Material(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(16),
                child: SwitchListTile(
                  title: Text(
                    widget.isAlreadyReviewed
                        ? 'Report already reviewed'
                        : AppCopy.text('text.record_report_review_d6af738a'),
                  ),
                  subtitle: Text(
                    widget.isAlreadyReviewed
                        ? 'This report has already been recorded as reviewed.'
                        : AppCopy.text(
                            'text.confirms_you_have_reviewed_this_report_6e215a6a',
                          ),
                  ),
                  value: _markReviewed,
                  activeThumbColor: const Color(0xFF6366F1),
                  onChanged: (_saving || widget.isAlreadyReviewed)
                      ? null
                      : (value) => setState(() => _markReviewed = value),
                ),
              ),
              if (_error != null)
                ApiErrorState(error: _error, onRetry: _save, compact: true),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF6366F1),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(AppCopy.text('text.save_review_7041ccfc')),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
