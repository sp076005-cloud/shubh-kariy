import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../models/app_models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/owner_lock_dialog.dart';

class AuthScreen extends StatefulWidget {
  final AppState state;
  const AuthScreen({super.key, required this.state});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _usePhone = true;
  bool _otpSent = false;
  bool _otpVerified = false;
  bool _isNewUser = true;
  bool _wantsHelper = false;
  bool _busy = false;

  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();

  final _nameCtrl = TextEditingController();
  final _handleCtrl = TextEditingController();
  final _cityCtrl = TextEditingController(text: 'Jaipur, Rajasthan');
  final _bioCtrl = TextEditingController(
    text: 'हर खुशी में नेक कार्य 🌿 | Spreading kindness via Shubh Kariy',
  );
  final _ownerPinCtrl = TextEditingController();
  final _ownerPinConfirmCtrl = TextEditingController();

  String? _generatedOtp;
  String? _avatarPath;
  UserAccount? _matchedAccount;
  String? _errorMsg;

  bool get _willClaimSingleOwner =>
      !widget.state.hasOwnerRegistered &&
      widget.state.registeredAccounts.isEmpty;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _otpCtrl.dispose();
    _nameCtrl.dispose();
    _handleCtrl.dispose();
    _cityCtrl.dispose();
    _bioCtrl.dispose();
    _ownerPinCtrl.dispose();
    _ownerPinConfirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    final s = widget.state;
    setState(() => _errorMsg = null);

    if (_usePhone) {
      final digits = _phoneCtrl.text.replaceAll(RegExp(r'[^0-9+]'), '');
      if (digits.length < 10) {
        setState(() {
          _errorMsg = s.tr(
            'कृपया सही 10 अंकों का मोबाइल नंबर डालें।',
            'Please enter a valid 10+ digit phone number.',
          );
        });
        return;
      }
    } else {
      final email = _emailCtrl.text.trim();
      if (!email.contains('@') || !email.contains('.')) {
        setState(() {
          _errorMsg = s.tr(
            'कृपया सही ईमेल पता डालें।',
            'Please enter a valid email address.',
          );
        });
        return;
      }
    }

    setState(() => _busy = true);
    final existing = await s.authRepo.findByCredential(
      phone: _usePhone ? _phoneCtrl.text : null,
      email: _usePhone ? null : _emailCtrl.text,
    );
    final otp = await s.authRepo.requestOtp(
      phone: _usePhone ? _phoneCtrl.text : null,
      email: _usePhone ? null : _emailCtrl.text,
    );

