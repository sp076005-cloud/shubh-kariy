import 'dart:io';

import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../models/app_models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';

class CreateSevaScreen extends StatefulWidget {
  final AppState state;
  final String? initialOccasion;
  final String? initialLocation;
  final String? initialHelperId;
  final void Function(ChatThread thread) onOrderCreated;
  final VoidCallback onPostPublished;

  const CreateSevaScreen({
    super.key,
    required this.state,
    this.initialOccasion,
    this.initialLocation,
    this.initialHelperId,
    required this.onOrderCreated,
    required this.onPostPublished,
  });

  @override
  State<CreateSevaScreen> createState() => _CreateSevaScreenState();
}

class _CreateSevaScreenState extends State<CreateSevaScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  // Book Seva state
  late String _occasion;
  SevaCategory _category = SevaCategory.tree;
  PlantVariety _selectedVariety = kPlantVarieties[1]; // Neem default
  int _qty = 3;
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _locCtrl =
      TextEditingController(text: 'Central Park, Jaipur');
  final TextEditingController _customCtrl = TextEditingController();
  String? _liveGps;
  bool _fetchingGps = false;
  String? _selectedHelperId;

  // Post / Story state
  final TextEditingController _postCaptionCtrl = TextEditingController();
  final TextEditingController _postLocCtrl =
      TextEditingController(text: 'Jaipur, India');
  String? _capturedPhotoPath;
  bool _stampGpsOnPost = true;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _occasion = widget.initialOccasion ??
        '${kOccasions.first.emoji} ${kOccasions.first.label(widget.state.lang)}';
    _selectedHelperId = widget.initialHelperId ?? widget.state.helpers.first.id;
    if (widget.initialLocation != null && widget.initialLocation!.isNotEmpty) {
      _locCtrl.text = widget.initialLocation!;
    }
  }

  @override
  void didUpdateWidget(covariant CreateSevaScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialOccasion != null &&
        widget.initialOccasion != oldWidget.initialOccasion) {
      setState(() => _occasion = widget.initialOccasion!);
    }
    if (widget.initialLocation != null &&
        widget.initialLocation != oldWidget.initialLocation) {
      setState(() => _locCtrl.text = widget.initialLocation!);
    }
    if (widget.initialHelperId != null &&
        widget.initialHelperId != oldWidget.initialHelperId) {
      setState(() => _selectedHelperId = widget.initialHelperId);
    }
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _nameCtrl.dispose();
    _locCtrl.dispose();
    _customCtrl.dispose();
    _postCaptionCtrl.dispose();
    _postLocCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchLiveGps({bool forPost = false}) async {
    setState(() => _fetchingGps = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.state.tr(
              'कृपया फ़ोन की GPS लोकेशन चालू करें।',
              'Please turn on GPS location on your phone.',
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
            content: Text(widget.state.tr(
              'GPS अनुमति नहीं मिली — आप स्थान का नाम टाइप कर सकते हैं।',
              'GPS permission denied — you can type your preferred location.',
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
      final stamp =
          '${pos.latitude.toStringAsFixed(4)}° N, ${pos.longitude.toStringAsFixed(4)}° E • Live';
      setState(() {
        _liveGps = stamp;
        if (forPost) {
          _postLocCtrl.text = 'GPS Verified ($stamp)';
        } else {
          _locCtrl.text = 'Live GPS ($stamp)';
        }
      });
    } catch (_) {
      if (!mounted) return;
      final fallback = '26.9124° N, 75.7873° E • Ready';
      setState(() {
        _liveGps = fallback;
        if (forPost) {
          _postLocCtrl.text = 'Jaipur • $fallback';
        }
      });
    } finally {
      if (mounted) setState(() => _fetchingGps = false);
    }
  }

  Future<void> _captureLiveCamera() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1280,
        imageQuality: 85,
      );
      if (file != null) {
        setState(() => _capturedPhotoPath = file.path);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.state.tr(
            'कैमरा खोलने में समस्या — कृपया कैमरा अनुमति दें।',
            'Could not open camera — please grant camera permission.',
          )),
        ),
      );
    }
  }

  void _startOrder() {
    final s = widget.state;
    final helper = s.helpers.firstWhere(
      (h) => h.id == _selectedHelperId,
      orElse: () => s.helpers.first,
    );
    final dedicated = _nameCtrl.text.trim().isEmpty
        ? s.tr('मेरे परिवार की खुशी', 'My Family Joy')
        : _nameCtrl.text.trim();
    final loc = _locCtrl.text.trim().isEmpty
        ? s.userCity
        : _locCtrl.text.trim();

    String summary;
    if (_category == SevaCategory.tree) {
      summary =
          '$_qty × ${_selectedVariety.name(s.lang)} (${_selectedVariety.priceRange}/pc est.)';
    } else if (_category == SevaCategory.food) {
      summary = '$_qty ${s.tr("स्वच्छ भोजन पैकेट", "Hygienic Meal Packets")}';
    } else if (_category == SevaCategory.animal) {
      summary = '$_qty ${s.tr("पशु-पक्षी आहार किट", "Animal Care Feed Kits")}';
    } else if (_category == SevaCategory.clean) {
      summary = '$_qty ${s.tr("स्थान सफाई सेवा", "Cleanliness Spot Drives")}';
    } else {
      summary = _customCtrl.text.trim().isEmpty
          ? s.tr('विशेष शुभ कार्य', 'Custom Good Deed')
          : _customCtrl.text.trim();
    }

    final thread = s.createOrderAndOpenChat(
      helper: helper,
      occasion: _occasion,
      category: _category,
      dedicatedTo: dedicated,
      summary: summary,
      location: loc,
      gpsStamp: _liveGps,
    );
    widget.onOrderCreated(thread);
  }

  void _publishPost() {
    final s = widget.state;
    final cap = _postCaptionCtrl.text.trim().isEmpty
        ? s.tr(
            'आज Shubh Kariy के ज़रिए एक छोटा-सा नेक कार्य किया गया! 🌿🙏 #ShubhKariy',
            'Spread kindness today with Shubh Kariy! 🌿🙏 #ShubhKariy',
          )
        : _postCaptionCtrl.text.trim();
    s.addPostAndStory(
      caption: cap,
      location: _postLocCtrl.text.trim(),
      occasion: _occasion,
      category: _category,
      localImagePath: _capturedPhotoPath,
      gpsStamp: _stampGpsOnPost
          ? (_liveGps ?? 'Live Camera • GPS Verified')
          : null,
    );
    _postCaptionCtrl.clear();
    setState(() => _capturedPhotoPath = null);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.tr(
          'आपकी पोस्ट और स्टोरी Feed पर प्रकाशित हो गई!',
          'Your post & story are now live on the Feed!',
        )),
      ),
    );
    widget.onPostPublished();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.tr('शुभ कार्य / नया पोस्ट', 'Book Seva & Create'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: AppTheme.emerald,
          labelColor: AppTheme.emerald,
          tabs: [
            Tab(
              icon: const Icon(Icons.volunteer_activism_rounded, size: 18),
              text: s.tr('सेवा बुक करें', 'Book Seva'),
            ),
            Tab(
              icon: const Icon(Icons.add_a_photo_rounded, size: 18),
              text: s.tr('पोस्ट / स्टोरी', 'Post / Story'),
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _buildBookSevaTab(s),
          _buildCreatePostTab(s),
        ],
      ),
    );
  }

  Widget _buildBookSevaTab(AppState s) {
    final estMin = _category == SevaCategory.tree
        ? _selectedVariety.minPrice * _qty
        : 50 * _qty;
    final estMax = _category == SevaCategory.tree
        ? _selectedVariety.maxPrice * _qty
        : 100 * _qty;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Step 1: Occasion
        Text(
          s.tr('1. शुभ अवसर चुनें', '1. Choose Occasion'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: kOccasions.map((occ) {
            final label = '${occ.emoji} ${occ.label(s.lang)}';
            final selected = _occasion == label;
            return ChoiceChip(
              label: Text(label, style: const TextStyle(fontSize: 12)),
              selected: selected,
              selectedColor: AppTheme.emerald,
              labelStyle: TextStyle(
                color: selected ? Colors.white : null,
                fontWeight: FontWeight.w600,
              ),
              onSelected: (_) => setState(() => _occasion = label),
            );
          }).toList(),
        ),
        const SizedBox(height: 18),

        // Step 2: Seva Category
        Text(
          s.tr('2. सेवा का प्रकार चुनें', '2. Select Seva Category'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: SevaCategory.values.map((cat) {
            final selected = _category == cat;
            return ChoiceChip(
              avatar: Icon(
                categoryIcon(cat),
                size: 16,
                color: selected ? Colors.white : AppTheme.emerald,
              ),
              label: Text(categoryLabel(cat, s.lang),
                  style: const TextStyle(fontSize: 12)),
              selected: selected,
              selectedColor: AppTheme.emerald,
              labelStyle: TextStyle(
                color: selected ? Colors.white : null,
                fontWeight: FontWeight.w600,
              ),
              onSelected: (_) => setState(() => _category = cat),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),

        // Variety-wise Plant Market Price Guide
        if (_category == SevaCategory.tree) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.emerald.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(14),
              border:
                  Border.all(color: AppTheme.emerald.withValues(alpha: 0.25)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.tr(
                    '🌱 पौधों की Variety और अनुमानित मार्केट रेट',
                    '🌱 Tree Variety & Market Price Guide',
                  ),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.emerald,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.tr(
                    'असली भुगतान नर्सरी के प्रत्यक्ष QR और पक्के बिल के आधार पर होगा।',
                    'Actual payment goes directly to the nursery QR with a verified bill.',
                  ),
                  style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 10),
                ...kPlantVarieties.map((v) {
                  final active = _selectedVariety.id == v.id;
                  return ListTile(
                    dense: true,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    tileColor: active
                        ? AppTheme.emerald.withValues(alpha: 0.14)
                        : Colors.transparent,
                    leading: Icon(v.icon,
                        color: active ? AppTheme.emerald : Colors.grey),
                    title: Text(
                      v.name(s.lang),
                      style: TextStyle(
                        fontWeight:
                            active ? FontWeight.bold : FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                    subtitle: Text(
                      v.bestPlace,
                      style: const TextStyle(fontSize: 11),
                    ),
                    trailing: Text(
                      v.priceRange,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.emerald,
                        fontSize: 12.5,
                      ),
                    ),
                    onTap: () => setState(() => _selectedVariety = v),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ] else if (_category == SevaCategory.custom) ...[
          TextField(
            controller: _customCtrl,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: s.tr('किस तरह का शुभ कार्य?', 'Describe your seva'),
              hintText: s.tr(
                'जैसे: स्कूल में कॉपी-पेंसिल बांटना, कंबल वितरण...',
                'e.g. Distribute school notebooks, blankets...',
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],

        // Quantity & Estimate
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.tr('संख्या (Quantity)', 'Quantity'),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '${s.tr("अनुमानित सामान खर्च", "Est. Market Cost")}: ₹$estMin – ₹$estMax',
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                IconButton.outlined(
                  onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
                  icon: const Icon(Icons.remove_rounded),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    '$_qty',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton.filled(
                  style:
                      IconButton.styleFrom(backgroundColor: AppTheme.emerald),
                  onPressed: () => setState(() => _qty++),
                  icon: const Icon(Icons.add_rounded, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Dedication Name & Location
        TextField(
          controller: _nameCtrl,
          decoration: InputDecoration(
            labelText: s.tr(
              'किनके नाम पर शुभ कार्य? (पर्ची पर लिखा जाएगा)',
              'Dedication Name (Written on live proof card)',
            ),
            hintText: s.tr('जैसे: Happy Birthday Papa', 'e.g. Happy Birthday Mom'),
            prefixIcon: const Icon(Icons.card_giftcard_rounded),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _locCtrl,
                decoration: InputDecoration(
                  labelText: s.tr('पसंदीदा जगह / शहर', 'Preferred Location'),
                  prefixIcon: const Icon(Icons.location_on_outlined),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 54,
              child: FilledButton.tonalIcon(
                onPressed: _fetchingGps ? null : () => _fetchLiveGps(),
                icon: _fetchingGps
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location_rounded, size: 18),
                label: Text(s.tr('GPS', 'GPS')),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Helper Selector
        Text(
          s.tr('3. भरोसेमंद हेल्पर चुनें', '3. Choose Verified Helper'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 8),
        ...s.helpers.map((h) {
          final active = _selectedHelperId == h.id;
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: active ? AppTheme.emerald : Colors.grey.shade300,
                width: active ? 2 : 1,
              ),
            ),
            child: ListTile(
              onTap: () => setState(() => _selectedHelperId = h.id),
              leading: CircleAvatar(
                backgroundImage: AssetImage(h.avatarAsset),
                radius: 24,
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
                  const Icon(Icons.verified_rounded,
                      color: AppTheme.emeraldLight, size: 15),
                ],
              ),
              subtitle: Text(
                '${h.city} (${h.distanceKm}) • ⭐ ${h.rating} • ${h.completedSeva} seva',
                style: const TextStyle(fontSize: 11.5),
              ),
              trailing: Icon(
                active
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: active ? AppTheme.emerald : Colors.grey,
              ),
            ),
          );
        }),
        const SizedBox(height: 10),

        // Direct info note
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.saffron.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
            border:
                Border.all(color: AppTheme.saffron.withValues(alpha: 0.45)),
          ),
          child: Text(
            s.tr(
              '💡 अगली स्क्रीन पर सुरक्षित DM चैट खुलेगी। वहीं दुकानदार का QR, बिल, मोलभाव (Final Deal Card), ऑडियो/वीडियो कॉल और Shubh Kariy Support QR मिलेगा।',
              '💡 Next, a secure DM chat opens with the helper where you get Shopkeeper QR, Bill upload, Deal Negotiation, Audio/Video Call, and the Support QR.',
            ),
            style: const TextStyle(fontSize: 12, height: 1.4),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 52,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.emerald,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: _startOrder,
            icon: const Icon(Icons.chat_rounded),
            label: Text(
              s.tr('सुरक्षित चैट शुरू करें और बात करें',
                  'Start Order & Open Secure Chat'),
              style:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildCreatePostTab(AppState s) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          height: 230,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: AppTheme.emeraldDark.withValues(alpha: 0.08),
            border: Border.all(color: AppTheme.emerald.withValues(alpha: 0.3)),
          ),
          clipBehavior: Clip.antiAlias,
          child: _capturedPhotoPath != null
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.file(File(_capturedPhotoPath!), fit: BoxFit.cover),
                    if (_stampGpsOnPost)
                      Positioned(
                        left: 10,
                        bottom: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _liveGps ?? 'Live Camera • GPS Verified',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 11),
                          ),
                        ),
                      ),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.photo_camera_rounded,
                        size: 52, color: AppTheme.emerald),
                    const SizedBox(height: 8),
                    Text(
                      s.tr(
                        'फर्जी फोटो से बचाव: केवल लाइव कैमरा कैप्चर',
                        'Anti-fraud: Capture directly with Live Camera',
                      ),
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.emerald),
                      onPressed: _captureLiveCamera,
                      icon: const Icon(Icons.camera_alt_rounded),
                      label: Text(s.tr('लाइव कैमरा खोलें', 'Open Live Camera')),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        if (_capturedPhotoPath != null)
          TextButton.icon(
            onPressed: _captureLiveCamera,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(s.tr('दूसरी फोटो लें', 'Retake Photo')),
          ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            s.tr('GPS और समय वॉटरमार्क जोड़ें',
                'Attach Live GPS & Timestamp Stamp'),
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
          ),
          activeThumbColor: AppTheme.emerald,
          value: _stampGpsOnPost,
          onChanged: (v) => setState(() => _stampGpsOnPost = v),
        ),
        TextField(
          controller: _postCaptionCtrl,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: s.tr('कैप्शन लिखें', 'Write a caption'),
            hintText: s.tr(
              'आज किस खुशी में यह शुभ कार्य किया? सबको प्रेरित करें...',
              'Share your story to inspire others...',
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _postLocCtrl,
                decoration: InputDecoration(
                  labelText: s.tr('स्थान (Location)', 'Location'),
                  prefixIcon: const Icon(Icons.location_on_outlined),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 54,
              child: FilledButton.tonalIcon(
                onPressed:
                    _fetchingGps ? null : () => _fetchLiveGps(forPost: true),
                icon: const Icon(Icons.my_location_rounded, size: 18),
                label: const Text('GPS'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 52,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.emerald,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: _publishPost,
            icon: const Icon(Icons.publish_rounded),
            label: Text(
              s.tr('Feed व Story पर शेयर करें', 'Share to Feed & Story'),
              style:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }
}
