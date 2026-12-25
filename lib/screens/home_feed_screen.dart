import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../models/app_models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/shubh_widgets.dart';

class HomeFeedScreen extends StatefulWidget {
  final AppState state;
  final VoidCallback onOpenChats;
  final VoidCallback onOpenCreate;
  final void Function(String? presetOccasion) onBookSeva;

  const HomeFeedScreen({
    super.key,
    required this.state,
    required this.onOpenChats,
    required this.onOpenCreate,
    required this.onBookSeva,
  });

  @override
  State<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends State<HomeFeedScreen> {
  String? _heartPopPostId;

  void _doubleTapLike(SevaPost post) {
    if (!widget.state.likedPostIds.contains(post.id)) {
      widget.state.toggleLikePost(post.id);
    }
    setState(() => _heartPopPostId = post.id);
    Future.delayed(const Duration(milliseconds: 650), () {
      if (mounted && _heartPopPostId == post.id) {
        setState(() => _heartPopPostId = null);
      }
    });
  }

  void _openStoryViewer(SevaStory story) {
    widget.state.markStoryViewed(story.id);
    showDialog(
      context: context,
      barrierColor: Colors.black,
      builder: (ctx) => _StoryViewerDialog(
        story: story,
        state: widget.state,
        onBook: () {
          Navigator.pop(ctx);
          widget.onBookSeva(null);
        },
      ),
    );
  }

  void _openCommentsSheet(SevaPost post) {
    final ctrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final current = widget.state.posts
              .firstWhere((p) => p.id == post.id, orElse: () => post);
          return Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              4,
              16,
              MediaQuery.of(ctx).viewInsets.bottom + 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.state.tr('टिप्पणियाँ (Comments)', 'Comments'),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const Divider(),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 240),
                  child: current.comments.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(widget.state.tr(
                            'अभी कोई कमेंट नहीं — पहला प्यार भरा कमेंट लिखें!',
                            'No comments yet — be the first to appreciate!',
                          )),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: current.comments.length,
                          itemBuilder: (_, i) => ListTile(
                            dense: true,
                            leading: const CircleAvatar(
                              radius: 15,
                              backgroundColor: AppTheme.emerald,
                              child: Icon(Icons.person,
                                  size: 16, color: Colors.white),
                            ),
                            title: Text(current.comments[i]),
                          ),
                        ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: ctrl,
                        decoration: InputDecoration(
                          hintText: widget.state.tr(
                            'प्यारा कमेंट लिखें...',
                            'Add a kind comment...',
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      style: IconButton.styleFrom(
                          backgroundColor: AppTheme.emerald),
                      onPressed: () {
                        if (ctrl.text.trim().isEmpty) return;
                        widget.state.addComment(post.id, ctrl.text);
                        ctrl.clear();
                        setModalState(() {});
                      },
                      icon: const Icon(Icons.send_rounded, color: Colors.white),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showAdInquiryDialog() {
    final s = widget.state;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.tr('Shubh Kariy पर विज्ञापन दें', 'Advertise on Shubh Kariy')),
        content: Text(s.tr(
          'कंपनियाँ, नर्सरी और ब्रांड हमारे Feed, Stories और Reels में "Sponsored" विज्ञापन चला सकते हैं। अपने ब्रांड को समाज सेवा से जुड़े हज़ारों लोगों तक पहुँचाएँ!\n\nप्रोफ़ाइल → Business / Sponsor Ads से आवेदन करें।',
          'Brands, nurseries, and CSR partners can run Sponsored ads inside Feed, Stories & Reels. Reach an engaged community passionate about kindness and green living!',
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.tr('बंद करें', 'Close')),
          ),
        ],
      ),
    );
  }

  void _showNotificationsSheet() {
    final s = widget.state;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.tr('गतिविधियाँ (Activity)', 'Activity & Alerts'),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppTheme.emerald,
                child: Icon(Icons.qr_code_2_rounded, color: Colors.white),
              ),
              title: Text(s.tr('नया दुकानदार QR प्राप्त हुआ',
                  'New Shopkeeper QR in Chat')),
              subtitle: Text('Aarav Sharma • ₹330 (Shanti Green Nursery)'),
              onTap: () {
                Navigator.pop(context);
                widget.onOpenChats();
              },
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppTheme.saffron,
                child: Icon(Icons.verified_rounded, color: Colors.black),
              ),
              title: Text(s.tr('डिजिटल शुभ कार्य प्रमाण पत्र तैयार है!',
                  'Your Shubh Kariy Certificate is ready!')),
              subtitle: Text('Papa Ji (Birthday) • 3 Neem Trees'),
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFF1E88E5),
                child: Icon(Icons.shield_rounded, color: Colors.white),
              ),
              title: Text(s.tr('AI सुरक्षा सक्रिय है', 'AI Chat Shield Active')),
              subtitle: Text(s.tr(
                  'फ़ोन नंबर व बाहरी लिंक अपने-आप ब्लॉक होते हैं।',
                  'Phone numbers and external links are auto-blocked.')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final unread = s.totalUnread;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 14,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: Image.asset('assets/images/shubh_logo.png',
                  width: 34, height: 34),
            ),
            const SizedBox(width: 8),
            const Text(
              'Shubh Kariy',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 21,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: s.tr('Support QR', 'Support QR'),
            onPressed: () => showSupportQrSheet(context, s),
            icon: const Icon(Icons.qr_code_2_rounded, color: AppTheme.emerald),
          ),
          IconButton(
            tooltip: s.tr('Activity', 'Activity'),
            onPressed: _showNotificationsSheet,
            icon: const Icon(Icons.favorite_border_rounded),
          ),
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                tooltip: s.tr('DM Chat', 'DM Chat'),
                onPressed: widget.onOpenChats,
                icon: const Icon(Icons.chat_bubble_outline_rounded),
              ),
              if (unread > 0)
                Positioned(
                  right: 7,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: AppTheme.coral,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$unread',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        children: [
          // Instagram-style Stories bar
          SizedBox(
            height: 108,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              itemCount: s.stories.length + 1,
              itemBuilder: (_, idx) {
                if (idx == 0) {
                  return GestureDetector(
                    onTap: widget.onOpenCreate,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Column(
                        children: [
                          Stack(
                            children: [
                              StoryRingAvatar(
                                assetPath: 'assets/images/shubh_emblem.png',
                                size: 64,
                                showRing: false,
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: AppTheme.emerald,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: Theme.of(context)
                                            .scaffoldBackgroundColor,
                                        width: 2),
                                  ),
                                  child: const Icon(Icons.add,
                                      size: 18, color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            s.tr('आपकी स्टोरी', 'Your Story'),
                            style: const TextStyle(fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                final st = s.stories[idx - 1];
                return GestureDetector(
                  onTap: () => _openStoryViewer(st),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Column(
                      children: [
                        StoryRingAvatar(
                          assetPath: st.imageAsset,
                          localPath: st.localImagePath,
                          size: 64,
                          isViewed: st.isViewed,
                        ),
                        const SizedBox(height: 5),
                        SizedBox(
                          width: 68,
                          child: Text(
                            st.userName,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Quick Occasion Booking Strip
          SizedBox(
            height: 44,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: kOccasions.length,
              itemBuilder: (_, i) {
                final occ = kOccasions[i];
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    backgroundColor: AppTheme.emerald.withValues(alpha: 0.08),
                    side: BorderSide(
                      color: AppTheme.emerald.withValues(alpha: 0.25),
                    ),
                    label: Text(
                      '${occ.emoji} ${occ.label(s.lang)}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: () =>
                        widget.onBookSeva('${occ.emoji} ${occ.label(s.lang)}'),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          const Divider(height: 1),

          // Feed posts (including Sponsored Ad card)
          ...s.posts.map((post) => _buildPostCard(post)),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildPostCard(SevaPost post) {
    final s = widget.state;
    final liked = s.likedPostIds.contains(post.id);
    final saved = s.savedPostIds.contains(post.id);
    final following = s.followedHandles.contains(post.authorHandle);
    final likeCount = post.likes + (liked ? 1 : 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Post header
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 8),
          child: Row(
            children: [
              StoryRingAvatar(
                assetPath: post.imageAsset,
                localPath: post.localImagePath,
                size: 40,
                showRing: !post.isSponsored,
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
                            post.authorName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (post.isVerified) ...[
                          const SizedBox(width: 4),
                          const VerifiedBadge(size: 14),
                        ],
                      ],
                    ),
                    Text(
                      post.location,
                      style: TextStyle(
                        fontSize: 11,
                        color: post.isSponsored
                            ? AppTheme.saffron
                            : Colors.grey.shade600,
                        fontWeight: post.isSponsored
                            ? FontWeight.w700
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              if (!post.isSponsored)
                TextButton(
                  onPressed: () => s.toggleFollow(post.authorHandle),
                  child: Text(
                    following
                        ? s.tr('Following', 'Following')
                        : s.tr('Follow', 'Follow'),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: following ? Colors.grey : AppTheme.emerald,
                    ),
                  ),
                ),
              PopupMenuButton<String>(
                onSelected: (val) {
                  if (val == 'report') {
                    s.reportItem(post.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(s.tr(
                          'पोस्ट रिपोर्ट की गई। हमारी सुरक्षा टीम जाँच करेगी।',
                          'Post reported. Our safety team will review it.',
                        )),
                      ),
                    );
                  } else if (val == 'book') {
                    widget.onBookSeva(post.occasion);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'book',
                    child: Text(s.tr('ऐसी ही सेवा बुक करें', 'Book Similar Seva')),
                  ),
                  PopupMenuItem(
                    value: 'report',
                    child: Text(s.tr('रिपोर्ट करें (Report)', 'Report Post')),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Media with double-tap like & GPS Live Stamp
        GestureDetector(
          onDoubleTap: () => _doubleTapLike(post),
          child: Stack(
            alignment: Alignment.center,
            children: [
              AspectRatio(
                aspectRatio: 4 / 3,
                child: buildSevaImage(
                  assetPath: post.imageAsset,
                  localPath: post.localImagePath,
                ),
              ),
              if (post.gpsStamp != null)
                Positioned(
                  left: 10,
                  bottom: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.gps_fixed_rounded,
                            size: 12, color: AppTheme.saffronWarm),
                        const SizedBox(width: 4),
                        Text(
                          post.gpsStamp!,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
              if (post.isSponsored)
                Positioned(
                  right: 10,
                  top: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'AD • SPONSORED',
                      style: TextStyle(
                        color: AppTheme.saffronWarm,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ),
              if (_heartPopPostId == post.id)
                const Icon(Icons.favorite_rounded,
                    color: Colors.white, size: 90),
            ],
          ),
        ),

        // Sponsored CTA Bar
        if (post.isSponsored)
          Container(
            width: double.infinity,
            color: AppTheme.emerald,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: InkWell(
              onTap: _showAdInquiryDialog,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      post.sponsorCta ?? 'Learn More',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios_rounded,
                      size: 14, color: Colors.white),
                ],
              ),
            ),
          ),

        // Action icons row
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Row(
            children: [
              IconButton(
                onPressed: () => s.toggleLikePost(post.id),
                icon: Icon(
                  liked
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: liked ? AppTheme.coral : null,
                  size: 26,
                ),
              ),
              IconButton(
                onPressed: () => _openCommentsSheet(post),
                icon: const Icon(Icons.mode_comment_outlined, size: 24),
              ),
              IconButton(
                onPressed: () {
                  SharePlus.instance.share(
                    ShareParams(
                      text:
                          '🌿 ${post.authorName} — ${post.occasion}\n${post.caption}\n(Shared via Shubh Kariy App)',
                    ),
                  );
                },
                icon: const Icon(Icons.send_outlined, size: 23),
              ),
              const Spacer(),
              if (!post.isSponsored)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.emerald,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: () => widget.onBookSeva(post.occasion),
                  icon: const Icon(Icons.volunteer_activism_rounded, size: 16),
                  label: Text(
                    s.tr('ऐसी सेवा बुक करें', 'Book This'),
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              IconButton(
                onPressed: () => s.toggleSavePost(post.id),
                icon: Icon(
                  saved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  size: 25,
                ),
              ),
            ],
          ),
        ),

        // Likes + Caption
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$likeCount ${s.tr('लाइक', 'likes')}',
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              const SizedBox(height: 4),
              RichText(
                text: TextSpan(
                  style: DefaultTextStyle.of(context)
                      .style
                      .copyWith(fontSize: 13.2, height: 1.38),
                  children: [
                    TextSpan(
                      text: '${post.authorHandle}  ',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    TextSpan(text: post.caption),
                  ],
                ),
              ),
              if (post.comments.isNotEmpty)
                GestureDetector(
                  onTap: () => _openCommentsSheet(post),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      s.tr(
                        'सभी ${post.comments.length} कमेंट देखें',
                        'View all ${post.comments.length} comments',
                      ),
                      style:
                          TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(top: 3, bottom: 12),
                child: Text(
                  post.timeAgo,
                  style: TextStyle(fontSize: 10.5, color: Colors.grey.shade500),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
      ],
    );
  }
}

class _StoryViewerDialog extends StatelessWidget {
  final SevaStory story;
  final AppState state;
  final VoidCallback onBook;

  const _StoryViewerDialog({
    required this.story,
    required this.state,
    required this.onBook,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            buildSevaImage(
              assetPath: story.imageAsset,
              localPath: story.localImagePath,
              fit: BoxFit.contain,
            ),
            Positioned(
              top: 10,
              left: 12,
              right: 12,
              child: Column(
                children: [
                  const LinearProgressIndicator(
                    value: 0.72,
                    minHeight: 3,
                    backgroundColor: Colors.white24,
                    color: AppTheme.saffronWarm,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      StoryRingAvatar(
                        assetPath: story.imageAsset,
                        localPath: story.localImagePath,
                        size: 38,
                        showRing: false,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${story.userName} • ${story.timeAgo}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              story.location,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 24,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      story.caption,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.emerald,
                      ),
                      onPressed: onBook,
                      icon: const Icon(Icons.park_rounded, size: 18),
                      label: Text(state.tr(
                          'ऐसा शुभ कार्य बुक करें', 'Book This Seva')),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