    if (!mounted) return;
    setState(() {
      _busy = false;
      _otpSent = true;
      _otpVerified = false;
      _matchedAccount = existing;
      _isNewUser = existing == null;
      _generatedOtp = otp;
      _otpCtrl.clear();
    });
  }

  Future<void> _verifyOtp() async {
    final s = widget.state;
    setState(() => _errorMsg = null);

    if (_generatedOtp == null ||
        !s.authRepo.verifyOtp(
          expectedOtp: _generatedOtp!,
          enteredOtp: _otpCtrl.text,
        )) {
      setState(() {
        _errorMsg = s.tr(
          'गलत OTP! कृपया ऊपर दिखाया गया 6-अंक का कोड डालें।',
          'Invalid OTP! Please enter the 6-digit code shown above.',
        );
      });
      return;
    }

    if (!_isNewUser && _matchedAccount != null) {
      setState(() => _busy = true);
      await s.loginExistingAccount(_matchedAccount!);
      if (!mounted) return;
      setState(() => _busy = false);
      return;
    }

    setState(() => _otpVerified = true);
  }

  Future<void> _pickAvatar() async {
    final picker = ImagePicker();
    final xfile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 600,
    );
    if (xfile != null && mounted) {
      setState(() => _avatarPath = xfile.path);
    }
  }

  Future<void> _completeRegistration() async {
    final s = widget.state;
    setState(() => _errorMsg = null);

    if (_nameCtrl.text.trim().isEmpty) {
      setState(() {
        _errorMsg = s.tr('कृपया अपना नाम लिखें।', 'Please enter your name.');
      });
      return;
    }

    if (_willClaimSingleOwner) {
      final p1 = _ownerPinCtrl.text.trim();
      final p2 = _ownerPinConfirmCtrl.text.trim();
      if (!s.securityService.isValidPinFormat(p1)) {
        setState(() {
          _errorMsg = s.tr(
            'Owner सुरक्षा के लिए 4–8 अंकों का PIN अनिवार्य है।',
            'A 4–8 digit Owner Security PIN is required for the Owner account.',
          );
        });
        return;
      }
      if (p1 != p2) {
        setState(() {
          _errorMsg = s.tr(
            'दोनों Owner PIN मेल नहीं खा रहे।',
            'Owner PINs do not match.',
          );
        });
        return;
      }
    }

    setState(() => _busy = true);
    try {
      await s.registerAndLogin(
        name: _nameCtrl.text,
        handle: _handleCtrl.text,
        phone: _usePhone ? _phoneCtrl.text : null,
        email: _usePhone ? null : _emailCtrl.text,
        city: _cityCtrl.text,
        bio: _bioCtrl.text,
        localAvatarPath: _avatarPath,
        wantsHelperAccount: _willClaimSingleOwner ? false : _wantsHelper,
        ownerPinIfFirstAccount:
            _willClaimSingleOwner ? _ownerPinCtrl.text.trim() : null,
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _errorMsg = e.toString();
        });
      }
    }
  }

  Future<void> _quickSwitchToAccount(UserAccount acc) async {
    final s = widget.state;
    // Security: if switching to Owner account, require Biometric/PIN verification.
    if (acc.isOwner) {
      await s.loginExistingAccount(acc);
      if (!mounted) return;
      final ok = await showOwnerUnlockFlow(
        context,
        s,
        actionLabelHi: 'Owner अकाउंट में लॉगिन के लिए बायोमेट्रिक/PIN सत्यापित करें',
        actionLabelEn: 'Verify Biometric/PIN to sign in as Owner',
      );
      if (!ok && mounted) {
        await s.logout();
      }
      return;
    }
    await s.loginExistingAccount(acc);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? const [Color(0xFF071E15), Color(0xFF0B291D)]
                : const [Color(0xFF073B27), Color(0xFF0E6B47), Color(0xFFF6FAF7)],
            stops: isDark ? const [0.0, 1.0] : const [0.0, 0.34, 0.35],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: Colors.white.withValues(alpha: 0.14),
                      ),
                      onPressed: s.reopenOnboarding,
                      icon: const Icon(Icons.policy_outlined, size: 16),
                      label: Text(s.tr('नियम पढ़ें', 'Rules')),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.saffronWarm,
                        backgroundColor: Colors.white.withValues(alpha: 0.14),
                      ),
                      onPressed: s.toggleLanguage,
                      icon: const Icon(Icons.translate_rounded, size: 16),
                      label: Text(s.lang == AppLang.hi ? 'English' : 'हिन्दी'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Image.asset(
                    'assets/images/shubh_logo.png',
                    width: 82,
                    height: 82,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Shubh Kariy',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  s.tr(
                    'सुरक्षित लॉगिन • एक अकाउंट से नेक कार्य व सेवा',
                    'Secure Sign In • Verified Local Seva Community',
                  ),
                  style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                ),
                const SizedBox(height: 18),

                // Main Auth Card
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_willClaimSingleOwner)
                          Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.saffron.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppTheme.saffron.withValues(alpha: 0.6),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.verified_user_rounded,
                                    color: AppTheme.emeraldDark),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    s.tr(
                                      'पहला रजिस्टर्ड अकाउंट ही एकमात्र App Owner होगा। आगे केवल Owner ही Support QR बदल सकेगा।',
                                      'The first registered account becomes the single App Owner. Only the Owner can manage Support QR & private feedback.',
                                    ),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.emerald.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.shield_outlined,
                                    color: AppTheme.emerald, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    s.tr(
                                      'नया खाता सामान्य यूज़र/हेल्पर के रूप में बनेगा। App Owner पहले से सेट है।',
                                      'New registrations create a standard User or Helper account. App Owner is already locked.',
                                    ),
                                    style: const TextStyle(fontSize: 11.5),
                                  ),
                                ),
                              ],
                            ),
                          ),

                        if (!_otpVerified) ...[
                          SegmentedButton<bool>(
                            segments: [
                              ButtonSegment(
                                value: true,
                                icon: const Icon(Icons.phone_android_rounded,
                                    size: 18),
                                label: Text(s.tr('मोबाइल OTP', 'Phone OTP')),
                              ),
                              ButtonSegment(
                                value: false,
                                icon: const Icon(Icons.email_outlined, size: 18),
                                label: Text(s.tr('ईमेल OTP', 'Email OTP')),
                              ),
                            ],
                            selected: {_usePhone},
                            onSelectionChanged: (val) {
                              setState(() {
                                _usePhone = val.first;
                                _otpSent = false;
                                _generatedOtp = null;
                                _errorMsg = null;
                              });
                            },
                          ),
                          const SizedBox(height: 14),
                          if (_usePhone)
                            TextField(
                              controller: _phoneCtrl,
                              keyboardType: TextInputType.phone,
                              decoration: InputDecoration(
                                labelText:
                                    s.tr('मोबाइल नंबर', 'Phone Number'),
                                hintText: '+91 9876543210',
                                prefixIcon: const Icon(Icons.call_rounded),
                              ),
                            )
                          else
                            TextField(
                              controller: _emailCtrl,
                              keyboardType: TextInputType.emailAddress,
                              decoration: InputDecoration(
                                labelText: s.tr('ईमेल पता', 'Email Address'),
                                hintText: 'name@example.com',
                                prefixIcon: const Icon(Icons.email_rounded),
                              ),
                            ),
                          if (_otpSent && _generatedOtp != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppTheme.emerald.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppTheme.emerald.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.sms_rounded,
                                      color: AppTheme.emerald, size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      s.tr(
                                        'Phase 1 टेस्ट OTP: $_generatedOtp ${_isNewUser ? "(नया अकाउंट)" : "(मौजूदा अकाउंट मिला)"}',
                                        'Phase 1 Test OTP: $_generatedOtp ${_isNewUser ? "(New Account)" : "(Existing Account Found)"}',
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                        color: AppTheme.emerald,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _otpCtrl,
                              keyboardType: TextInputType.number,
                              maxLength: 6,
                              decoration: InputDecoration(
                                labelText:
                                    s.tr('6-अंक का OTP डालें', 'Enter 6-digit OTP'),
                                prefixIcon: const Icon(Icons.lock_clock_rounded),
                              ),
                            ),
                          ],
                          if (_errorMsg != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _errorMsg!,
                              style: const TextStyle(
                                color: Colors.red,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.emerald,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onPressed: _busy
                                ? null
                                : (_otpSent ? _verifyOtp : _sendOtp),
                            child: Text(
                              _otpSent
                                  ? (_isNewUser
                                      ? s.tr('OTP सत्यापित करें →',
                                          'Verify OTP →')
                                      : s.tr('सत्यापित कर लॉगिन करें',
                                          'Verify & Sign In'))
                                  : s.tr('OTP भेजें', 'Send OTP'),
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                          ),
                          if (_otpSent)
                            TextButton(
                              onPressed: _busy ? null : _sendOtp,
                              child: Text(
                                  s.tr('OTP दोबारा भेजें', 'Resend OTP')),
                            ),
                        ] else ...[
                          // Verified New User Profile Setup
                          Text(
                            _willClaimSingleOwner
                                ? s.tr('Owner प्रोफ़ाइल व सुरक्षा PIN सेट करें',
                                    'Setup Owner Profile & Security PIN')
                                : s.tr('अपनी प्रोफ़ाइल पूरी करें',
                                    'Complete Your Profile'),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Center(
                            child: InkWell(
                              onTap: _pickAvatar,
                              borderRadius: BorderRadius.circular(50),
                              child: CircleAvatar(
                                radius: 38,
                                backgroundColor:
                                    AppTheme.emerald.withValues(alpha: 0.14),
                                backgroundImage: _avatarPath != null
                                    ? FileImage(File(_avatarPath!))
                                    : null,
                                child: _avatarPath == null
                                    ? const Icon(Icons.add_a_photo_rounded,
                                        color: AppTheme.emerald, size: 28)
                                    : null,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Center(
                            child: Text(
                              s.tr('प्रोफ़ाइल फ़ोटो चुनें (वैकल्पिक)',
                                  'Pick profile photo (optional)'),
                              style: TextStyle(
                                  fontSize: 11.5, color: Colors.grey.shade600),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _nameCtrl,
                            decoration: InputDecoration(
                              labelText: s.tr('पूरा नाम *', 'Full Name *'),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _handleCtrl,
                            decoration: InputDecoration(
                              labelText: s.tr('यूज़रनेम (@handle)', 'Handle'),
                              hintText: '@your_name',
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _cityCtrl,
                            decoration: InputDecoration(
                              labelText: s.tr('शहर / क्षेत्र', 'City / Area'),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _bioCtrl,
                            maxLines: 2,
                            decoration: const InputDecoration(labelText: 'Bio'),
                          ),
                          if (!_willClaimSingleOwner) ...[
                            const SizedBox(height: 8),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              activeThumbColor: AppTheme.emerald,
                              value: _wantsHelper,
                              onChanged: (v) =>
                                  setState(() => _wantsHelper = v),
                              title: Text(
                                s.tr('मैं Seva Helper भी बनना चाहता हूँ',
                                    'Register as a Seva Helper'),
                                style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                          if (_willClaimSingleOwner) ...[
                            const SizedBox(height: 12),
                            TextField(
                              controller: _ownerPinCtrl,
                              keyboardType: TextInputType.number,
                              obscureText: true,
                              maxLength: 8,
                              decoration: InputDecoration(
                                labelText: s.tr(
                                  'Owner App PIN सेट करें (4-8 अंक) *',
                                  'Create Owner App PIN (4-8 digits) *',
                                ),
                                prefixIcon: const Icon(Icons.pin_rounded),
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _ownerPinConfirmCtrl,
                              keyboardType: TextInputType.number,
                              obscureText: true,
                              maxLength: 8,
                              decoration: InputDecoration(
                                labelText: s.tr(
                                  'Owner PIN दोबारा डालें *',
                                  'Confirm Owner App PIN *',
                                ),
                                prefixIcon: const Icon(Icons.lock_rounded),
                              ),
                            ),
                          ],
                          if (_errorMsg != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _errorMsg!,
                              style: const TextStyle(
                                color: Colors.red,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.emerald,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onPressed: _busy ? null : _completeRegistration,
                            child: Text(
                              _willClaimSingleOwner
                                  ? s.tr('Owner अकाउंट बनाएं व शुरू करें',
                                      'Create Owner Account & Enter')
                                  : s.tr('अकाउंट बनाएं व शुरू करें',
                                      'Create Account & Enter'),
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                // Existing Saved Accounts on Device (helps test Owner vs Normal User)
                if (s.registeredAccounts.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.tr(
                              'इस डिवाइस पर मौजूद अकाउंट (टेस्टिंग / त्वरित लॉगिन)',
                              'Accounts on this device (Quick Sign-In)',
                            ),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...s.registeredAccounts.map(
                            (acc) => ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                backgroundColor: acc.isOwner
                                    ? AppTheme.saffron.withValues(alpha: 0.2)
                                    : AppTheme.emerald.withValues(alpha: 0.12),
                                child: Icon(
                                  acc.isOwner
                                      ? Icons.verified_user_rounded
                                      : Icons.person_rounded,
                                  color: acc.isOwner
                                      ? AppTheme.saffron
                                      : AppTheme.emerald,
                                  size: 20,
                                ),
                              ),
                              title: Text(
                                '${acc.name} (${acc.handle})',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 13),
                              ),
                              subtitle: Text(
                                '${acc.isOwner ? "OWNER 🔒" : acc.role.name.toUpperCase()} • ${acc.phone ?? acc.email ?? ""}',
                                style: const TextStyle(fontSize: 11.5),
                              ),
                              trailing: OutlinedButton(
                                onPressed: () => _quickSwitchToAccount(acc),
                                child: Text(s.tr('लॉगिन', 'Sign In')),
                              ),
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
        ),
      ),
    );
  }
}
