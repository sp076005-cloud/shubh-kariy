import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../services/app_state.dart';
import '../theme/app_theme.dart';

/// Mandatory Pre-App Rules, Safety Guidelines, Voluntary Support QR Notice & Terms
class OnboardingScreen extends StatefulWidget {
  final AppState state;
  const OnboardingScreen({super.key, required this.state});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;
  bool _accepted = false;

  void _skipToTerms() {
    _controller.animateToPage(
      3,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final isLast = _page == 3;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF062A1B), Color(0xFF0B462E), Color(0xFF093120)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Top bar: Language Switch + Skip
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.saffronWarm,
                        backgroundColor: Colors.white.withValues(alpha: 0.08),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                      ),
                      onPressed: s.toggleLanguage,
                      icon: const Icon(Icons.translate_rounded, size: 16),
                      label: Text(
                        s.lang.name == 'hi' ? 'English' : 'हिन्दी',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    if (!isLast)
                      TextButton(
                        onPressed: _skipToTerms,
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white70,
                        ),
                        child: Text(
                          s.tr('स्किप करें →', 'Skip →'),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                  ],
                ),
              ),

              // Pages
              Expanded(
                child: PageView(
                  controller: _controller,
                  onPageChanged: (idx) => setState(() => _page = idx),
                  children: [
                    _buildWelcomePage(s),
                    _buildDirectQrRulesPage(s),
                    _buildSafetyRulesPage(s),
                    _buildSupportQrAndTermsPage(s),
                  ],
                ),
              ),

              // Indicator + CTA
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(4, (i) {
                        final active = i == _page;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          height: 7,
                          width: active ? 26 : 7,
                          decoration: BoxDecoration(
                            color: active
                                ? AppTheme.saffronWarm
                                : Colors.white.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isLast && !_accepted
                              ? Colors.white24
                              : AppTheme.saffron,
                          foregroundColor:
                              isLast && !_accepted ? Colors.white60 : Colors.black,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: () {
                          if (!isLast) {
                            _controller.nextPage(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOutCubic,
                            );
                          } else {
                            if (!_accepted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(s.tr(
                                    'कृपया पहले नियम व शर्तें स्वीकार (✓) करें।',
                                    'Please accept the Rules & Terms checkbox first.',
                                  )),
                                ),
                              );
                              return;
                            }
                            s.completeOnboarding();
                          }
                        },
                        child: Text(
                          isLast
                              ? s.tr('नियम स्वीकार करें और ऐप शुरू करें',
                                  'Accept Rules & Start App')
                              : s.tr('आगे बढ़ें', 'Next'),
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.bold,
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
    );
  }

  Widget _buildWelcomePage(AppState s) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: AppTheme.saffronWarm, width: 2),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.saffron.withValues(alpha: 0.25),
                  blurRadius: 28,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: Image.asset(
                'assets/images/shubh_logo.png',
                width: 170,
                height: 170,
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(height: 28),
          Text(
            s.tr('Shubh Kariy में आपका स्वागत है', 'Welcome to Shubh Kariy'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            s.tr(
              'जन्मदिन, सालगिरह, पुण्यतिथि या किसी भी खुशी के मौके पर दुनिया में कहीं से भी भरोसेमंद लोगों से पेड़-पौधे, गरीब भोजन, पशु सेवा व सफाई जैसे नेक कार्य करवाएं — लाइव GPS प्रूफ, चैट और रील्स के साथ!',
              'Celebrate birthdays, anniversaries, memorials, or any joy by getting trees planted, meals shared, animals fed, or cleanups done anywhere — with live GPS proof, Instagram-style reels, stories & secure DM chat!',
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14.5,
              color: Colors.white70,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              _chip(s.tr('🌳 पौधरोपण (Variety रेट)', '🌳 Tree Planting')),
              _chip(s.tr('🍱 गरीब भोजन सेवा', '🍱 Food Seva')),
              _chip(s.tr('🐄 पशु-पक्षी सेवा', '🐄 Animal Care')),
              _chip(s.tr('🎬 रील्स व स्टोरी', '🎬 Reels & Stories')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDirectQrRulesPage(AppState s) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
      child: Column(
        children: [
          const Icon(Icons.qr_code_scanner_rounded,
              size: 62, color: AppTheme.saffronWarm),
          const SizedBox(height: 12),
          Text(
            s.tr('सीधा QR पेमेंट और मोलभाव नियम',
                'Direct QR Payment & Fair Deal Rules'),
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 21, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 18),
          _ruleCard(
            Icons.store_rounded,
            s.tr('1. दुकानदार को सीधा QR पेमेंट',
                '1. Pay Shopkeeper Directly via QR'),
            s.tr(
              'पौधे, खाना या सामग्री का QR फोटो हेल्पर चैट में भेजेगा। पेमेंट से पहले UPI ऐप में दुकान/नर्सरी का नाम ज़रूर देखें। किसी व्यक्ति के निजी QR पर सामग्री का पैसा न भेजें।',
              'Helper shares the shopkeeper/nursery QR photo in chat. Always verify the shop name inside your UPI app before paying.',
            ),
          ),
          _ruleCard(
            Icons.receipt_long_rounded,
            s.tr('2. पक्का बिल और लाइव GPS प्रूफ ज़रूरी',
                '2. Mandatory Bill & Live GPS Proof'),
            s.tr(
              'सामान खरीदने के बाद बिल की फोटो और लाइव कैमरा + GPS वॉटरमार्क प्रूफ चैट में डालना आवश्यक है।',
              'Uploading the purchase bill and live camera proof stamped with GPS location & timestamp is mandatory.',
            ),
          ),
          _ruleCard(
            Icons.handshake_rounded,
            s.tr('3. आपसी मोलभाव (Final Deal Card)',
                '3. Direct Negotiation (Final Deal Card)'),
            s.tr(
              'हेल्पर का सेवा चार्ज आप दोनों चैट/कॉल में तय करें और Final Deal Card स्वीकार करें। हेल्पर को पैसा काम पूरा होने और प्रूफ देखने के बाद ही QR से दें।',
              'Client & helper agree on the service fee directly in chat/call using the Final Deal Card. Pay helper via QR only after verified completion.',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSafetyRulesPage(AppState s) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
      child: Column(
        children: [
          const Icon(Icons.shield_rounded,
              size: 62, color: AppTheme.saffronWarm),
          const SizedBox(height: 12),
          Text(
            s.tr('AI सुरक्षा व सख्त नियम', 'AI Safety & Community Rules'),
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 21, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 18),
          _ruleCard(
            Icons.block_rounded,
            s.tr('फ़ोन नंबर / WhatsApp / Insta पूरी तरह ब्लॉक',
                'Zero Phone Numbers / WhatsApp / Insta'),
            s.tr(
              'चैट में फ़ोन नंबर (अंकों या शब्दों में), ईमेल, Instagram या WhatsApp आईडी डालने पर AI उसे तुरंत ब्लॉक कर देगा। 3 चेतावनी पर अकाउंट निलंबित हो सकता है।',
              'Our AI blocker automatically stops phone numbers (digits or words), emails, WhatsApp, and Instagram IDs in chat. 3 strikes lead to suspension.',
            ),
          ),
          _ruleCard(
            Icons.video_call_rounded,
            s.tr('ऐप के अंदर ही चैट, ऑडियो व वीडियो कॉल',
                'In-App Chat, Audio & Video Call Only'),
            s.tr(
              'सभी बातचीत और लाइव चेक-इन केवल एक्टिव ऑर्डर के दौरान इसी ऐप के अंदर होगी। इससे क्लाइंट और हेल्पर दोनों सुरक्षित रहते हैं।',
              'All conversations and calls remain inside the app during active orders to keep both clients and helpers protected.',
            ),
          ),
          _ruleCard(
            Icons.flag_rounded,
            s.tr('Report, Block और प्राइवेसी',
                'Report, Block & Account Deletion'),
            s.tr(
              'किसी भी गलत व्यवहार पर तुरंत Report/Block बटन दबाएं। प्रोफाइल से आप कभी भी अपना डेटा/अकाउंट डिलीट कर सकते हैं (Play Store नियम)।',
              'Use Report/Block immediately for misuse. You can delete your account & data anytime from Profile (Play Store compliant).',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSupportQrAndTermsPage(AppState s) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
      child: Column(
        children: [
          Text(
            s.tr('ऐप सहयोग QR व अंतिम नियम',
                'Voluntary Support QR & Final Terms'),
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 21, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 8),
          Text(
            s.tr(
              'पारदर्शिता के लिए ऐप शुरू होने से पहले ही बता दें: हर चैट बॉक्स में नीचे दिखाया गया Shubh Kariy Support QR मौजूद रहेगा। जो भी ऐप के लिए कुछ देना चाहे, अपनी मर्ज़ी से दे सकता है।',
              'For full transparency: every DM chat box includes this Shubh Kariy Support QR. Anyone who wishes to support the app can contribute any voluntary amount.',
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 13, color: Colors.white70, height: 1.45),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.saffronWarm, width: 2),
            ),
            child: Column(
              children: [
                QrImageView(
                  data: s.supportUpiUri,
                  size: 150,
                  backgroundColor: Colors.white,
                ),
                const SizedBox(height: 6),
                Text(
                  s.supportPayeeName,
                  style: const TextStyle(
                    color: AppTheme.emeraldDark,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                Text(
                  s.supportUpiId,
                  style: const TextStyle(color: AppTheme.muted, fontSize: 11),
                ),
                const SizedBox(height: 4),
                Text(
                  s.tr('स्वैच्छिक सहयोग (कोई ज़बरदस्ती नहीं)',
                      'Voluntary Support Only (100% Optional)'),
                  style: const TextStyle(
                    color: AppTheme.emerald,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white24),
            ),
            child: Text(
              s.tr(
                'अस्वीकरण: Shubh Kariy केवल क्लाइंट और हेल्पर को जोड़ने वाला सुरक्षित प्लेटफ़ॉर्म है। सेवा चार्ज व सामान की खरीद का निर्णय/QR भुगतान सीधे यूज़र और हेल्पर/दुकानदार के बीच होता है। ऐप या निर्माता किसी बाहरी लेन-देन, गलत आचरण या नकद लेन-देन के लिए ज़िम्मेदार नहीं होंगे।',
                'Disclaimer: Shubh Kariy connects clients and helpers securely. Prices, shopkeeper QR payments, and service deals are strictly between users, helpers, and shops. The platform is not liable for direct external transactions or disputes outside verified in-app guidelines.',
              ),
              style: const TextStyle(
                  fontSize: 11.5, color: Colors.white70, height: 1.4),
            ),
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: () => setState(() => _accepted = !_accepted),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: _accepted
                    ? AppTheme.emerald.withValues(alpha: 0.45)
                    : Colors.white.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _accepted ? AppTheme.saffronWarm : Colors.white30,
                ),
              ),
              child: Row(
                children: [
                  Checkbox(
                    value: _accepted,
                    activeColor: AppTheme.saffron,
                    checkColor: Colors.black,
                    onChanged: (v) => setState(() => _accepted = v ?? false),
                  ),
                  Expanded(
                    child: Text(
                      s.tr(
                        'मैंने सभी नियम, AI सुरक्षा शर्तें, अस्वीकरण और स्वैच्छिक Support QR नीति पढ़ व समझ ली है।',
                        'I have read and accept all Rules, AI Safety Guidelines, Disclaimer & Voluntary Support QR policy.',
                      ),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white24),
        ),
        child: Text(
          label,
          style: const TextStyle(
              color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
        ),
      );

  Widget _ruleCard(IconData icon, String title, String body) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: AppTheme.saffron.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppTheme.saffronWarm, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12.2,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}
