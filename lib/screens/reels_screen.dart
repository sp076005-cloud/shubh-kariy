import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/shubh_widgets.dart';

class ReelsScreen extends StatefulWidget {
  final AppState state;
  final void Function(String? presetOccasion) onBookSeva;

  const ReelsScreen({
    super.key,
    required this.state,
    required this.onBookSeva,
  });

  @override
  State<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends State<ReelsScreen> {
  final PageController _pageCtrl = PageController();

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;

    return Scaffold(
      backgroundColor: Colors.black,
      body: PageView.builder(
        controller: _pageCtrl,
        scrollDirection: Axis.vertical,
        itemCount: s.reels.length,
        itemBuilder: (_, idx) {
          final reel = s.reels[idx];
          final liked = s.likedReelIds.contains(reel.id);
          final likeCount = reel.likes + (liked ? 1 : 0);

          return Stack(
            fit: StackFit.expand,
            children: [
              // Background media
              buildSevaImage(
                assetPath: reel.imageAsset,
                fit: BoxFit.cover,
              ),
              // Dark cinematic gradient overlay
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black54,
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black87,
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.0, 0.25, 0.55, 1.0],
                  ),
                ),
              ),
              // Top bar
              Positioned(
                top: MediaQuery.of(context).padding.top + 10,
                left: 16,
                right: 16,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Seva Reels',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (reel.isSponsored)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppTheme.saffron,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'AD',
                              style: TextStyle(
                                color: Colors.black,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    IconButton(
                      onPressed: () => showSupportQrSheet(context, s),
                      icon: const Icon(Icons.qr_code_2_rounded,
                          color: AppTheme.saffronWarm, size: 28),
                    ),
                  ],
                ),
              ),
              // Right action rail (Instagram style)
              Positioned(
                right: 12,
                bottom: 30,
                child: Column(
                  children: [
                    _railButton(
                      icon: liked
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: liked ? AppTheme.coral : Colors.white,
                      label: '$likeCount',
                      onTap: () => s.toggleLikeReel(reel.id),
                    ),
                    const SizedBox(height: 18),
                    _railButton(
                      icon: Icons.chat_bubble_outline_rounded,
                      label: '${reel.comments}',
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(s.tr(
                              'कमेंट्स जल्द ही लाइव जुड़ेंगे। अभी Feed में कमेंट कर सकते हैं!',
                              'Reel comments ready for backend sync. Try commenting on Home Feed!',
                            )),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                    _railButton(
                      icon: Icons.send_rounded,
                      label: s.tr('शेयर', 'Share'),
                      onTap: () {
                        SharePlus.instance.share(
                          ShareParams(
                            text:
                                '🎬 Shubh Kariy Reel by ${reel.creatorName}\n${reel.caption}\n📍 ${reel.location}',
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                    _railButton(
                      icon: Icons.flag_outlined,
                      label: s.tr('रिपोर्ट', 'Report'),
                      onTap: () {
                        s.reportItem(reel.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(s.tr(
                                'रील रिपोर्ट की गई।', 'Reel reported.')),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.asset('assets/images/shubh_emblem.png',
                            fit: BoxFit.cover),
                      ),
                    ),
                  ],
                ),
              ),
              // Bottom creator info + CTA
              Positioned(
                left: 16,
                right: 78,
                bottom: 28,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        StoryRingAvatar(
                          assetPath: reel.imageAsset,
                          size: 38,
                          showRing: true,
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            reel.handle,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 5),
                        const VerifiedBadge(size: 16),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      reel.caption,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.location_on_rounded,
                            size: 14, color: AppTheme.saffronWarm),
                        const SizedBox(width: 4),
                        Text(
                          reel.location,
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.music_note_rounded,
                            size: 14, color: Colors.white70),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            reel.audioName,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 11.5),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: reel.isSponsored
                            ? AppTheme.saffron
                            : AppTheme.emerald,
                        foregroundColor:
                            reel.isSponsored ? Colors.black : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        if (reel.isSponsored) {
                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Brand Reel Sponsorship'),
                              content: Text(s.tr(
                                'अपनी कंपनी का विज्ञापन Reels में दिखाने के लिए Profile → Sponsor / Business Ads से संपर्क करें।',
                                'Promote your eco-friendly or CSR brand in Shubh Kariy Reels via Profile → Sponsor / Business Ads.',
                              )),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: const Text('OK'),
                                ),
                              ],
                            ),
                          );
                        } else {
                          widget.onBookSeva(null);
                        }
                      },
                      icon: Icon(
                        reel.isSponsored
                            ? Icons.campaign_rounded
                            : Icons.volunteer_activism_rounded,
                        size: 18,
                      ),
                      label: Text(
                        reel.isSponsored
                            ? s.tr('विज्ञापन चलाएँ', 'Run Brand Ad')
                            : s.tr('ऐसी ही सेवा बुक करें', 'Book This Seva'),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _railButton({
    required IconData icon,
    Color color = Colors.white,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
