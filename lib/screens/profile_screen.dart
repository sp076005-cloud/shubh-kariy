import 'package:material_ui/material_ui.dart';

import '../models/app_models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/shubh_widgets.dart';

class ProfileScreen extends StatefulWidget {
  final AppState state;
  const ProfileScreen({super.key, required this.state});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  void _showEditProfileDialog() {
    final s = widget.state;
    final nameCtrl = TextEditingController(text: s.userName);
    final handleCtrl = TextEditingController(text: s.userHandle);
    final cityCtrl = TextEditingController(text: s.userCity);
    final bioCtrl = TextEditingController(text: s.userBio);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.tr('प्रोफ़ाइल संपादित करें', 'Edit Profile')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration:
                    InputDecoration(labelText: s.tr('नाम', 'Full Name')),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: handleCtrl,
                decoration:
                    InputDecoration(labelText: s.tr('यूज़रनेम', 'Handle')),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: cityCtrl,
                decoration:
                    InputDecoration(labelText: s.tr('शहर', 'City')),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: bioCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Bio'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.tr('रद्द करें', 'Cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.emerald),
            onPressed: () async {
              await s.updateProfile(
                name: nameCtrl.text,
                handle: handleCtrl.text,
                city: cityCtrl.text,
                bio: bioCtrl.text,
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(s.tr('सेव करें', 'Save')),
          ),
        ],
      ),
    );
  }

  void _showOwnerSupportQrEditor() {
    final s = widget.state;
    final upiCtrl = TextEditingController(text: s.supportUpiId);
    final nameCtrl = TextEditingController(text: s.supportPayeeName);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.tr(
          'ऐप Support QR सेटिंग (Owner)',
          'Edit App Support QR (Owner)',
        )),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              s.tr(
                'यहाँ अपनी असली UPI ID डालें — यह QR तुरंत हर चैट बॉक्स और Onboarding स्क्रीन पर अपडेट हो जाएगा!',
                'Enter your real UPI ID — the Support QR updates instantly across Onboarding and every DM chat box!',
              ),
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText: s.tr('प्राप्तकर्ता नाम', 'Payee Name'),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: upiCtrl,
              decoration: InputDecoration(
                labelText: s.tr('आपकी UPI ID', 'Your UPI ID'),
                hintText: 'yourname@ybl / yourname@paytm',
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
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              await s.updateSupportQr(
                upiId: upiCtrl.text,
                payeeName: nameCtrl.text,
              );
              if (ctx.mounted) {
                Navigator.pop(ctx);
              }
              messenger.showSnackBar(
                SnackBar(
                  content: Text(s.tr(
                    'App Support QR अपडेट हो गया!',
                    'App Support QR updated everywhere!',
                  )),
                ),
              );
            },
            child: Text(s.tr('अपडेट करें', 'Update QR')),
          ),
        ],
      ),
    );
  }

  void _showSponsorAdsSheet() {
    final s = widget.state;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.campaign_rounded,
                    color: AppTheme.saffron, size: 28),
                const SizedBox(width: 8),
                Text(
                  s.tr('Shubh Kariy Business & Ads',
                      'Sponsor & Run Company Ads'),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              s.tr(
                'हमारा ऐप Instagram जैसा डिज़ाइन किया गया है ताकि ब्रांड, नर्सरी, और CSR कंपनियाँ अपने Sponsored विज्ञापन यहाँ चला सकें:',
                'Built with Instagram-style ad placements so brands, nurseries & CSR companies can sponsor good deeds:',
              ),
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 12),
            _adTier('📰 Home Feed Sponsored Post', '₹499 / week (City reach)'),
            _adTier('🎬 Vertical Reels Full-Screen Ad',
                '₹999 / week (High engagement)'),
            _adTier('🌿 CSR Tree / Food Drive Partner',
                'Custom Package (Branded Certificates)'),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style:
                    FilledButton.styleFrom(backgroundColor: AppTheme.emerald),
                onPressed: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(s.tr(
                        'आपकी विज्ञापन रुचि दर्ज हो गई!',
                        'Ad inquiry saved! Ready for backend connection.',
                      )),
                    ),
                  );
                },
                child: Text(s.tr('विज्ञापन पार्टनर बनें', 'Become Ad Partner')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _adTier(String title, String price) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          dense: true,
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          trailing: Text(
            price,
            style: const TextStyle(
              color: AppTheme.emerald,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      );

  void _showSettingsSheet() {
    final s = widget.state;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.translate_rounded),
              title: Text(s.tr('भाषा बदलें (हिन्दी ↔ English)', 'Switch Language')),
              trailing: Text(
                s.lang == AppLang.hi ? 'हिन्दी' : 'English',
                style: const TextStyle(
                    fontWeight: FontWeight.bold, color: AppTheme.emerald),
              ),
              onTap: () {
                s.toggleLanguage();
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: Icon(s.darkMode
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded),
              title: Text(s.tr('डार्क / लाइट थीम', 'Dark / Light Mode')),
              trailing: Switch(
                value: s.darkMode,
                activeThumbColor: AppTheme.emerald,
                onChanged: (_) {
                  s.toggleDarkMode();
                  Navigator.pop(ctx);
                },
              ),
            ),
            ListTile(
              leading: const Icon(Icons.qr_code_2_rounded,
                  color: AppTheme.emerald),
              title: Text(s.tr(
                  'Support QR बदलें (Owner UPI ID)', 'Edit App Support QR')),
              onTap: () {
                Navigator.pop(ctx);
                _showOwnerSupportQrEditor();
              },
            ),
            ListTile(
              leading: const Icon(Icons.policy_rounded),
              title: Text(
                  s.tr('नियम, शर्तें और अस्वीकरण पढ़ें', 'View Rules & Terms')),
              onTap: () {
                Navigator.pop(ctx);
                s.reopenOnboarding();
              },
            ),
            if (s.aiStrikes > 0)
              ListTile(
                leading:
                    const Icon(Icons.shield_rounded, color: Colors.orange),
                title: Text('AI Warnings: ${s.aiStrikes} / 3'),
                trailing: TextButton(
                  onPressed: () {
                    s.resetStrikes();
                    Navigator.pop(ctx);
                  },
                  child: const Text('Reset (Demo)'),
                ),
              ),
            const Divider(),
            ListTile(
              leading:
                  const Icon(Icons.delete_forever_rounded, color: Colors.red),
              title: Text(
                s.tr('अकाउंट और डेटा डिलीट करें (Play Store)',
                    'Delete Account & Data'),
                style: const TextStyle(
                    color: Colors.red, fontWeight: FontWeight.w600),
              ),
              onTap: () {
                Navigator.pop(ctx);
                showDialog(
                  context: context,
                  builder: (dCtx) => AlertDialog(
                    title: Text(s.tr('अकाउंट डिलीट करें?', 'Delete Account?')),
                    content: Text(s.tr(
                      'आपका सारा लोकल डेटा, प्रोफ़ाइल और पोस्ट रीसेट हो जाएंगे।',
                      'This clears all your local profile, posts, and preferences.',
                    )),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dCtx),
                        child: Text(s.tr('रद्द करें', 'Cancel')),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                            backgroundColor: Colors.red),
                        onPressed: () {
                          Navigator.pop(dCtx);
                          s.deleteAccountAndReset();
                        },
                        child: Text(s.tr('डिलीट करें', 'Delete')),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final myPosts =
        s.posts.where((p) => p.authorHandle == s.userHandle).toList();
    final savedPosts =
        s.posts.where((p) => s.savedPostIds.contains(p.id)).toList();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Flexible(
              child: Text(
                s.userHandle,
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 5),
            const VerifiedBadge(size: 16),
          ],
        ),
        actions: [
          IconButton(
            tooltip: s.tr('Support QR', 'Support QR'),
            onPressed: () => showSupportQrSheet(context, s),
            icon: const Icon(Icons.qr_code_2_rounded, color: AppTheme.emerald),
          ),
          IconButton(
            tooltip: s.tr('Settings', 'Settings'),
            onPressed: _showSettingsSheet,
            icon: const Icon(Icons.menu_rounded),
          ),
        ],
      ),
      body: NestedScrollView(
        headerSliverBuilder: (_, _) => [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      StoryRingAvatar(
                        assetPath: 'assets/images/shubh_logo.png',
                        size: 84,
                        showRing: true,
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _stat('${myPosts.length + s.posts.length}',
                                s.tr('पोस्ट', 'Posts')),
                            _stat('${s.certificates.length}',
                                s.tr('प्रमाण पत्र', 'Seva')),
                            _stat('${s.followedHandles.length}',
                                s.tr('फ़ॉलोइंग', 'Following')),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    s.userName,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15.5),
                  ),
                  const SizedBox(height: 2),
                  Text(s.userBio, style: const TextStyle(fontSize: 13)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 14, color: AppTheme.emerald),
                      const SizedBox(width: 3),
                      Text(
                        s.userCity,
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // User / Helper Mode Switch
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.emerald.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          s.isHelperMode
                              ? Icons.handshake_rounded
                              : Icons.favorite_rounded,
                          color: AppTheme.emerald,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            s.isHelperMode
                                ? s.tr('मोड: हेल्पर (Seva Partner)',
                                    'Mode: Helper (Seva Partner)')
                                : s.tr('मोड: क्लाइंट (Seva Book)',
                                    'Mode: Client (Book Seva)'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                        Switch(
                          value: s.isHelperMode,
                          activeThumbColor: AppTheme.emerald,
                          onChanged: s.setHelperMode,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _showEditProfileDialog,
                          child: Text(s.tr('प्रोफ़ाइल बदलें', 'Edit Profile')),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.saffron,
                            foregroundColor: Colors.black,
                          ),
                          onPressed: _showSponsorAdsSheet,
                          icon: const Icon(Icons.campaign_rounded, size: 17),
                          label: Text(
                            s.tr('Ads / Sponsor', 'Sponsor Ads'),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _TabHeaderDelegate(
              TabBar(
                controller: _tabCtrl,
                indicatorColor: AppTheme.emerald,
                labelColor: AppTheme.emerald,
                tabs: const [
                  Tab(icon: Icon(Icons.grid_on_rounded)),
                  Tab(icon: Icon(Icons.workspace_premium_rounded)),
                  Tab(icon: Icon(Icons.bookmark_border_rounded)),
                ],
              ),
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabCtrl,
          children: [
            // Posts Grid
            GridView.builder(
              padding: const EdgeInsets.all(2),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 2,
                mainAxisSpacing: 2,
              ),
              itemCount: s.posts.length,
              itemBuilder: (_, i) => buildSevaImage(
                assetPath: s.posts[i].imageAsset,
                localPath: s.posts[i].localImagePath,
              ),
            ),
            // Digital Certificates Tab
            ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: s.certificates.length,
              itemBuilder: (_, i) => CertificateCard(
                cert: s.certificates[i],
                state: s,
              ),
            ),
            // Saved Posts Grid
            savedPosts.isEmpty
                ? Center(
                    child: Text(
                      s.tr(
                        'अभी कोई पोस्ट सेव नहीं की गई है।',
                        'No saved posts yet.',
                      ),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(2),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 2,
                      mainAxisSpacing: 2,
                    ),
                    itemCount: savedPosts.length,
                    itemBuilder: (_, i) => buildSevaImage(
                      assetPath: savedPosts[i].imageAsset,
                      localPath: savedPosts[i].localImagePath,
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String value, String label) => Column(
        children: [
          Text(value,
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      );
}

class _TabHeaderDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  _TabHeaderDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;
  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(covariant _TabHeaderDelegate oldDelegate) => false;
}
