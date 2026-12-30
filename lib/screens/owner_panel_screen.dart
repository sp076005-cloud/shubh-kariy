import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../services/app_state.dart';
import '../theme/app_theme.dart';

/// Owner-only Dashboard.
/// Accessible ONLY after verifying `state.isOwner` AND Biometric / Owner PIN lock.
class OwnerPanelScreen extends StatefulWidget {
  final AppState state;
  final bool ownerUnlocked;

  const OwnerPanelScreen({
    super.key,
    required this.state,
    required this.ownerUnlocked,
  });

  @override
  State<OwnerPanelScreen> createState() => _OwnerPanelScreenState();
}

class _OwnerPanelScreenState extends State<OwnerPanelScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  late final TextEditingController _upiCtrl;
  late final TextEditingController _payeeCtrl;

  late final TextEditingController _ownerNameCtrl;
  late final TextEditingController _ownerHandleCtrl;
  late final TextEditingController _ownerCityCtrl;
  late final TextEditingController _ownerBioCtrl;
  String? _ownerAvatarPath;

  final _newPinCtrl = TextEditingController();
  final _confirmPinCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 4, vsync: this);
    final s = widget.state;
    _upiCtrl = TextEditingController(text: s.supportUpiId);
    _payeeCtrl = TextEditingController(text: s.supportPayeeName);
    _ownerNameCtrl = TextEditingController(text: s.userName);
    _ownerHandleCtrl = TextEditingController(text: s.userHandle);
    _ownerCityCtrl = TextEditingController(text: s.userCity);
    _ownerBioCtrl = TextEditingController(text: s.userBio);
    _ownerAvatarPath = s.userAvatarPath;
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _upiCtrl.dispose();
    _payeeCtrl.dispose();
    _ownerNameCtrl.dispose();
    _ownerHandleCtrl.dispose();
    _ownerCityCtrl.dispose();
    _ownerBioCtrl.dispose();
    _newPinCtrl.dispose();
    _confirmPinCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveSupportQr() async {
    final s = widget.state;
    final ok = await s.updateSupportQr(
      upiId: _upiCtrl.text,
      payeeName: _payeeCtrl.text,
      ownerUnlocked: widget.ownerUnlocked,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? s.tr(
                  'Support QR पूरे ऐप में अपडेट हो गया!',
                  'Support QR updated across the entire app!',
                )
              : s.tr(
                  'सही UPI ID डालें (जैसे name@upi) या Owner अनलॉक जांचें।',
                  'Enter a valid UPI ID (e.g. name@upi).',
                ),
        ),
      ),
    );
    setState(() {});
  }

  Future<void> _pickOwnerPhoto() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 600,
    );
    if (file != null && mounted) {
      setState(() => _ownerAvatarPath = file.path);
    }
  }

  Future<void> _saveOwnerProfile() async {
    final s = widget.state;
    final ok = await s.updateProfile(
      name: _ownerNameCtrl.text,
      handle: _ownerHandleCtrl.text,
      city: _ownerCityCtrl.text,
      bio: _ownerBioCtrl.text,
      localAvatarPath: _ownerAvatarPath,
      ownerUnlocked: widget.ownerUnlocked,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? s.tr('Owner प्रोफ़ाइल अपडेट हो गई!', 'Owner profile updated!')
              : s.tr('अनलॉक आवश्यक है।', 'Owner unlock required.'),
        ),
      ),
    );
  }

  Future<void> _updatePin() async {
    final s = widget.state;
    final p1 = _newPinCtrl.text.trim();
    final p2 = _confirmPinCtrl.text.trim();
    if (!s.securityService.isValidPinFormat(p1)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              s.tr('4 से 8 अंकों का PIN डालें।', 'Enter a 4 to 8 digit PIN.')),
        ),
      );
      return;
    }
    if (p1 != p2) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              s.tr('दोनों PIN मेल नहीं खाते।', 'PINs do not match.')),
        ),
      );
      return;
    }
    await s.securityService.setOwnerPin(p1);
    _newPinCtrl.clear();
    _confirmPinCtrl.clear();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.tr('Owner PIN सुरक्षित रूप से बदल दिया गया!',
            'Owner App PIN updated securely!')),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;

    // Hard UI-level guard in addition to backend/AppState guard.
    if (!s.isOwner || !widget.ownerUnlocked) {
      return Scaffold(
        appBar: AppBar(title: Text(s.tr('पहुंच अस्वीकृत', 'Access Denied'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              s.tr(
                'यह स्क्रीन केवल सत्यापित App Owner के लिए है।',
                'This panel is restricted to the verified App Owner only.',
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final feedbacks =
        s.getOwnerDonationFeedbacks(ownerUnlocked: widget.ownerUnlocked);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.admin_panel_settings_rounded,
                color: AppTheme.emerald),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                s.tr('Owner सुरक्षा पैनल', 'Owner Security Panel'),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabCtrl,
          isScrollable: true,
          indicatorColor: AppTheme.emerald,
          labelColor: AppTheme.emerald,
          tabs: [
            Tab(text: s.tr('Support QR', 'Support QR')),
            Tab(text: '${s.tr("राय (Ray)", "Feedback")} (${feedbacks.length})'),
            Tab(text: s.tr('Owner प्रोफ़ाइल', 'Owner Profile')),
            Tab(text: s.tr('सुरक्षा PIN', 'Security PIN')),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          // 1. Support QR Editor (Owner Only)
          SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.emerald.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    s.tr(
                      'पूरे ऐप में केवल यही एक Support/Donate QR दिखाई देगा। सामान्य यूज़र इसे नहीं बदल सकते।',
                      'This is the single global Support/Donate QR across the entire app. Normal users cannot see or edit these settings.',
                    ),
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppTheme.emerald.withValues(alpha: 0.4),
                        width: 1.5,
                      ),
                    ),
                    child: QrImageView(
                      data:
                          'upi://pay?pa=${Uri.encodeComponent(_upiCtrl.text.trim())}&pn=${Uri.encodeComponent(_payeeCtrl.text.trim())}&cu=INR',
                      size: 170,
                      backgroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _payeeCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: s.tr('प्राप्तकर्ता नाम', 'Payee Name'),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _upiCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: s.tr('Owner UPI ID', 'Owner UPI ID'),
                    hintText: 'yourname@ybl / yourname@okicici',
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.emerald,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _saveSupportQr,
                  icon: const Icon(Icons.qr_code_2_rounded),
                  label: Text(s.tr('Support QR सेव करें', 'Save Support QR')),
                ),
              ],
            ),
          ),

          // 2. Private Donation Feedback ("Ray") Inbox
          feedbacks.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.mark_chat_unread_outlined,
                            size: 52, color: Colors.grey.shade400),
                        const SizedBox(height: 10),
                        Text(
                          s.tr(
                            'अभी तक कोई Donation राय / सुझाव नहीं आया है।',
                            'No donation feedback ("Ray") received yet.',
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(14),
                  itemCount: feedbacks.length,
                  itemBuilder: (_, i) {
                    final fb = feedbacks[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: fb.isAnonymous
                              ? Colors.grey.shade200
                              : AppTheme.emerald.withValues(alpha: 0.14),
                          child: Icon(
                            fb.isAnonymous
                                ? Icons.visibility_off_rounded
                                : Icons.person_rounded,
                            color: fb.isAnonymous
                                ? Colors.grey.shade700
                                : AppTheme.emerald,
                          ),
                        ),
                        title: Text(
                          fb.isAnonymous
                              ? s.tr('गुमनाम (Anonymous)', 'Anonymous')
                              : '${fb.senderName ?? "User"} (${fb.senderHandle ?? ""})',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(fb.message,
                                  style: const TextStyle(fontSize: 13.5)),
                              const SizedBox(height: 4),
                              Text(
                                fb.createdAtIso.split('T').first,
                                style: TextStyle(
                                    fontSize: 11, color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline_rounded,
                              color: Colors.redAccent),
                          onPressed: () => s.deleteDonationFeedback(
                            fb.id,
                            ownerUnlocked: widget.ownerUnlocked,
                          ),
                        ),
                      ),
                    );
                  },
                ),

          // 3. Owner Profile Editor (Locked behind Owner Auth)
          SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: InkWell(
                    onTap: _pickOwnerPhoto,
                    borderRadius: BorderRadius.circular(50),
                    child: CircleAvatar(
                      radius: 44,
                      backgroundColor: AppTheme.emerald.withValues(alpha: 0.12),
                      backgroundImage: _ownerAvatarPath != null &&
                              File(_ownerAvatarPath!).existsSync()
                          ? FileImage(File(_ownerAvatarPath!))
                          : null,
                      child: _ownerAvatarPath == null ||
                              !File(_ownerAvatarPath!).existsSync()
                          ? const Icon(Icons.add_a_photo_rounded,
                              color: AppTheme.emerald, size: 30)
                          : null,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Center(
                  child: Text(
                    s.tr('Owner फ़ोटो बदलें', 'Change Owner Photo'),
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _ownerNameCtrl,
                  decoration:
                      InputDecoration(labelText: s.tr('Owner नाम', 'Owner Name')),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _ownerHandleCtrl,
                  decoration:
                      InputDecoration(labelText: s.tr('Handle', 'Handle')),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _ownerCityCtrl,
                  decoration:
                      InputDecoration(labelText: s.tr('शहर', 'City')),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _ownerBioCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Owner Bio'),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.emerald,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _saveOwnerProfile,
                  child: Text(s.tr('Owner प्रोफ़ाइल सेव करें', 'Save Owner Profile')),
                ),
              ],
            ),
          ),

          // 4. Change Owner App PIN
          SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.tr(
                    'बायोमेट्रिक (Fingerprint / Face Lock) विफल या अनुपलब्ध होने पर यही App PIN उपयोग होता है।',
                    'This App PIN is used as secure fallback when device biometric is unavailable or fails.',
                  ),
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _newPinCtrl,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 8,
                  decoration: InputDecoration(
                    labelText: s.tr('नया Owner PIN (4-8 अंक)',
                        'New Owner PIN (4-8 digits)'),
                    prefixIcon: const Icon(Icons.pin_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _confirmPinCtrl,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 8,
                  decoration: InputDecoration(
                    labelText: s.tr('नया PIN दोबारा डालें', 'Confirm New PIN'),
                    prefixIcon: const Icon(Icons.lock_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.emerald,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _updatePin,
                  icon: const Icon(Icons.shield_rounded),
                  label: Text(s.tr('PIN अपडेट करें', 'Update Owner PIN')),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
