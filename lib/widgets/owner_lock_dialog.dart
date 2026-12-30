import 'package:material_ui/material_ui.dart';

import '../services/app_state.dart';
import '../services/owner_security_service.dart';
import '../theme/app_theme.dart';

/// Enforces Biometric (Fingerprint / Face Lock) first, with App PIN fallback.
/// Returns true ONLY if currentUser is Owner AND authentication succeeded.
Future<bool> showOwnerUnlockFlow(
  BuildContext context,
  AppState state, {
  String? actionLabelHi,
  String? actionLabelEn,
}) async {
  if (!state.isOwner) return false;

  final hasPin = await state.securityService.hasOwnerPin();
  if (!context.mounted) return false;

  if (!hasPin) {
    final created = await _showCreateOwnerPinDialog(context, state);
    if (!created || !context.mounted) return false;
  }

  final reason = state.tr(
    actionLabelHi ?? 'Owner सेटिंग्स खोलने के लिए Fingerprint / Face Lock से सत्यापित करें',
    actionLabelEn ?? 'Verify with Fingerprint / Face Lock to access Owner controls',
  );

  final outcome = await state.securityService.authenticateBiometric(
    reason: reason,
  );
  if (outcome == BiometricAuthOutcome.success) {
    return true;
  }
  if (!context.mounted) return false;

  return _showPinFallbackDialog(
    context,
    state,
    biometricUnavailable: outcome == BiometricAuthOutcome.unavailable,
  );
}

Future<bool> _showCreateOwnerPinDialog(
  BuildContext context,
  AppState state,
) async {
  final pinCtrl = TextEditingController();
  final confirmCtrl = TextEditingController();
  String? errorText;

  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.security_rounded, color: AppTheme.emerald),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                state.tr('Owner सुरक्षा PIN सेट करें', 'Set Owner Security PIN'),
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              state.tr(
                'बायोमेट्रिक उपलब्ध न होने या विफल होने पर यह 4–8 अंकों का PIN बैकअप लॉक होगा।',
                'This 4–8 digit PIN protects Owner actions if device biometric is unavailable or fails.',
              ),
              style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pinCtrl,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 8,
              decoration: InputDecoration(
                labelText: state.tr('नया PIN (4-8 अंक)', 'New PIN (4-8 digits)'),
                prefixIcon: const Icon(Icons.pin_rounded),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: confirmCtrl,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 8,
              decoration: InputDecoration(
                labelText: state.tr('PIN दोबारा डालें', 'Confirm PIN'),
                prefixIcon: const Icon(Icons.lock_outline_rounded),
              ),
            ),
            if (errorText != null) ...[
              const SizedBox(height: 6),
              Text(
                errorText!,
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(state.tr('रद्द करें', 'Cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.emerald),
            onPressed: () async {
              final p1 = pinCtrl.text.trim();
              final p2 = confirmCtrl.text.trim();
              if (!state.securityService.isValidPinFormat(p1)) {
                setDialogState(() {
                  errorText = state.tr(
                    'कृपया 4 से 8 अंकों का सही PIN डालें।',
                    'Please enter a valid 4 to 8 digit PIN.',
                  );
                });
                return;
              }
              if (p1 != p2) {
                setDialogState(() {
                  errorText = state.tr(
                    'दोनों PIN मेल नहीं खा रहे हैं।',
                    'PINs do not match.',
                  );
                });
                return;
              }
              await state.securityService.setOwnerPin(p1);
              if (ctx.mounted) Navigator.pop(ctx, true);
            },
            child: Text(state.tr('PIN सेव करें', 'Save PIN')),
          ),
        ],
      ),
    ),
  );
  return result ?? false;
}

Future<bool> _showPinFallbackDialog(
  BuildContext context,
  AppState state, {
  required bool biometricUnavailable,
}) async {
  final pinCtrl = TextEditingController();
  String? errorText;
  bool checking = false;

  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.saffron.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.lock_rounded, color: AppTheme.emerald),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                state.tr('Owner लॉक खोलें', 'Owner Verification'),
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              biometricUnavailable
                  ? state.tr(
                      'इस डिवाइस पर Fingerprint/Face लॉक उपलब्ध नहीं है। अपना Owner App PIN डालें।',
                      'Device biometric is unavailable. Enter your Owner App PIN to continue.',
                    )
                  : state.tr(
                      'बायोमेट्रिक से सत्यापन नहीं हुआ। अपना Owner App PIN डालें या फिर से Fingerprint आज़माएं।',
                      'Biometric was not completed. Enter your Owner App PIN or retry biometric.',
                    ),
              style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pinCtrl,
              keyboardType: TextInputType.number,
              obscureText: true,
              autofocus: true,
              maxLength: 8,
              decoration: InputDecoration(
                labelText: state.tr('Owner App PIN', 'Owner App PIN'),
                prefixIcon: const Icon(Icons.password_rounded),
              ),
              onSubmitted: (_) async {
                if (checking) return;
                setDialogState(() {
                  checking = true;
                  errorText = null;
                });
                final ok = await state.securityService.verifyOwnerPin(pinCtrl.text);
                if (!ctx.mounted) return;
                if (ok) {
                  Navigator.pop(ctx, true);
                } else {
                  setDialogState(() {
                    checking = false;
                    errorText = state.tr('गलत PIN! फिर से प्रयास करें।', 'Incorrect PIN! Please try again.');
                  });
                }
              },
            ),
            if (errorText != null) ...[
              const SizedBox(height: 4),
              Text(
                errorText!,
                style: const TextStyle(
                  color: Colors.red,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (!biometricUnavailable)
            TextButton.icon(
              onPressed: checking
                  ? null
                  : () async {
                      final outcome =
                          await state.securityService.authenticateBiometric(
                        reason: state.tr(
                          'Owner सत्यापन के लिए Fingerprint / Face Lock',
                          'Verify with Fingerprint / Face Lock',
                        ),
                      );
                      if (outcome == BiometricAuthOutcome.success && ctx.mounted) {
                        Navigator.pop(ctx, true);
                      }
                    },
              icon: const Icon(Icons.fingerprint_rounded, size: 18),
              label: Text(state.tr('बायोमेट्रिक', 'Biometric')),
            ),
          TextButton(
            onPressed: checking ? null : () => Navigator.pop(ctx, false),
            child: Text(state.tr('रद्द करें', 'Cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.emerald),
            onPressed: checking
                ? null
                : () async {
                    setDialogState(() {
                      checking = true;
                      errorText = null;
                    });
                    final ok = await state.securityService
                        .verifyOwnerPin(pinCtrl.text);
                    if (!ctx.mounted) return;
                    if (ok) {
                      Navigator.pop(ctx, true);
                    } else {
                      setDialogState(() {
                        checking = false;
                        errorText = state.tr(
                          'गलत PIN! फिर से प्रयास करें।',
                          'Incorrect PIN! Please try again.',
                        );
                      });
                    }
                  },
            child: Text(state.tr('अनलॉक करें', 'Unlock')),
          ),
        ],
      ),
    ),
  );
  return result ?? false;
}
