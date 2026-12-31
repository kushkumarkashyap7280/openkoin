import 'package:flutter/material.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../domain/app_lock_service.dart';

/// Opens a dialog asking the user to create and confirm a new app lock password.
/// Returns the validated plain password (to be hashed before persisting), or `null` if cancelled.
Future<String?> showSetAppLockPasswordDialog(
  BuildContext context, {
  String title = 'Set App Password',
  String subtitle = 'Use at least 4 characters (PIN or regular password).',
  String confirmLabel = 'Save Password',
}) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _SetPasswordDialog(
      title: title,
      subtitle: subtitle,
      confirmLabel: confirmLabel,
    ),
  );
}

class _SetPasswordDialog extends StatefulWidget {
  const _SetPasswordDialog({
    required this.title,
    required this.subtitle,
    required this.confirmLabel,
  });

  final String title;
  final String subtitle;
  final String confirmLabel;

  @override
  State<_SetPasswordDialog> createState() => _SetPasswordDialogState();
}

class _SetPasswordDialogState extends State<_SetPasswordDialog> {
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _submit() {
    final password = _passwordController.text;
    final confirm = _confirmController.text;
    final err = validateAppLockPassword(password) ??
        validateAppLockPasswordMatch(password, confirm);
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    Navigator.of(context).pop(password);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      title: Text(
        widget.title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: t.textPrimary,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.subtitle,
              style: TextStyle(fontSize: 12.5, color: t.textMuted),
            ),
            const SizedBox(height: 14),
            TextField(
              key: const Key('set_password_input'),
              controller: _passwordController,
              obscureText: _obscurePassword,
              autofocus: true,
              textInputAction: TextInputAction.next,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              decoration: InputDecoration(
                labelText: 'New password',
                filled: true,
                fillColor: const Color(0xFFF3F4F8),
                suffixIcon: IconButton(
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_rounded
                        : Icons.visibility_off_rounded,
                  ),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('confirm_password_input'),
              controller: _confirmController,
              obscureText: _obscureConfirm,
              textInputAction: TextInputAction.done,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: 'Confirm password',
                filled: true,
                fillColor: const Color(0xFFF3F4F8),
                suffixIcon: IconButton(
                  onPressed: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                  icon: Icon(
                    _obscureConfirm
                        ? Icons.visibility_rounded
                        : Icons.visibility_off_rounded,
                  ),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                key: const Key('set_password_error_text'),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: t.negative,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('set_password_save_button'),
          style: FilledButton.styleFrom(
            backgroundColor: t.inkStrong,
            foregroundColor: t.onInk,
            shape: const StadiumBorder(),
          ),
          onPressed: _submit,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

/// Opens a dialog asking the user to verify their current password before changing/disabling lock.
/// Returns `true` if verified, or `false`/`null` if cancelled.
Future<bool?> showVerifyAppLockPasswordDialog(
  BuildContext context, {
  required String? storedHash,
  String title = 'Verify Password',
  String subtitle = 'Enter your current password to continue.',
  String confirmLabel = 'Confirm',
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _VerifyPasswordDialog(
      storedHash: storedHash,
      title: title,
      subtitle: subtitle,
      confirmLabel: confirmLabel,
    ),
  );
}

class _VerifyPasswordDialog extends StatefulWidget {
  const _VerifyPasswordDialog({
    required this.storedHash,
    required this.title,
    required this.subtitle,
    required this.confirmLabel,
  });

  final String? storedHash;
  final String title;
  final String subtitle;
  final String confirmLabel;

  @override
  State<_VerifyPasswordDialog> createState() => _VerifyPasswordDialogState();
}

class _VerifyPasswordDialogState extends State<_VerifyPasswordDialog> {
  final _controller = TextEditingController();
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_controller.text.isEmpty) {
      setState(() => _error = 'Please enter your current password.');
      return;
    }
    if (!verifyAppLockPassword(_controller.text, widget.storedHash)) {
      setState(() => _error = 'Incorrect password.');
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      title: Text(
        widget.title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: t.textPrimary,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.subtitle,
              style: TextStyle(fontSize: 12.5, color: t.textMuted),
            ),
            const SizedBox(height: 14),
            TextField(
              key: const Key('verify_password_input'),
              controller: _controller,
              obscureText: _obscure,
              autofocus: true,
              textInputAction: TextInputAction.done,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: 'Current password',
                filled: true,
                fillColor: const Color(0xFFF3F4F8),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_rounded
                        : Icons.visibility_off_rounded,
                  ),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                key: const Key('verify_password_error_text'),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: t.negative,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('verify_password_confirm_button'),
          style: FilledButton.styleFrom(
            backgroundColor: t.inkStrong,
            foregroundColor: t.onInk,
            shape: const StadiumBorder(),
          ),
          onPressed: _submit,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
