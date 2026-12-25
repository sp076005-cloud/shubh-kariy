import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../models/app_models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/shubh_widgets.dart';

enum _SearchFilter { all, reels, helpers, locations, plants }

class SearchExploreScreen extends StatefulWidget {
  final AppState state;
  final VoidCallback onOpenChats;
  final VoidCallback onOpenReels;
  final void Function({
    String? occasion,
    String? location,
    String? helperId,
  }) onBookWithPreset;
  final void Function(ChatThread thread) onOpenThread;

  const SearchExploreScreen({
    super.key,
    required this.state,
    required this.onOpenChats,
    required this.onOpenReels,
    required this.onBookWithPreset,
    required this.onOpenThread,
  });

  @override
  State<SearchExploreScreen> createState() => _SearchExploreScreenState();
}

class _SearchExploreScreenState extends State<SearchExploreScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  _SearchFilter _filter = _SearchFilter.all;
  bool _fetchingGps = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchMyLiveLocation() async {
    final s = widget.state;
    setState(() => _fetchingGps = true);
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.tr(
              'कृपया फ़ोन की GPS लोकेशन चालू करें ताकि नज़दीकी हेल्पर व स्थान दिख सकें।',
              'Please enable phone GPS to sort nearest helpers & seva spots.',
            )),
          ),
        );
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.tr(
              'लोकेशन अनुमति नहीं मिली — आप शहर या एरिया का नाम सर्च कर सकते हैं।',
              'Location permission denied — try typing your city or area name.',
            )),
          ),
        );
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );
      final label =
          '${pos.latitude.toStringAsFixed(4)}° N, ${pos.longitude.toStringAsFixed(4)}° E';
      s.setUserLiveLocation(pos.latitude, pos.longitude, label);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.tr(
            '📍 लाइव लोकेशन मिल गई! नज़दीकी हेल्पर व स्थान ऊपर क्रमबद्ध हो गए।',
            '📍 Live GPS active! Helpers & seva spots sorted nearest first.',
          )),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.tr(
            'GPS सिग्नल नहीं मिला — शहर का नाम लिखकर सर्च करें।',
            'Could not get GPS fix — search by typing your city name.',
          )),
        ),
      );
    } finally {
      if (mounted) setState(() => _fetchingGps = false);
    }
  }

  List<HelperProfile> _filteredHelpers(AppState s) {
    final q = _query.toLowerCase();
    final list = s.helpers.where((h) {
      if (q.isEmpty) return true;
      return h.name.toLowerCase().contains(q) ||
          h.handle.toLowerCase().contains(q) ||
          h.city.toLowerCase().contains(q) ||
          h.area.toLowerCase().contains(q) ||
          h.specialty.toLowerCase().contains(q);
    }).toList();
    if (s.userLat != null && s.userLng != null) {
      list.sort((a, b) => s
          .distanceKmTo(a.lat, a.lng)
          .compareTo(s.distanceKmTo(b.lat, b.lng)));
    }
    return list;
  }

  List<SevaLocationSpot> _filteredLocations(AppState s) {
    final q = _query.toLowerCase();
    final list = s.sevaLocations.where((loc) {
      if (q.isEmpty) return true;
      return loc.name.toLowerCase().contains(q) ||
          loc.city.toLowerCase().contains(q) ||
          loc.area.toLowerCase().contains(q) ||
          loc.bestForHi.toLowerCase().contains(q) ||
          loc.bestForEn.toLowerCase().contains(q) ||
          categoryLabel(loc.category, s.lang).toLowerCase().contains(q);
    }).toList();
    if (s.userLat != null && s.userLng != null) {
      list.sort((a, b) => s
          .distanceKmTo(a.lat, a.lng)
          .compareTo(s.distanceKmTo(b.lat, b.lng)));
    }
    return list;
  }

  List<SevaReel> _filteredReels(AppState s) {
    final q = _query.toLowerCase();
    return s.reels.where((r) {
      if (q.isEmpty) return true;
      return r.creatorName.toLowerCase().contains(q) ||
          r.handle.toLowerCase().contains(q) ||
          r.caption.toLowerCase().contains(q) ||
          r.location.toLowerCase().contains(q) ||
          categoryLabel(r.category, s.lang).toLowerCase().contains(q);
    }).toList();
  }

  List<SevaPost> _filteredPosts(AppState s) {
    final q = _query.toLowerCase();
    return s.posts.where((p) {
      if (q.isEmpty) return true;
      return p.authorName.toLowerCase().contains(q) ||
          p.authorHandle.toLowerCase().contains(q) ||
          p.caption.toLowerCase().contains(q) ||
          p.location.toLowerCase().contains(q) ||
          p.occasion.toLowerCase().contains(q);
    }).toList();
  }

  List<PlantVariety> _filteredPlants(AppState s) {
    final q = _query.toLowerCase();
    return kPlantVarieties.where((v) {
      if (q.isEmpty) return true;
      return v.nameHi.toLowerCase().contains(q) ||
          v.nameEn.toLowerCase().contains(q) ||
          v.bestPlace.toLowerCase().contains(q);
    }).toList();
  }

  void _openHelperProfile(HelperProfile helper) {
    final s = widget.state;
    final workPosts = s.posts
        .where((p) =>
            p.authorHandle == helper.handle || p.category == _guessCategory(helper.specialty))
        .toList();
    final dist = s.distanceTextTo(helper.lat, helper.lng, helper.distanceKm);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final following = s.followedHandles.contains(helper.handle);
          return Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      StoryRingAvatar(
                        assetPath: helper.avatarAsset,
                        size: 74,
                        showRing: true,
                        showOnline: helper.online,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    helper.name,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const VerifiedBadge(size: 16),
                              ],
                            ),
                            Text(
                              helper.handle,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '📍 ${helper.area}, ${helper.city} ($dist)',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.emerald,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _miniStat('⭐ ${helper.rating}', s.tr('रेटिंग', 'Rating')),
                      _miniStat(
                          '${helper.completedSeva}', s.tr('सेवा पूर्ण', 'Seva Done')),
                      _miniStat(dist, s.tr('दूरी', 'Distance')),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.emerald.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '✨ ${s.tr("विशेषता", "Specialty")}: ${helper.specialty}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            s.toggleFollow(helper.handle);
                            setSheetState(() {});
                          },
                          icon: Icon(
                            following
                                ? Icons.check_rounded
                                : Icons.person_add_alt_1_rounded,
                            size: 18,
                          ),
                          label: Text(following
                              ? s.tr('Following', 'Following')
                              : s.tr('Follow करें', 'Follow')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.emerald,
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            widget.onBookWithPreset(
                              location: '${helper.area}, ${helper.city}',
                              helperId: helper.id,
                            );
                          },
                          icon: const Icon(Icons.chat_rounded, size: 18),
                          label: Text(
                            s.tr('बुक व चैट करें', 'Book & Chat'),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (workPosts.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      s.tr('किए गए कार्य / हुनर', 'Recent Seva Work'),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 13.5),
                    ),
                    const SizedBox(height: 8),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: workPosts.length.clamp(0, 6),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 4,
                        mainAxisSpacing: 4,
                      ),
                      itemBuilder: (_, i) => ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: buildSevaImage(
                          assetPath: workPosts[i].imageAsset,
                          localPath: workPosts[i].localImagePath,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openLocationSheet(SevaLocationSpot loc) {
    final s = widget.state;
    final helper = s.helpers.firstWhere(
      (h) => h.id == loc.nearestHelperId,
      orElse: () => s.helpers.first,
    );
    final dist = s.distanceTextTo(loc.lat, loc.lng, helper.distanceKm);

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                height: 160,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    buildSevaImage(assetPath: loc.imageAsset),
                    Positioned(
                      left: 10,
                      bottom: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'GPS ${loc.lat.toStringAsFixed(4)}° N, ${loc.lng.toStringAsFixed(4)}° E • $dist',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 10.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.location_on_rounded, color: AppTheme.emerald),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    loc.name,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${loc.area}, ${loc.city} • ${categoryLabel(loc.category, s.lang)}',
              style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 8),
            Text(loc.bestFor(s.lang), style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 10),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundImage: AssetImage(helper.avatarAsset),
              ),
              title: Text(
                '${s.tr("सबसे नज़दीकी हेल्पर", "Nearest Helper")}: ${helper.name}',
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 13),
              ),
              subtitle: Text('⭐ ${helper.rating} • ${helper.completedSeva} seva'),
              trailing: const Icon(Icons.verified_rounded,
                  color: AppTheme.emeraldLight, size: 18),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.emerald,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  widget.onBookWithPreset(
                    location: '${loc.name} (${loc.area})',
                    helperId: helper.id,
                  );
                },
                icon: const Icon(Icons.volunteer_activism_rounded, size: 18),
                label: Text(
                  s.tr('यहाँ शुभ कार्य बुक करें', 'Book Seva at This Location'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openExploreItemPreview({
    required String imageAsset,
    String? localPath,
    required String title,
    required String handle,
    required String location,
    required String caption,
    required int likes,
    required bool isReel,
  }) {
    final s = widget.state;
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                children: [
                  AspectRatio(
                    aspectRatio: isReel ? 4 / 5 : 4 / 3,
                    child: buildSevaImage(
                      assetPath: imageAsset,
                      localPath: localPath,
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                      ),
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ),
                  if (isReel)
                    Positioned(
                      top: 12,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.play_arrow_rounded,
                                color: AppTheme.saffronWarm, size: 16),
                            SizedBox(width: 2),
                            Text('REEL',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '$title ($handle)',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Icon(Icons.favorite_rounded,
                            color: AppTheme.coral, size: 16),
                        const SizedBox(width: 4),
                        Text('$likes',
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 12)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '📍 $location',
                      style: const TextStyle(
                          color: AppTheme.saffronWarm, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      caption,
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 12.5),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        if (isReel) ...[
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white38),
                              ),
                              onPressed: () {
                                Navigator.pop(ctx);
                                widget.onOpenReels();
                              },
                              icon: const Icon(Icons.movie_rounded, size: 16),
                              label: Text(s.tr('Reels में देखें', 'Watch Reels')),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.emerald,
                            ),
                            onPressed: () {
                              Navigator.pop(ctx);
                              widget.onBookWithPreset(location: location);
                            },
                            icon: const Icon(Icons.park_rounded, size: 16),
                            label: Text(s.tr('ऐसी सेवा बुक करें', 'Book This')),
                          ),
                        ),
                      ],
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

  SevaCategory _guessCategory(String spec) {
    final s = spec.toLowerCase();
    if (s.contains('food')) return SevaCategory.food;
    if (s.contains('animal')) return SevaCategory.animal;
    if (s.contains('clean')) return SevaCategory.clean;
    return SevaCategory.tree;
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final unread = s.totalUnread;
    final isTyping = _query.trim().isNotEmpty;

    final helpers = _filteredHelpers(s);
    final locs = _filteredLocations(s);
    final reels = _filteredReels(s);
    final posts = _filteredPosts(s);
    final plants = _filteredPlants(s);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: TextField(
          controller: _searchCtrl,
          onChanged: (v) => setState(() => _query = v.trim()),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: s.tr(
              'सर्च करें: हेल्पर, शहर, लोकेशन, रील्स, पौधे...',
              'Search helpers, city, location, reels, trees...',
            ),
            hintStyle: const TextStyle(fontSize: 13),
            prefixIcon: const Icon(Icons.search_rounded, size: 22),
            suffixIcon: _query.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() => _query = '');
                    },
                  )
                : null,
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
        ),
        actions: [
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
        ],
      ),
      body: ListView(
        children: [
          // Live GPS Location Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
            child: InkWell(
              onTap: _fetchingGps ? null : _fetchMyLiveLocation,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: s.userLiveGpsLabel != null
                      ? AppTheme.emerald.withValues(alpha: 0.12)
                      : AppTheme.saffron.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: s.userLiveGpsLabel != null
                        ? AppTheme.emerald.withValues(alpha: 0.4)
                        : AppTheme.saffron.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  children: [
                    _fetchingGps
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            s.userLiveGpsLabel != null
                                ? Icons.gps_fixed_rounded
                                : Icons.my_location_rounded,
                            size: 20,
                            color: s.userLiveGpsLabel != null
                                ? AppTheme.emerald
                                : Colors.orange.shade800,
                          ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.userLiveGpsLabel != null
                                ? s.tr('लाइव लोकेशन सक्रिय है',
                                    'Live GPS Location Active')
                                : s.tr('अपनी लाइव लोकेशन चालू करें (GPS)',
                                    'Tap to use your Live GPS Location'),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5,
                            ),
                          ),
                          Text(
                            s.userLiveGpsLabel ??
                                s.tr(
                                  'नज़दीकी हेल्पर और शुभ कार्य स्थान दूरी के साथ देखें',
                                  'Find nearest helpers & seva spots sorted by km',
                                ),
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      s.userLiveGpsLabel != null
                          ? s.tr('अपडेट', 'Refresh')
                          : s.tr('चालू करें', 'Detect'),
                      style: const TextStyle(
                        color: AppTheme.emerald,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Filter Chips
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              children: [
                _filterChip(_SearchFilter.all, s.tr('सभी', 'All')),
                _filterChip(_SearchFilter.reels, s.tr('🎬 रील्स', '🎬 Reels')),
                _filterChip(
                    _SearchFilter.helpers, s.tr('👥 हेल्पर', '👥 Helpers')),
                _filterChip(_SearchFilter.locations,
                    s.tr('📍 पास के स्थान', '📍 Nearby Spots')),
                _filterChip(
                    _SearchFilter.plants, s.tr('🌱 पौधे रेट', '🌱 Tree Rates')),
              ],
            ),
          ),

          // DEFAULT INSTAGRAM EXPLORE MODE (Reels mosaic + Nearby helpers strip!)
          if (!isTyping && _filter == _SearchFilter.all) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    s.tr('पास के भरोसेमंद हेल्पर (प्रोफ़ाइल देखें)',
                        'Nearby Verified Helpers'),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  TextButton(
                    onPressed: () =>
                        setState(() => _filter = _SearchFilter.helpers),
                    child: Text(
                      s.tr('सभी देखें', 'See All'),
                      style: const TextStyle(
                          fontSize: 12, color: AppTheme.emerald),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 128,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                itemCount: helpers.length,
                itemBuilder: (_, i) {
                  final h = helpers[i];
                  final dist = s.distanceTextTo(h.lat, h.lng, h.distanceKm);
                  return GestureDetector(
                    onTap: () => _openHelperProfile(h),
                    child: Container(
                      width: 88,
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      child: Column(
                        children: [
                          StoryRingAvatar(
                            assetPath: h.avatarAsset,
                            size: 64,
                            showRing: true,
                            showOnline: h.online,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            h.name.split(' ').first,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                          Text(
                            '${h.city} • $dist',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 10, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
              child: Text(
                s.tr('🎬 एक्सप्लोर रील्स और लोगों का काम / हुनर',
                    '🎬 Explore Reels & Community Work'),
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
            _buildExploreGrid(s, reels, posts),

            Padding(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 8),
              child: Text(
                s.tr('📍 शुभ कार्य के लोकप्रिय स्थान',
                    '📍 Popular Seva Locations'),
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
            ...locs.take(4).map((l) => _locationCard(s, l)),
            const SizedBox(height: 24),
          ] else ...[
            // SEARCH RESULTS / FILTERED VIEW
            if (_filter == _SearchFilter.all || _filter == _SearchFilter.helpers) ...[
              _sectionTitle(s.tr('👥 हेल्पर प्रोफ़ाइल', '👥 Helpers'), helpers.length),
              if (helpers.isEmpty)
                _emptyRow(s.tr('कोई हेल्पर नहीं मिला।', 'No matching helpers.'))
              else
                ...helpers.map((h) => _helperCard(s, h)),
            ],
            if (_filter == _SearchFilter.all ||
                _filter == _SearchFilter.locations) ...[
              _sectionTitle(
                  s.tr('📍 पास के शुभ कार्य स्थान', '📍 Seva Locations'),
                  locs.length),
              if (locs.isEmpty)
                _emptyRow(s.tr('कोई स्थान नहीं मिला।', 'No matching locations.'))
              else
                ...locs.map((l) => _locationCard(s, l)),
            ],
            if (_filter == _SearchFilter.all || _filter == _SearchFilter.reels) ...[
              _sectionTitle(s.tr('🎬 रील्स और काम', '🎬 Reels & Work'),
                  reels.length + (_filter == _SearchFilter.all ? posts.length : 0)),
              if (reels.isEmpty && posts.isEmpty)
                _emptyRow(s.tr('कोई रील या पोस्ट नहीं मिली।', 'No matching reels.'))
              else
                _buildExploreGrid(
                  s,
                  reels,
                  _filter == _SearchFilter.reels ? const [] : posts,
                ),
            ],
            if (_filter == _SearchFilter.all ||
                _filter == _SearchFilter.plants) ...[
              _sectionTitle(
                  s.tr('🌱 पौधों की Variety व मार्केट रेट', '🌱 Tree Varieties'),
                  plants.length),
              ...plants.map((v) => Card(
                    margin:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: ListTile(
                      leading: Icon(v.icon, color: AppTheme.emerald),
                      title: Text(v.name(s.lang),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(v.bestPlace,
                          style: const TextStyle(fontSize: 11.5)),
                      trailing: Text(
                        v.priceRange,
                        style: const TextStyle(
                          color: AppTheme.emerald,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      onTap: () => widget.onBookWithPreset(),
                    ),
                  )),
            ],
            const SizedBox(height: 28),
          ],
        ],
      ),
    );
  }

  Widget _filterChip(_SearchFilter f, String label) {
    final active = _filter == f;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        selected: active,
        selectedColor: AppTheme.emerald,
        labelStyle: TextStyle(
          color: active ? Colors.white : null,
          fontWeight: FontWeight.w600,
        ),
        onSelected: (_) => setState(() => _filter = f),
      ),
    );
  }

  Widget _sectionTitle(String title, int count) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
        child: Row(
          children: [
            Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(width: 6),
            Text('($count)',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
          ],
        ),
      );

  Widget _emptyRow(String text) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Text(text, style: TextStyle(color: Colors.grey.shade600)),
      );

  Widget _helperCard(AppState s, HelperProfile h) {
    final dist = s.distanceTextTo(h.lat, h.lng, h.distanceKm);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: ListTile(
        onTap: () => _openHelperProfile(h),
        leading: StoryRingAvatar(
          assetPath: h.avatarAsset,
          size: 50,
          showRing: true,
          showOnline: h.online,
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                h.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            const VerifiedBadge(size: 14),
          ],
        ),
        subtitle: Text(
          '${h.specialty}\n📍 ${h.city} • $dist • ⭐ ${h.rating} (${h.completedSeva})',
          style: const TextStyle(fontSize: 11.5),
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }

  Widget _locationCard(AppState s, SevaLocationSpot loc) {
    final dist = s.distanceTextTo(loc.lat, loc.lng, 'Nearby');
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: ListTile(
        onTap: () => _openLocationSheet(loc),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 56,
            height: 56,
            child: buildSevaImage(assetPath: loc.imageAsset),
          ),
        ),
        title: Text(
          loc.name,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
        ),
        subtitle: Text(
          '${loc.area}, ${loc.city}\n${categoryLabel(loc.category, s.lang)} • $dist',
          style: const TextStyle(fontSize: 11.5),
        ),
        isThreeLine: true,
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppTheme.emerald.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            dist,
            style: const TextStyle(
              color: AppTheme.emerald,
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
          ),
        ),
      ),
    );
  }

  /// Instagram-style 3-column Reels & Seva Work Explore Mosaic
  Widget _buildExploreGrid(
    AppState s,
    List<SevaReel> reels,
    List<SevaPost> posts,
  ) {
    final tiles = <_ExploreTileData>[
      ...reels.map((r) => _ExploreTileData(
            imageAsset: r.imageAsset,
            title: r.creatorName,
            handle: r.handle,
            location: r.location,
            caption: r.caption,
            likes: r.likes,
            isReel: true,
            isSponsored: r.isSponsored,
          )),
      ...posts.map((p) => _ExploreTileData(
            imageAsset: p.imageAsset,
            localPath: p.localImagePath,
            title: p.authorName,
            handle: p.authorHandle,
            location: p.location,
            caption: p.caption,
            likes: p.likes,
            isReel: false,
            isSponsored: p.isSponsored,
          )),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 2),
      itemCount: tiles.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 2.5,
        mainAxisSpacing: 2.5,
        childAspectRatio: 0.86,
      ),
      itemBuilder: (_, i) {
        final t = tiles[i];
        return GestureDetector(
          onTap: () => _openExploreItemPreview(
            imageAsset: t.imageAsset,
            localPath: t.localPath,
            title: t.title,
            handle: t.handle,
            location: t.location,
            caption: t.caption,
            likes: t.likes,
            isReel: t.isReel,
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              buildSevaImage(
                assetPath: t.imageAsset,
                localPath: t.localPath,
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.transparent, Colors.black54],
                    begin: Alignment.center,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
              Positioned(
                top: 6,
                right: 6,
                child: t.isReel
                    ? const Icon(Icons.movie_rounded,
                        color: Colors.white, size: 19)
                    : const Icon(Icons.photo_library_outlined,
                        color: Colors.white70, size: 16),
              ),
              if (t.isSponsored)
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.saffron,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'AD',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 8.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: 6,
                right: 6,
                bottom: 5,
                child: Row(
                  children: [
                    Icon(
                      t.isReel
                          ? Icons.play_arrow_rounded
                          : Icons.favorite_rounded,
                      color: Colors.white,
                      size: 13,
                    ),
                    const SizedBox(width: 2),
                    Expanded(
                      child: Text(
                        '${t.likes}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _miniStat(String value, String label) => Column(
        children: [
          Text(value,
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          Text(label,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
        ],
      );
}

class _ExploreTileData {
  final String imageAsset;
  final String? localPath;
  final String title;
  final String handle;
  final String location;
  final String caption;
  final int likes;
  final bool isReel;
  final bool isSponsored;

  const _ExploreTileData({
    required this.imageAsset,
    this.localPath,
    required this.title,
    required this.handle,
    required this.location,
    required this.caption,
    required this.likes,
    required this.isReel,
    required this.isSponsored,
  });
}
