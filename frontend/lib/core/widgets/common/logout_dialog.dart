import 'dart:async';

import 'package:frontend/core/config/app_properties.dart';
import 'package:flutter/material.dart';
import 'package:styled_widget/styled_widget.dart';

class LogoutDialog extends StatefulWidget {
  final FutureOr<void> Function() onLogout;

  const LogoutDialog({super.key, required this.onLogout});

  @override
  State<LogoutDialog> createState() => _LogoutDialogState();
}

class _LogoutDialogState extends State<LogoutDialog> {
  bool _isLoggingOut = false;

  Future<void> _handleConfirm() async {
    if (_isLoggingOut) return;
    setState(() => _isLoggingOut = true);
    try {
      await widget.onLogout();
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoggingOut = false);
      }
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return PopScope(
      canPop: !_isLoggingOut,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        elevation: 0,
        backgroundColor: Colors.transparent,
        child: _content(context),
      ),
    );
  }

  Widget _content(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header with Close Icon
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(AppCopy.text('text.logout_877a6a0b'))
                  .fontSize(22)
                  .fontWeight(FontWeight.bold)
                  .textColor(const Color(0xFF1F2937)),
              IconButton(
                tooltip: AppCopy.text('text.close_cd86acc3'),
                onPressed: _isLoggingOut
                    ? null
                    : () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: Color(0xFF6B7280)),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Icon
          <Widget>[
                const Icon(Icons.logout_rounded, color: Colors.red, size: 48),
              ]
              .toColumn()
              .padding(all: 20)
              .decorated(
                color: Colors.red.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              )
              .padding(bottom: 24),

          Text(AppCopy.text('text.are_you_sure_you_want_to_logout_ef0b4f08'))
              .fontSize(16)
              .textColor(const Color(0xFF4B5563))
              .textAlignment(TextAlign.center)
              .padding(bottom: 32),

          // Logout Button
          ElevatedButton.icon(
            onPressed: _isLoggingOut ? null : _handleConfirm,
            icon: _isLoggingOut
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.logout, color: Colors.white),
            label: Text(
              _isLoggingOut
                  ? AppCopy.label('Logging out...')
                  : AppCopy.text('text.logout_877a6a0b'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.red.withValues(alpha: 0.6),
              disabledForegroundColor: Colors.white,
              minimumSize: const Size.fromHeight(56),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 4,
              shadowColor: Colors.red.withValues(alpha: 0.3),
            ),
          ),
        ],
      ),
    );
  }
}
