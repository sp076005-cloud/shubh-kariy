import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../models/app_models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';

Widget buildSevaImage({
  required String assetPath,
  String? localPath,
  BoxFit fit = BoxFit.cover,
  double? width,
  double? height,
}) {
  if (localPath != null && localPath.isNotEmpty) {
    final file = File(localPath);
    if (file.existsSync()) {
      return Image.file(file, fit: fit, width: width, height: height);
    }
  }
  return Image.asset(
    assetPath,
    fit: fit,
    width: width,
    height: height,
    errorBuilder: (_, _, _) => Container(
      width: width,
      height: height,
      color: AppTheme.emeraldDark,
      alignment: Alignment.center,
      child: const Icon(Icons.park_rounded, color: Colors.white54, size: 40),
    ),
  );
}

class VerifiedBadge extends StatelessWidget {
  final double size;
  const VerifiedBadge({super.key, this.size = 16});

  @override
  Widget build(BuildContext context) {
    return Icon(
      Icons.verified_rounded,
      color: AppTheme.emeraldLight,
      size: size,
    );
  }
}

class StoryRingAvatar extends StatelessWidget {
  final String assetPath;
  final String? localPath;
  final double size;
  final bool showRing;
  final bool isViewed;
  final bool showOnline;

  const StoryRingAvatar({
    super.key,
    required this.assetPath,
    this.localPath,
    this.size = 64,
    this.showRing = true,
    this.isViewed = false,
    this.showOnline = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = Theme.of(context).scaffoldBackgroundColor;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(2.8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: showRing
                  ? (isViewed
                      ? const LinearGradient(
                          colors: [Color(0xFFBDC7C2), Color(0xFFBDC7C2)],
                        )
                      : AppTheme.storyRingGradient)
                  : null,
            ),
            child: Container(
              padding: const EdgeInsets.all(2.2),
              decoration: BoxDecoration(shape: BoxShape.circle, color: bg),
              child: ClipOval(
                child: buildSevaImage(
                  assetPath: assetPath,
                  localPath: localPath,
                  width: size,
                  height: size,
                ),
              ),
            ),
          ),
          if (showOnline)
            Positioned(
              right: 2,
              bottom: 2,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: const Color(0xFF22C55E),
                  shape: BoxShape.circle,
                  border: Border.all(color: bg, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Voluntary App Support QR Sheet (also accessible from every DM chat box & onboarding)
void showSupportQrSheet(BuildContext context, AppState state) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _SupportQrSheetContent(state: state),
  );
}

class _SupportQrSheetContent extends StatefulWidget {
  final AppState state;
  const _SupportQrSheetContent({required this.state});

  @override
  State<_SupportQrSheetContent> createState() => _SupportQrSheetContentState();
}

class _SupportQrSheetContentState extends State<_SupportQrSheetContent> {
  int? _selectedAmount = 51;
  final List<int> _presets = [11, 21, 51, 101, 251];
  final _feedbackCtrl = TextEditingController();
  bool _isAnonymous = false;
  bool _feedbackSent = false;

  @override
  void dispose() {
    _feedbackCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendFeedback() async {
    final s = widget.state;
    final ok = await s.submitDonationFeedback(
      message: _feedbackCtrl.text,
      isAnonymous: _isAnonymous,
    );
    if (!mounted) return;
    if (ok) {
      _feedbackCtrl.clear();
      setState(() => _feedbackSent = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.tr(
            'आपकी राय सुरक्षित रूप से केवल Owner को भेज दी गई है!',
            'Your suggestion was sent privately to the App Owner!',
          )),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final upiData = _selectedAmount == null
        ? s.supportUpiUri
        : s.supportUpiUriWithAmount(_selectedAmount!);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset('assets/images/shubh_logo.png',
                      width: 36, height: 36),
                ),
                const SizedBox(width: 10),
                Text(
                  s.tr('Shubh Kariy को सहयोग करें', 'Support Shubh Kariy'),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              s.tr(
                'यह ऐप मुफ़्त सेवा नहीं — अपनी मर्ज़ी से ₹11 से लेकर जितना चाहें सहयोग कर सकते हैं। कोई ज़बरदस्ती नहीं है।',
                'This voluntary QR helps keep Shubh Kariy running safely. Contribute any amount you wish — completely optional.',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                    color: AppTheme.emerald.withValues(alpha: 0.35), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.emerald.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: QrImageView(
                data: upiData,
                version: QrVersions.auto,
                size: 190,
                backgroundColor: Colors.white,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: AppTheme.emeraldDark,
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: AppTheme.emeraldDark,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              s.supportPayeeName,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
            const SizedBox(height: 2),
            SelectableText(
              s.supportUpiId,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.emerald,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                ..._presets.map((amt) {
                  final active = _selectedAmount == amt;
                  return ChoiceChip(
                    label: Text('₹$amt'),
                    selected: active,
                    selectedColor: AppTheme.emerald,
                    labelStyle: TextStyle(
                      color: active ? Colors.white : null,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => setState(() => _selectedAmount = amt),
                  );
                }),
                ChoiceChip(
                  label: Text(s.tr('कोई भी राशि', 'Any Amount')),
                  selected: _selectedAmount == null,
                  selectedColor: AppTheme.saffron,
                  labelStyle: TextStyle(
                    color: _selectedAmount == null ? Colors.black : null,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => setState(() => _selectedAmount = null),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: s.supportUpiId));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(s.tr(
                            'UPI ID कॉपी हो गई! PhonePe / Paytm / BHIM में पेस्ट करें।',
                            'UPI ID copied! Open PhonePe / Paytm / BHIM to pay.',
                          )),
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: Text(s.tr('UPI ID कॉपी करें', 'Copy UPI ID')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.emerald,
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    label: Text(s.tr('ठीक है', 'Done')),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              s.tr(
                'PhonePe • Paytm • Navi • BHIM • Google Pay सभी UPI समर्थित',
                'Supports PhonePe • Paytm • Navi • BHIM • Google Pay & all UPI apps',
              ),
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
            const Divider(height: 24),
            // Optional Private Donation Feedback ("Ray") — Owner only
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.emerald.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppTheme.emerald.withValues(alpha: 0.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.rate_review_outlined,
                          size: 18, color: AppTheme.emerald),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          s.tr(
                            'अपनी राय / सुझाव भेजें (वैकल्पिक)',
                            'Apni ray / suggestion bhejein (optional)',
                          ),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _feedbackCtrl,
                    maxLength: DonationFeedback.maxLength,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: s.tr(
                        'ऐप बेहतर बनाने के लिए अपनी राय लिखें (सिर्फ़ Owner देखेंगे)...',
                        'Share feedback or suggestion (visible only to Owner)...',
                      ),
                      isDense: true,
                    ),
                  ),
                  CheckboxListTile(
                    value: _isAnonymous,
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: AppTheme.emerald,
                    onChanged: (v) =>
                        setState(() => _isAnonymous = v ?? false),
                    title: Text(
                      s.tr('गुमनाम (Anonymous) के रूप में भेजें',
                          'Send as Anonymous'),
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ),
                  if (_feedbackSent)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        s.tr(
                          '✓ आपकी राय सुरक्षित रूप से Owner को मिल गई है।',
                          '✓ Feedback saved privately for Owner.',
                        ),
                        style: const TextStyle(
                          color: AppTheme.emerald,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: _sendFeedback,
                    icon: const Icon(Icons.send_rounded, size: 16),
                    label: Text(
                      s.tr('राय भेजें (निजी)', 'Send Private Feedback'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact QR banner pinned inside EVERY DM chat box
class ChatSupportQrBanner extends StatelessWidget {
  final AppState state;
  const ChatSupportQrBanner({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? const Color(0xFF13261E) : const Color(0xFFF0F9F4),
      child: InkWell(
        onTap: () => showSupportQrSheet(context, state),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: AppTheme.emerald.withValues(alpha: 0.25),
              ),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.emerald.withValues(alpha: 0.4)),
                ),
                child: QrImageView(
                  data: state.supportUpiUri,
                  size: 34,
                  padding: EdgeInsets.zero,
                  backgroundColor: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.tr(
                        'Shubh Kariy Support QR (स्वैच्छिक)',
                        'Shubh Kariy Support QR (Optional)',
                      ),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.emerald,
                      ),
                    ),
                    Text(
                      state.tr(
                        'ऐप के लिए अपनी मर्ज़ी से कुछ भी सहयोग करें • बड़ा QR देखें',
                        'Support the app voluntarily with any amount • Tap to enlarge QR',
                      ),
                      style: TextStyle(
                        fontSize: 10.5,
                        color: isDark ? Colors.white70 : AppTheme.muted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  gradient: AppTheme.brandGradient,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  state.tr('QR खोलें', 'Open QR'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shareable Golden-Emerald Digital Shubh Kariy Certificate Card
class CertificateCard extends StatelessWidget {
  final CertificateItem cert;
  final AppState state;
  const CertificateCard({super.key, required this.cert, required this.state});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF062C1D), Color(0xFF0E6B47), Color(0xFF0B462F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.saffron, width: 2),
        boxShadow: [
          BoxShadow(
            color: AppTheme.emeraldDark.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset('assets/images/shubh_emblem.png',
                    width: 44, height: 44),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SHUBH KARIY',
                      style: TextStyle(
                        color: AppTheme.saffronWarm,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.8,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      'Official Seva Appreciation Certificate',
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.verified_rounded,
                  color: AppTheme.saffronWarm, size: 26),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              height: 150,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  buildSevaImage(
                    assetPath: cert.imageAsset,
                    localPath: cert.localImagePath,
                  ),
                  Positioned(
                    left: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.location_on,
                              size: 12, color: AppTheme.saffronWarm),
                          const SizedBox(width: 4),
                          Text(
                            '${cert.location} • ${cert.dateText}',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            cert.occasion,
            style: const TextStyle(
              color: AppTheme.saffronWarm,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            cert.dedicatedTo,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            cert.sevaDetails,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 12.5),
          ),
          const SizedBox(height: 10),
          Text(
            'Performed by ${cert.helperName}',
            style: const TextStyle(color: Colors.white60, fontSize: 11),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.saffron,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                SharePlus.instance.share(
                  ShareParams(
                    text:
                        '🌿 Shubh Kariy Seva Certificate 🌿\n'
                        '${cert.occasion} — ${cert.dedicatedTo}\n'
                        '✅ ${cert.sevaDetails}\n'
                        '📍 ${cert.location} | 📅 ${cert.dateText}\n'
                        '🙏 Verified via Shubh Kariy App',
                  ),
                );
              },
              icon: const Icon(Icons.share_rounded, size: 18),
              label: Text(
                state.tr('WhatsApp / Instagram पर शेयर करें',
                    'Share Certificate'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
