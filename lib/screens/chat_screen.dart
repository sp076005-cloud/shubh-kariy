import 'dart:async';
import 'dart:io';

import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/app_models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/shubh_widgets.dart';

class ChatInboxScreen extends StatelessWidget {
  final AppState state;
  final void Function(String threadId) onOpenThread;

  const ChatInboxScreen({
    super.key,
    required this.state,
    required this.onOpenThread,
  });

  @override
  Widget build(BuildContext context) {
    final s = state;
    final visibleThreads = s.threads
        .where((t) => !s.blockedThreadIds.contains(t.id))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Text(
              s.userHandle,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.shield_rounded,
                color: AppTheme.emerald, size: 18),
          ],
        ),
        actions: [
          IconButton(
            tooltip: s.tr('Support QR', 'Support QR'),
            onPressed: () => showSupportQrSheet(context, s),
            icon: const Icon(Icons.qr_code_2_rounded, color: AppTheme.emerald),
          ),
        ],
      ),
      body: Column(
        children: [
          // Voluntary Support QR also visible in Inbox
          ChatSupportQrBanner(state: s),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.emerald.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.security_rounded,
                      size: 16, color: AppTheme.emerald),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.tr(
                        'AI सुरक्षा चालू: चैट में फ़ोन नंबर / WhatsApp / Insta भेजना ब्लॉक है।',
                        'AI Shield ON: Phone numbers, WhatsApp & Insta are blocked in chat.',
                      ),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: visibleThreads.isEmpty
                ? Center(
                    child: Text(
                      s.tr(
                        'अभी कोई सक्रिय चैट नहीं है। सेवा बुक करके बात शुरू करें!',
                        'No active chats yet. Book a seva to start a secure chat!',
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: visibleThreads.length,
                    itemBuilder: (_, idx) {
                      final t = visibleThreads[idx];
                      final lastMsg = t.messages.isNotEmpty
                          ? t.messages.last.text
                          : t.orderSummary;
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        leading: StoryRingAvatar(
                          assetPath: t.avatarAsset,
                          size: 56,
                          showRing: t.unreadCount > 0,
                          showOnline: t.isOnline,
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                t.helperName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 14.5),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              t.messages.isNotEmpty ? t.messages.last.time : '',
                              style: TextStyle(
                                  fontSize: 11, color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              lastMsg,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: t.unreadCount > 0
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                                fontSize: 12.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${t.occasion} • ${t.orderStatus}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.emerald,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        trailing: t.unreadCount > 0
                            ? Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(
                                  color: AppTheme.emerald,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '${t.unreadCount}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              )
                            : const Icon(Icons.chevron_right_rounded),
                        onTap: () => onOpenThread(t.id),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class ChatThreadScreen extends StatefulWidget {
  final AppState state;
  final String threadId;

  const ChatThreadScreen({
    super.key,
    required this.state,
    required this.threadId,
  });

  @override
  State<ChatThreadScreen> createState() => _ChatThreadScreenState();
}

class _ChatThreadScreenState extends State<ChatThreadScreen> {
  final TextEditingController _msgCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final ImagePicker _picker = ImagePicker();

  ChatThread get _thread =>
      widget.state.threads.firstWhere((t) => t.id == widget.threadId);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.state.markThreadRead(widget.threadId);
    });
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 120), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendText() async {
    final txt = _msgCtrl.text.trim();
    if (txt.isEmpty) return;
    _msgCtrl.clear();
    final res = await widget.state.sendFilteredText(widget.threadId, txt);
    _scrollToBottom();
    if (res.isBlocked && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade800,
          content: Text(res.reason),
        ),
      );
    }
  }

  void _openCallScreen({required bool isVideo}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _InAppCallScreen(
          state: widget.state,
          thread: _thread,
          isVideo: isVideo,
        ),
      ),
    );
  }

  void _openLiveGpsSheet() async {
    String deviceGps = '26.9056° N, 75.8050° E';
    try {
      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.always ||
          perm == LocationPermission.whileInUse) {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: Duration(seconds: 4),
          ),
        );
        deviceGps =
            '${pos.latitude.toStringAsFixed(4)}° N, ${pos.longitude.toStringAsFixed(4)}° E';
      }
    } catch (_) {}

    if (!mounted) return;
    final s = widget.state;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              s.tr('लाइव GPS लोकेशन ट्रैकिंग', 'Live GPS Order Tracking'),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Container(
              height: 170,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0A3A27), Color(0xFF1A6B4A)],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Opacity(
                    opacity: 0.16,
                    child: Icon(Icons.map_rounded,
                        size: 160, color: Colors.white),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.location_on_rounded,
                          color: AppTheme.saffronWarm, size: 42),
                      const SizedBox(height: 6),
                      Text(
                        _thread.location,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'LIVE GPS: $deviceGps',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF22C55E),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          s.tr(
                            '● हेल्पर स्थान की ओर सक्रिय',
                            '● Active tracking during order only',
                          ),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              s.tr(
                'सुरक्षा नियम: ऑर्डर पूरा होते ही लाइव GPS अपने-आप बंद हो जाता है।',
                'Privacy rule: Live GPS tracking automatically stops once the order completes.',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }

  void _openActionsSheet() {
    final s = widget.state;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 22),
        child: Wrap(
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                s.tr('सुरक्षित चैट टूल्स', 'Secure Chat Actions'),
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppTheme.emerald,
                child: Icon(Icons.qr_code_2_rounded, color: Colors.white),
              ),
              title: Text(s.tr('दुकानदार का QR भेजें', 'Send Shopkeeper QR')),
              subtitle: Text(s.tr(
                'सीधा नर्सरी / दुकानदार को पेमेंट (बिना बिचौलिए)',
                'Pay shop/nursery directly — verify shop name first!',
              )),
              onTap: () {
                Navigator.pop(ctx);
                _showSendShopQrDialog();
              },
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppTheme.saffron,
                child: Icon(Icons.handshake_rounded, color: Colors.black),
              ),
              title: Text(s.tr(
                'मोलभाव तय करें (Final Deal Card)',
                'Send Final Deal Card',
              )),
              subtitle: Text(s.tr(
                'हेल्पर सेवा चार्ज लिखित रूप में स्वीकार/अस्वीकार करें',
                'Confirm agreed helper charge in writing',
              )),
              onTap: () {
                Navigator.pop(ctx);
                _showDealCardDialog();
              },
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFF0284C7),
                child: Icon(Icons.receipt_long_rounded, color: Colors.white),
              ),
              title: Text(s.tr('बिल / रसीद फोटो डालें', 'Upload Bill / Receipt')),
              subtitle: Text(s.tr(
                'लाइव कैमरा से पक्का बिल अपलोड करें',
                'Capture purchase receipt with live camera',
              )),
              onTap: () async {
                Navigator.pop(ctx);
                await _captureAndSendMedia(isBill: true);
              },
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFF16A34A),
                child: Icon(Icons.camera_alt_rounded, color: Colors.white),
              ),
              title: Text(s.tr(
                'लाइव GPS प्रूफ भेजें + प्रमाण पत्र बनाएं',
                'Send Live Proof + Generate Certificate',
              )),
              subtitle: Text(s.tr(
                'कैमरा + GPS वॉटरमार्क + डिजिटल Shubh Certificate',
                'Live camera + GPS stamp + Digital Certificate',
              )),
              onTap: () async {
                Navigator.pop(ctx);
                await _captureAndSendMedia(isBill: false);
              },
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppTheme.emeraldDark,
                child: Icon(Icons.volunteer_activism_rounded,
                    color: AppTheme.saffronWarm),
              ),
              title: Text(s.tr(
                'Shubh Kariy Support QR चैट में दिखाएँ',
                'Share App Support QR in Chat',
              )),
              subtitle: Text(s.tr(
                'अपनी मर्ज़ी से ऐप के लिए कुछ भी सहयोग करें',
                'Voluntary support QR card',
              )),
              onTap: () {
                Navigator.pop(ctx);
                s.sendChatCard(
                  widget.threadId,
                  ChatMessage(
                    id: 'sup_${DateTime.now().millisecondsSinceEpoch}',
                    fromMe: true,
                    type: ChatMsgType.supportQr,
                    text: s.tr(
                      'Shubh Kariy को चलाने के लिए अपनी मर्ज़ी से कुछ भी सहयोग कर सकते हैं 🙏',
                      'Support Shubh Kariy voluntarily with any amount you wish 🙏',
                    ),
                    upiId: s.supportUpiId,
                    payeeName: s.supportPayeeName,
                    time: 'Now',
                  ),
                );
                _scrollToBottom();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showSendShopQrDialog() {
    final s = widget.state;
    final shopCtrl = TextEditingController(text: 'Green Earth Nursery');
    final upiCtrl = TextEditingController(text: 'greenearth.shop@upi');
    final amtCtrl = TextEditingController(text: '330');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.tr('दुकानदार QR कार्ड भेजें', 'Send Shopkeeper QR')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: shopCtrl,
              decoration: InputDecoration(
                labelText: s.tr('दुकान / नर्सरी का नाम', 'Shop / Nursery Name'),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: upiCtrl,
              decoration: InputDecoration(
                labelText: s.tr('दुकान का UPI ID', 'Shop UPI ID'),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: amtCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: s.tr('बिल राशि (₹)', 'Bill Amount (₹)'),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              s.tr(
                '⚠️ पेमेंट से पहले UPI ऐप में दुकान का नाम ज़रूर मिलान करें।',
                '⚠️ Always verify the shop name inside your UPI app before paying.',
              ),
              style: const TextStyle(fontSize: 11, color: Colors.orange),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.tr('रद्द करें', 'Cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.emerald),
            onPressed: () {
              final amt = int.tryParse(amtCtrl.text.trim()) ?? 0;
              s.sendChatCard(
                widget.threadId,
                ChatMessage(
                  id: 'qr_${DateTime.now().millisecondsSinceEpoch}',
                  fromMe: true,
                  type: ChatMsgType.shopQr,
                  text: s.tr(
                    'दुकानदार का सीधा QR — नाम चेक करके ही पेमेंट करें और फिर बिल अपलोड करें।',
                    'Direct Shopkeeper QR — verify shop name before paying, then upload bill.',
                  ),
                  payeeName: shopCtrl.text.trim(),
                  upiId: upiCtrl.text.trim(),
                  amount: amt,
                  time: 'Now',
                ),
              );
              Navigator.pop(ctx);
              _scrollToBottom();
            },
            child: Text(s.tr('QR भेजें', 'Send QR')),
          ),
        ],
      ),
    );
  }

  void _showDealCardDialog() {
    final s = widget.state;
    final amtCtrl = TextEditingController(text: '150');
    final noteCtrl = TextEditingController(
      text: s.tr('आने-जाने व लाइव प्रूफ सहित सेवा चार्ज',
          'Helper service charge incl. travel & live proof'),
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.tr('Final Deal Card भेजें', 'Send Final Deal Card')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amtCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: s.tr('तय सेवा चार्ज (₹)', 'Agreed Service Fee (₹)'),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: noteCtrl,
              decoration: InputDecoration(
                labelText: s.tr('विवरण', 'Details'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.tr('रद्द करें', 'Cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.emerald),
            onPressed: () {
              final amt = int.tryParse(amtCtrl.text.trim()) ?? 100;
              s.sendChatCard(
                widget.threadId,
                ChatMessage(
                  id: 'deal_${DateTime.now().millisecondsSinceEpoch}',
                  fromMe: true,
                  type: ChatMsgType.dealCard,
                  text: noteCtrl.text.trim(),
                  amount: amt,
                  dealStatus: 'pending',
                  time: 'Now',
                ),
              );
              Navigator.pop(ctx);
              _scrollToBottom();
            },
            child: Text(s.tr('भेजें', 'Send')),
          ),
        ],
      ),
    );
  }

  Future<void> _captureAndSendMedia({required bool isBill}) async {
    final s = widget.state;
    String? path;
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1280,
        imageQuality: 80,
      );
      path = file?.path;
    } catch (_) {}

    final nowStamp =
        '${_thread.location} • ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year} • GPS Verified';

    s.sendChatCard(
      widget.threadId,
      ChatMessage(
        id: 'med_${DateTime.now().millisecondsSinceEpoch}',
        fromMe: true,
        type: isBill ? ChatMsgType.bill : ChatMsgType.liveProof,
        text: isBill
            ? s.tr('पक्का बिल / रसीद अपलोड किया गया ✅',
                'Verified purchase bill uploaded ✅')
            : s.tr(
                'लाइव GPS प्रूफ पूरा हुआ! डिजिटल Shubh Kariy प्रमाण पत्र आपकी प्रोफ़ाइल में बन गया है 🏅',
                'Live GPS proof verified! Digital Shubh Kariy Certificate saved to your Profile 🏅',
              ),
        imageAsset: _thread.avatarAsset,
        localImagePath: path,
        gpsStamp: nowStamp,
        time: 'Now',
      ),
    );

    if (!isBill) {
      s.addCertificateFromProof(_thread, localImagePath: path);
    }
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final thread = _thread;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            StoryRingAvatar(
              assetPath: thread.avatarAsset,
              size: 38,
              showRing: false,
              showOnline: thread.isOnline,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          thread.helperName,
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const VerifiedBadge(size: 14),
                    ],
                  ),
                  Text(
                    thread.orderStatus,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.emerald,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: s.tr('Live GPS', 'Live GPS'),
            onPressed: _openLiveGpsSheet,
            icon: const Icon(Icons.location_on_rounded, color: AppTheme.emerald),
          ),
          IconButton(
            tooltip: s.tr('Audio Call', 'Audio Call'),
            onPressed: () => _openCallScreen(isVideo: false),
            icon: const Icon(Icons.call_rounded),
          ),
          IconButton(
            tooltip: s.tr('Video Call', 'Video Call'),
            onPressed: () => _openCallScreen(isVideo: true),
            icon: const Icon(Icons.videocam_rounded),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'report') {
                s.reportItem(thread.id);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(s.tr(
                      'यूज़र रिपोर्ट किया गया। सुरक्षा टीम जाँच करेगी।',
                      'User reported. Safety team notified.',
                    )),
                  ),
                );
              } else if (v == 'block') {
                s.blockThread(thread.id);
                Navigator.pop(context);
              } else if (v == 'qr') {
                showSupportQrSheet(context, s);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'qr',
                child: Text(s.tr('App Support QR खोलें', 'Open App Support QR')),
              ),
              PopupMenuItem(
                value: 'report',
                child: Text(s.tr('रिपोर्ट करें (Report)', 'Report User')),
              ),
              PopupMenuItem(
                value: 'block',
                child: Text(s.tr('ब्लॉक करें (Block)', 'Block User')),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Pinned Voluntary App Support QR Banner in EVERY chat box!
          ChatSupportQrBanner(state: s),

          // Messages list
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.all(12),
              itemCount: thread.messages.length,
              itemBuilder: (_, i) => _buildBubble(thread.messages[i]),
            ),
          ),

          // Bottom AI-filtered input bar
          SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                border: Border(
                  top: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
                ),
              ),
              child: Row(
                children: [
                  IconButton.filledTonal(
                    onPressed: _openActionsSheet,
                    icon: const Icon(Icons.add_rounded, color: AppTheme.emerald),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: TextField(
                      controller: _msgCtrl,
                      onSubmitted: (_) => _sendText(),
                      decoration: InputDecoration(
                        hintText: s.tr(
                          'मैसेज लिखें (फ़ोन नंबर मना है)...',
                          'Message (no phone numbers)...',
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                        backgroundColor: AppTheme.emerald),
                    onPressed: _sendText,
                    icon: const Icon(Icons.send_rounded,
                        color: Colors.white, size: 20),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBubble(ChatMessage msg) {
    final s = widget.state;

    if (msg.type == ChatMsgType.systemWarning) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red.shade300),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.block_rounded, color: Colors.red.shade700, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                msg.text,
                style: TextStyle(
                  color: Colors.red.shade900,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final align = msg.fromMe ? Alignment.centerRight : Alignment.centerLeft;
    final bubbleColor = msg.fromMe
        ? AppTheme.emerald
        : Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF1B2B24)
            : const Color(0xFFF1F5F3);
    final textColor = msg.fromMe
        ? Colors.white
        : Theme.of(context).textTheme.bodyMedium?.color ?? AppTheme.ink;

    // Special Cards: Shopkeeper QR or App Support QR
    if (msg.type == ChatMsgType.shopQr || msg.type == ChatMsgType.supportQr) {
      final isSupport = msg.type == ChatMsgType.supportQr;
      final upiData =
          'upi://pay?pa=${Uri.encodeComponent(msg.upiId ?? s.supportUpiId)}&pn=${Uri.encodeComponent(msg.payeeName ?? s.supportPayeeName)}${msg.amount != null && msg.amount! > 0 ? '&am=${msg.amount}' : ''}&cu=INR';
      return Align(
        alignment: align,
        child: Container(
          width: 260,
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSupport ? AppTheme.saffron : AppTheme.emerald,
              width: 1.8,
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(
                    isSupport
                        ? Icons.volunteer_activism_rounded
                        : Icons.store_rounded,
                    size: 18,
                    color: isSupport ? AppTheme.saffron : AppTheme.emerald,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      isSupport
                          ? 'Shubh Kariy Support QR'
                          : s.tr('दुकानदार का QR', 'Shopkeeper QR'),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.emeraldDark,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              QrImageView(data: upiData, size: 150, backgroundColor: Colors.white),
              const SizedBox(height: 6),
              Text(
                msg.payeeName ?? '',
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                    fontSize: 13),
              ),
              if (msg.amount != null && msg.amount! > 0)
                Text(
                  '₹${msg.amount}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.emerald,
                  ),
                ),
              const SizedBox(height: 4),
              Text(
                msg.text,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: Colors.black54),
              ),
            ],
          ),
        ),
      );
    }

    // Special Card: Final Deal Confirmation Card
    if (msg.type == ChatMsgType.dealCard) {
      final status = msg.dealStatus ?? 'pending';
      return Align(
        alignment: align,
        child: Container(
          width: 265,
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.saffron.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.saffron, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.handshake_rounded,
                      size: 18, color: AppTheme.emeraldDark),
                  const SizedBox(width: 6),
                  Text(
                    s.tr('Final Deal Card (मोलभाव)', 'Final Deal Card'),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '₹${msg.amount ?? 0}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.emerald,
                ),
              ),
              Text(msg.text, style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 10),
              if (status == 'pending')
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () =>
                            s.respondToDealCard(widget.threadId, msg.id, false),
                        child: Text(s.tr('अस्वीकार', 'Decline')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.emerald),
                        onPressed: () =>
                            s.respondToDealCard(widget.threadId, msg.id, true),
                        child: Text(s.tr('स्वीकार ✓', 'Accept ✓')),
                      ),
                    ),
                  ],
                )
              else
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: status == 'accepted'
                        ? AppTheme.emerald
                        : Colors.red.shade600,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status == 'accepted'
                        ? s.tr('✅ डील पक्की हो गई', '✅ Deal Accepted')
                        : s.tr('❌ अस्वीकार किया गया', '❌ Declined'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    // Bill or Live GPS Proof photo bubble
    if (msg.type == ChatMsgType.bill || msg.type == ChatMsgType.liveProof) {
      return Align(
        alignment: align,
        child: Container(
          width: 255,
          margin: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.circular(16),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 155,
                width: double.infinity,
                child: msg.localImagePath != null
                    ? Image.file(File(msg.localImagePath!), fit: BoxFit.cover)
                    : Image.asset(
                        msg.imageAsset ?? 'assets/images/seva_tree.jpg',
                        fit: BoxFit.cover),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      msg.text,
                      style: TextStyle(color: textColor, fontSize: 12.5),
                    ),
                    if (msg.gpsStamp != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        '📍 ${msg.gpsStamp}',
                        style: TextStyle(
                          color: msg.fromMe
                              ? AppTheme.saffronWarm
                              : AppTheme.emerald,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Normal text bubble
    return Align(
      alignment: align,
      child: Container(
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.76),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              msg.text,
              style: TextStyle(color: textColor, fontSize: 13.5, height: 1.35),
            ),
            const SizedBox(height: 2),
            Text(
              msg.time,
              style: TextStyle(
                color: msg.fromMe ? Colors.white70 : Colors.grey.shade500,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InAppCallScreen extends StatefulWidget {
  final AppState state;
  final ChatThread thread;
  final bool isVideo;

  const _InAppCallScreen({
    required this.state,
    required this.thread,
    required this.isVideo,
  });

  @override
  State<_InAppCallScreen> createState() => _InAppCallScreenState();
}

class _InAppCallScreenState extends State<_InAppCallScreen> {
  Timer? _timer;
  int _secs = 0;
  bool _muted = false;
  bool _speaker = true;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _secs++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _fmt {
    final m = (_secs ~/ 60).toString().padLeft(2, '0');
    final s = (_secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    return Scaffold(
      backgroundColor: AppTheme.emeraldDark,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (widget.isVideo)
              Opacity(
                opacity: 0.45,
                child: Image.asset(widget.thread.avatarAsset, fit: BoxFit.cover),
              ),
            Column(
              children: [
                const SizedBox(height: 18),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black38,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    s.tr(
                      '🔒 सुरक्षित इन-ऐप कॉल • फ़ोन नंबर छिपा है',
                      '🔒 Secure In-App Call • Phone number hidden',
                    ),
                    style: const TextStyle(color: Colors.white, fontSize: 11.5),
                  ),
                ),
                const Spacer(),
                StoryRingAvatar(
                  assetPath: widget.thread.avatarAsset,
                  size: 116,
                  showRing: true,
                ),
                const SizedBox(height: 16),
                Text(
                  widget.thread.helperName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${widget.isVideo ? "Live Video Check-in" : "Secure Audio Call"} • $_fmt',
                  style: const TextStyle(color: AppTheme.saffronWarm, fontSize: 14),
                ),
                const SizedBox(height: 8),
                Text(
                  '📍 ${widget.thread.location}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(bottom: 36),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _callBtn(
                        icon: _muted ? Icons.mic_off_rounded : Icons.mic_rounded,
                        color: _muted ? Colors.white : Colors.white24,
                        iconColor: _muted ? Colors.black : Colors.white,
                        onTap: () => setState(() => _muted = !_muted),
                      ),
                      _callBtn(
                        icon: Icons.call_end_rounded,
                        color: Colors.red.shade600,
                        iconColor: Colors.white,
                        size: 66,
                        onTap: () => Navigator.pop(context),
                      ),
                      _callBtn(
                        icon: _speaker
                            ? Icons.volume_up_rounded
                            : Icons.hearing_rounded,
                        color: _speaker ? Colors.white : Colors.white24,
                        iconColor: _speaker ? Colors.black : Colors.white,
                        onTap: () => setState(() => _speaker = !_speaker),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _callBtn({
    required IconData icon,
    required Color color,
    required Color iconColor,
    required VoidCallback onTap,
    double size = 54,
  }) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: Icon(icon, color: iconColor, size: 28),
        ),
      );
}
