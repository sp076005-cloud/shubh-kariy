import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_models.dart';
import 'auth_service.dart';
import 'owner_security_service.dart';
import 'safety_filter.dart';

class AppState extends ChangeNotifier {
  static const String _kOnboardingDone = 'onboarding_done';
  static const String _kLang = 'app_lang';
  static const String _kDark = 'dark_mode';
  static const String _kHelperMode = 'helper_mode';
  static const String _kUserName = 'user_name';
  static const String _kUserHandle = 'user_handle';
  static const String _kUserCity = 'user_city';
  static const String _kUserBio = 'user_bio';
  static const String _kSupportUpi = 'support_upi_id';
  static const String _kSupportName = 'support_payee_name';
  static const String _kSupportConfigJson = 'support_qr_config_v1';
  static const String _kDonationFeedbacksJson = 'donation_feedbacks_v1';
  static const String _kStrikes = 'ai_strikes';

  final AuthRepository authRepo;
  final OwnerSecurityService securityService;

  AppState({
    AuthRepository? authRepo,
    OwnerSecurityService? securityService,
  })  : authRepo = authRepo ?? LocalAuthRepository(),
        securityService = securityService ?? OwnerSecurityService();

  bool _loaded = false;
  bool onboardingDone = false;
  AppLang lang = AppLang.hi;
  bool darkMode = false;
  bool isHelperMode = false;

  UserAccount? currentUser;
  List<UserAccount> registeredAccounts = [];
  String? ownerAccountId;

  String userName = 'Shubh Member';
  String userHandle = '@shubh_member';
  String userCity = 'Jaipur, Rajasthan';
  String userBio = 'हर खुशी में नेक कार्य 🌿 | Spreading kindness via Shubh Kariy';
  String? userAvatarPath;

  // Owner-only configurable Shubh Kariy Support QR (single global QR in app)
  String supportUpiId = 'shubhkariy.support@upi';
  String supportPayeeName = 'Shubh Kariy App Support';
  String? supportQrUpdatedAt;

  // Private donation feedback ("Ray") visible ONLY to unlocked Owner
  List<DonationFeedback> _donationFeedbacks = [];

  int aiStrikes = 0;

  final Set<String> likedPostIds = {};
  final Set<String> savedPostIds = {};
  final Set<String> likedReelIds = {};
  final Set<String> followedHandles = {'@aarav_seva', '@meera_kindness'};
  final Set<String> blockedThreadIds = {};
  final Set<String> reportedIds = {};

  List<SevaStory> stories = [];
  List<SevaPost> posts = [];
  List<SevaReel> reels = [];
  List<HelperProfile> helpers = [];
  List<SevaLocationSpot> sevaLocations = [];
  List<ChatThread> threads = [];
  List<CertificateItem> certificates = [];

  double? userLat;
  double? userLng;
  String? userLiveGpsLabel;

  bool get loaded => _loaded;
  bool get isLoggedIn => currentUser != null;
  bool get isOwner => currentUser?.isOwner ?? false;
  bool get hasOwnerRegistered =>
      ownerAccountId != null && ownerAccountId!.isNotEmpty;

  int get totalUnread => threads
      .where((t) => !blockedThreadIds.contains(t.id))
      .fold(0, (sum, t) => sum + t.unreadCount);

  String tr(String hi, String en) => lang == AppLang.hi ? hi : en;

  String get supportUpiUri {
    final pa = Uri.encodeComponent(supportUpiId.trim());
    final pn = Uri.encodeComponent(supportPayeeName.trim());
    return 'upi://pay?pa=$pa&pn=$pn&cu=INR&tn=${Uri.encodeComponent('Shubh Kariy Voluntary Support')}';
  }

  String supportUpiUriWithAmount(int amount) {
    final pa = Uri.encodeComponent(supportUpiId.trim());
    final pn = Uri.encodeComponent(supportPayeeName.trim());
    return 'upi://pay?pa=$pa&pn=$pn&am=$amount&cu=INR&tn=${Uri.encodeComponent('Shubh Kariy Support')}';
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    onboardingDone = prefs.getBool(_kOnboardingDone) ?? false;
    final langStr = prefs.getString(_kLang) ?? 'hi';
    lang = langStr == 'en' ? AppLang.en : AppLang.hi;
    darkMode = prefs.getBool(_kDark) ?? false;
    isHelperMode = prefs.getBool(_kHelperMode) ?? false;

    // Load single Support QR config
    final qrRaw = prefs.getString(_kSupportConfigJson);
    if (qrRaw != null && qrRaw.isNotEmpty) {
      try {
        final cfg = SupportQrConfig.fromJson(
          Map<String, dynamic>.from(jsonDecode(qrRaw) as Map),
        );
        supportUpiId = cfg.upiId;
        supportPayeeName = cfg.payeeName;
        supportQrUpdatedAt = cfg.updatedAtIso;
      } catch (_) {}
    } else {
      supportUpiId = prefs.getString(_kSupportUpi) ?? 'shubhkariy.support@upi';
      supportPayeeName =
          prefs.getString(_kSupportName) ?? 'Shubh Kariy App Support';
    }

    // Load private donation feedbacks
    final fbRaw = prefs.getString(_kDonationFeedbacksJson);
    if (fbRaw != null && fbRaw.isNotEmpty) {
      try {
        final list = jsonDecode(fbRaw) as List<dynamic>;
        _donationFeedbacks = list
            .map((e) =>
                DonationFeedback.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      } catch (_) {
        _donationFeedbacks = [];
      }
    }

    // Load Auth accounts & active user
    registeredAccounts = await authRepo.loadAccounts();
    ownerAccountId = await authRepo.loadOwnerAccountId();
    currentUser = await authRepo.loadCurrentAccount();
    _syncActiveUserFields(prefs);

    aiStrikes = prefs.getInt(_kStrikes) ?? 0;

    _seedInitialData();
    _loaded = true;
    notifyListeners();
  }

  void _syncActiveUserFields(SharedPreferences prefs) {
    if (currentUser != null) {
      userName = currentUser!.name;
      userHandle = currentUser!.handle;
      userCity = currentUser!.city;
      userBio = currentUser!.bio;
      userAvatarPath = currentUser!.localAvatarPath;
      if (currentUser!.role == AccountRole.helper) {
        isHelperMode = true;
      }
    } else {
      userName = prefs.getString(_kUserName) ?? 'Shubh Member';
      userHandle = prefs.getString(_kUserHandle) ?? '@shubh_member';
      userCity = prefs.getString(_kUserCity) ?? 'Jaipur, Rajasthan';
      userBio = prefs.getString(_kUserBio) ??
          'हर खुशी में नेक कार्य 🌿 | Spreading kindness via Shubh Kariy';
      userAvatarPath = null;
    }
  }

  void setUserLiveLocation(double lat, double lng, String label) {
    userLat = lat;
    userLng = lng;
    userLiveGpsLabel = label;
    notifyListeners();
  }

  double distanceKmTo(double lat, double lng, {double fallbackKm = 2.0}) {
    if (userLat == null || userLng == null) return fallbackKm;
    final meters = Geolocator.distanceBetween(userLat!, userLng!, lat, lng);
    return meters / 1000.0;
  }

  String distanceTextTo(double lat, double lng, String fallbackText) {
    if (userLat == null || userLng == null) return fallbackText;
    final km = distanceKmTo(lat, lng);
    if (km < 1) return '${(km * 1000).round()} m';
    if (km < 100) return '${km.toStringAsFixed(1)} km';
    return '${km.round()} km';
  }

  void _seedInitialData() {
    helpers = const [
      HelperProfile(
        id: 'h1',
        name: 'Aarav Sharma',
        handle: '@aarav_seva',
        city: 'Jaipur',
        area: 'Vaishali Nagar & Central Park',
        rating: 4.9,
        completedSeva: 142,
        distanceKm: '1.8 km',
        specialty: 'Tree Planting & Nursery',
        online: true,
        avatarAsset: 'assets/images/seva_tree.jpg',
        lat: 26.9056,
        lng: 75.8050,
      ),
      HelperProfile(
        id: 'h2',
        name: 'Meera Verma',
        handle: '@meera_kindness',
        city: 'Indore',
        area: 'Vijay Nagar & Rajwada',
        rating: 4.9,
        completedSeva: 198,
        distanceKm: '2.4 km',
        specialty: 'Food & Essential Aid',
        online: true,
        avatarAsset: 'assets/images/seva_food.jpg',
        lat: 22.7533,
        lng: 75.8937,
      ),
      HelperProfile(
        id: 'h3',
        name: 'Rohan Patel',
        handle: '@rohan_pashuseva',
        city: 'Ahmedabad',
        area: 'Navrangpura & SG Road',
        rating: 4.8,
        completedSeva: 89,
        distanceKm: '3.1 km',
        specialty: 'Animal Care & Fodder',
        online: true,
        avatarAsset: 'assets/images/seva_animal.jpg',
        lat: 23.0365,
        lng: 72.5611,
      ),
      HelperProfile(
        id: 'h4',
        name: 'Priya & Kabir Team',
        handle: '@green_cleaners',
        city: 'Pune',
        area: 'Kothrud & FC Road Park',
        rating: 5.0,
        completedSeva: 116,
        distanceKm: '2.0 km',
        specialty: 'Cleanliness & Parks',
        online: false,
        avatarAsset: 'assets/images/seva_clean.jpg',
        lat: 18.5074,
        lng: 73.8077,
      ),
      HelperProfile(
        id: 'h5',
        name: 'Ananya & Youth Seva',
        handle: '@ananya_delhi_seva',
        city: 'New Delhi',
        area: 'Lodhi Garden & Connaught Place',
        rating: 4.9,
        completedSeva: 164,
        distanceKm: '2.7 km',
        specialty: 'Food Drives & Plantation',
        online: true,
        avatarAsset: 'assets/images/seva_food.jpg',
        lat: 28.5931,
        lng: 77.2197,
      ),
      HelperProfile(
        id: 'h6',
        name: 'Vikram Deshmukh',
        handle: '@vikram_green_mum',
        city: 'Mumbai',
        area: 'Bandra & Dadar Beach',
        rating: 4.8,
        completedSeva: 103,
        distanceKm: '3.4 km',
        specialty: 'Beach Cleanup & Animal Feed',
        online: true,
        avatarAsset: 'assets/images/seva_clean.jpg',
        lat: 19.0596,
        lng: 72.8295,
      ),
    ];

    sevaLocations = const [
      SevaLocationSpot(
        id: 'loc1',
        name: 'Central Park, Jaipur',
        city: 'Jaipur',
        area: 'Rambagh Circle',
        category: SevaCategory.tree,
        lat: 26.9056,
        lng: 75.8050,
        bestForHi: 'जन्मदिन / सालगिरह पौधरोपण के लिए सबसे लोकप्रिय पार्क',
        bestForEn: 'Top park spot for Birthday & Anniversary tree planting',
        imageAsset: 'assets/images/seva_tree.jpg',
        nearestHelperId: 'h1',
      ),
      SevaLocationSpot(
        id: 'loc2',
        name: 'Vijay Nagar Community Kitchen',
        city: 'Indore',
        area: 'Scheme 54, Vijay Nagar',
        category: SevaCategory.food,
        lat: 22.7533,
        lng: 75.8937,
        bestForHi: 'पुण्यतिथि व गरीब भोजन वितरण के लिए स्वच्छ केंद्र',
        bestForEn: 'Clean hub for Punyatithi & dignified meal sharing',
        imageAsset: 'assets/images/seva_food.jpg',
        nearestHelperId: 'h2',
      ),
      SevaLocationSpot(
        id: 'loc3',
        name: 'Navrangpura Gaushala Marg',
        city: 'Ahmedabad',
        area: 'Navrangpura',
        category: SevaCategory.animal,
        lat: 23.0365,
        lng: 72.5611,
        bestForHi: 'गौ माता को हरा चारा व पशु-पक्षियों के लिए जल सेवा',
        bestForEn: 'Cow fodder & clean water feeding spot for strays',
        imageAsset: 'assets/images/seva_animal.jpg',
        nearestHelperId: 'h3',
      ),
      SevaLocationSpot(
        id: 'loc4',
        name: 'Kothrud Public Garden',
        city: 'Pune',
        area: 'Kothrud, Pune',
        category: SevaCategory.clean,
        lat: 18.5074,
        lng: 73.8077,
        bestForHi: 'पार्क सफाई अभियान और पौधों की देखभाल',
        bestForEn: 'Public garden cleanliness drives & green care',
        imageAsset: 'assets/images/seva_clean.jpg',
        nearestHelperId: 'h4',
      ),
      SevaLocationSpot(
        id: 'loc5',
        name: 'Lodhi Garden Green Zone',
        city: 'New Delhi',
        area: 'Lodhi Road, Delhi',
        category: SevaCategory.tree,
        lat: 28.5931,
        lng: 77.2197,
        bestForHi: 'पेड़-पौधे व भोजन वितरण — दिल्ली एनसीआर में सक्रिय',
        bestForEn: 'Active Delhi NCR hub for plantation & food seva',
        imageAsset: 'assets/images/seva_tree.jpg',
        nearestHelperId: 'h5',
      ),
      SevaLocationSpot(
        id: 'loc6',
        name: 'Dadar Chowpatty & Park',
        city: 'Mumbai',
        area: 'Dadar West',
        category: SevaCategory.clean,
        lat: 19.0178,
        lng: 72.8180,
        bestForHi: 'सफाई सेवा व डॉग/पशु भोजन के लिए प्रमुख स्थान',
        bestForEn: 'Popular Mumbai beach cleanup & animal feeding spot',
        imageAsset: 'assets/images/seva_clean.jpg',
        nearestHelperId: 'h6',
      ),
    ];

    stories = const [
      SevaStory(
        id: 's1',
        userName: 'Aarav',
        handle: '@aarav_seva',
        imageAsset: 'assets/images/seva_tree.jpg',
        caption: '🎂 Birthday par 5 Neem ke podhe Central Park me lagaye gaye! Live GPS verified.',
        location: 'Central Park, Jaipur',
        timeAgo: '15m',
      ),
      SevaStory(
        id: 's2',
        userName: 'Meera',
        handle: '@meera_kindness',
        imageAsset: 'assets/images/seva_food.jpg',
        caption: '🙏 Mummy ki punyatithi par 20 taaze bhojan box sammman ke saath bante gaye.',
        location: 'Vijay Nagar, Indore',
        timeAgo: '1h',
      ),
      SevaStory(
        id: 's3',
        userName: 'Rohan',
        handle: '@rohan_pashuseva',
        imageAsset: 'assets/images/seva_animal.jpg',
        caption: '🐄 Subah gau mata ko hara chara aur pyaase kutton ke liye saaf paani!',
        location: 'Navrangpura, Ahmedabad',
        timeAgo: '3h',
      ),
      SevaStory(
        id: 's4',
        userName: 'Priya',
        handle: '@green_cleaners',
        imageAsset: 'assets/images/seva_clean.jpg',
        caption: '🧹 Shadi ki salgirah par park ki safai seva — ab dekho chamakta rasta!',
        location: 'Kothrud Park, Pune',
        timeAgo: '5h',
      ),
    ];

    posts = const [
      SevaPost(
        id: 'p1',
        authorName: 'Aarav Sharma',
        authorHandle: '@aarav_seva',
        location: 'Central Park, Jaipur • GPS Verified',
        imageAsset: 'assets/images/seva_tree.jpg',
        caption:
            '🎂 Aaj Rohit ji ke birthday par unke parivar ki taraf se Neem ke podhe lagaye gaye! Nursery ka direct QR payment aur bill chat me verify ho gaya. #ShubhKariy #BirthdaySeva #GreenIndia',
        occasion: '🎂 Birthday',
        category: SevaCategory.tree,
        timeAgo: '24 mins ago',
        likes: 342,
        comments: [
          'Bahut hi sundar pehal! Happy Birthday Rohit ji 🌿',
          'Isi tarah har birthday par ped lagne chahiye 🙏',
        ],
        gpsStamp: '26.9056° N, 75.8050° E • Verified Live',
      ),
      SevaPost(
        id: 'p2',
        authorName: 'Meera Verma',
        authorHandle: '@meera_kindness',
        location: 'Vijay Nagar, Indore • GPS Verified',
        imageAsset: 'assets/images/seva_food.jpg',
        caption:
            '🙏 Kisi bhi shubh avsar ya punyatithi par zaruratmand logo ko taaza, swachh bhojan. Direct kitchen QR payment + pakka bill + live proof! #FoodSeva #ShubhKariy',
        occasion: '🪔 Punyatithi',
        category: SevaCategory.food,
        timeAgo: '2 hours ago',
        likes: 518,
        comments: [
          'Dil ko chhoo gaya ❤️',
          'Bahut izzat aur pyaar se khana baanta aapne!',
        ],
        gpsStamp: '22.7533° N, 75.8937° E • Verified Live',
      ),
      SevaPost(
        id: 'ad1',
        authorName: 'Hariyali Green Nursery',
        authorHandle: '@hariyali_partner',
        location: 'Sponsored • Brand Partner',
        imageAsset: 'assets/images/seva_tree.jpg',
        caption:
            '🌱 Apne city ke trusted nurseries se fresh Neem, Tulsi, Aam aur Ashok ke podhe direct market rate par! Companies apna eco-friendly ad Shubh Kariy par chalane ke liye Profile → Sponsor / Ads me sampark karein.',
        occasion: 'Sponsored',
        category: SevaCategory.tree,
        timeAgo: 'Sponsored',
        likes: 124,
        comments: [],
        isVerified: true,
        isSponsored: true,
        sponsorCta: 'View Eco Plans / विज्ञापन दें',
      ),
      SevaPost(
        id: 'p3',
        authorName: 'Rohan Patel',
        authorHandle: '@rohan_pashuseva',
        location: 'Navrangpura, Ahmedabad • GPS Verified',
        imageAsset: 'assets/images/seva_animal.jpg',
        caption:
            '🐄 Naye ghar ki khushi me gau seva aur bezuban dosto ko paani-chara! Har live proof photo aur bill client ko chat me bhej diya gaya. #AnimalSeva #ShubhKariy',
        occasion: '✨ Shubh Avsar',
        category: SevaCategory.animal,
        timeAgo: '5 hours ago',
        likes: 410,
        comments: ['Gau mata ki seva sabse bada punya hai 🙏'],
        gpsStamp: '23.0365° N, 72.5611° E • Verified Live',
      ),
      SevaPost(
        id: 'p4',
        authorName: 'Priya & Kabir Team',
        authorHandle: '@green_cleaners',
        location: 'Kothrud Park, Pune • GPS Verified',
        imageAsset: 'assets/images/seva_clean.jpg',
        caption:
            '💐 Anniversary ke din park safai abhiyan! Ek saaf vatavaran hi sabse bada uphar hai. #CleanIndia #ShubhKariy',
        occasion: '💐 Anniversary',
        category: SevaCategory.clean,
        timeAgo: '1 day ago',
        likes: 289,
        comments: ['Shandar kaam team! 👏'],
        gpsStamp: '18.5074° N, 73.8077° E • Verified Live',
      ),
    ];

    reels = const [
      SevaReel(
        id: 'r1',
        creatorName: 'Aarav Sharma',
        handle: '@aarav_seva',
        imageAsset: 'assets/images/seva_tree.jpg',
        caption: '🎂 Birthday par 1 Neem ka ped + live GPS proof! Apne city me book karein 🌿 #ShubhKariy',
        location: 'Central Park, Jaipur',
        audioName: 'Original Audio • Shubh Morning Flute',
        category: SevaCategory.tree,
        likes: 1240,
        comments: 84,
      ),
      SevaReel(
        id: 'r2',
        creatorName: 'Meera Verma',
        handle: '@meera_kindness',
        imageAsset: 'assets/images/seva_food.jpg',
        caption: '🙏 15 garib parivaron ko garam bhojan — seedha dukandar/kitchen QR payment aur pakka bill!',
        location: 'Vijay Nagar, Indore',
        audioName: 'Original Audio • Kindness Acoustic',
        category: SevaCategory.food,
        likes: 2150,
        comments: 142,
      ),
      SevaReel(
        id: 'r3',
        creatorName: 'EcoBrand India',
        handle: '@ecobrand_ads',
        imageAsset: 'assets/images/seva_clean.jpg',
        caption: '📢 Sponsored: Apne brand ko lakhs good-deed lovers tak pahunchayein — Shubh Kariy Reels Ads!',
        location: 'Pan India Reach',
        audioName: 'Sponsored Audio • Clean Earth',
        category: SevaCategory.clean,
        likes: 640,
        comments: 31,
        isSponsored: true,
        sponsorBrand: 'EcoBrand India',
      ),
      SevaReel(
        id: 'r4',
        creatorName: 'Rohan Patel',
        handle: '@rohan_pashuseva',
        imageAsset: 'assets/images/seva_animal.jpg',
        caption: '🐄 Subah ki shuruaat gau seva aur paani ke katori se! Khushi hi sabse bada punya hai.',
        location: 'Navrangpura, Ahmedabad',
        audioName: 'Original Audio • Peaceful Dawn',
        category: SevaCategory.animal,
        likes: 1875,
        comments: 112,
      ),
    ];

    threads = [
      ChatThread(
        id: 't1',
        helperId: 'h1',
        helperName: 'Aarav Sharma',
        helperHandle: '@aarav_seva',
        avatarAsset: 'assets/images/seva_tree.jpg',
        location: 'Central Park, Jaipur',
        occasion: '🎂 Birthday',
        category: SevaCategory.tree,
        orderSummary: '3 Neem Saplings • Market rate ₹80–₹150 each',
        orderStatus: 'Active • Negotiation',
        isOnline: true,
        unreadCount: 1,
        messages: const [
          ChatMessage(
            id: 'm1',
            fromMe: false,
            type: ChatMsgType.text,
            text:
                'Namaste ji! Main nursery ke paas hi hu. Neem ka swasth podha ₹110/piece mil raha hai. Aapke naam ki parchi bana kar live GPS photo bhejunga.',
            time: '10:02 AM',
          ),
          ChatMessage(
            id: 'm2',
            fromMe: false,
            type: ChatMsgType.shopQr,
            text:
                'Nursery ka direct UPI QR code (Shanti Green Nursery). Pehle dukaan ka naam verify karke hi pay karein.',
            upiId: 'shantinursery.demo@upi',
            payeeName: 'Shanti Green Nursery',
            amount: 330,
            time: '10:04 AM',
          ),
          ChatMessage(
            id: 'm3',
            fromMe: false,
            type: ChatMsgType.dealCard,
            text: 'Seva & planting service charge (aane-jaane aur live proof sahit)',
            amount: 150,
            dealStatus: 'pending',
            time: '10:05 AM',
          ),
        ],
      ),
      ChatThread(
        id: 't2',
        helperId: 'h2',
        helperName: 'Meera Verma',
        helperHandle: '@meera_kindness',
        avatarAsset: 'assets/images/seva_food.jpg',
        location: 'Vijay Nagar, Indore',
        occasion: '🪔 Punyatithi',
        category: SevaCategory.food,
        orderSummary: '10 Hygienic Food Packets',
        orderStatus: 'Completed • Proof Verified',
        isOnline: true,
        agreedServiceFee: 180,
        messages: const [
          ChatMessage(
            id: 'm20',
            fromMe: false,
            type: ChatMsgType.bill,
            text: 'Pakka kitchen bill uploaded (10 veg thali packets × ₹55 = ₹550)',
            amount: 550,
            imageAsset: 'assets/images/seva_food.jpg',
            time: 'Yesterday',
          ),
          ChatMessage(
            id: 'm21',
            fromMe: false,
            type: ChatMsgType.liveProof,
            text: 'Live Seva Proof completed with GPS & Date/Time watermark!',
            imageAsset: 'assets/images/seva_food.jpg',
            gpsStamp: '22.7533° N, 75.8937° E • Live Verified',
            time: 'Yesterday',
          ),
        ],
      ),
    ];

    certificates = const [
      CertificateItem(
        id: 'c1',
        dedicatedTo: 'Papa Ji (Birthday)',
        occasion: '🎂 Birthday',
        sevaDetails: '3 Neem Trees Planted & Verified Live',
        location: 'Central Park, Jaipur',
        helperName: 'Aarav Sharma (@aarav_seva)',
        dateText: '25 Dec 2026',
        imageAsset: 'assets/images/seva_tree.jpg',
      ),
    ];
  }

  Future<void> completeOnboarding() async {
    onboardingDone = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kOnboardingDone, true);
    notifyListeners();
  }

  Future<void> reopenOnboarding() async {
    onboardingDone = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kOnboardingDone, false);
    notifyListeners();
  }

  Future<void> toggleLanguage() async {
    lang = lang == AppLang.hi ? AppLang.en : AppLang.hi;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLang, lang == AppLang.en ? 'en' : 'hi');
    notifyListeners();
  }

  Future<void> toggleDarkMode() async {
    darkMode = !darkMode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kDark, darkMode);
    notifyListeners();
  }

  Future<void> setHelperMode(bool value) async {
    isHelperMode = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kHelperMode, value);
    notifyListeners();
  }

  Future<UserAccount> registerAndLogin({
    required String name,
    required String handle,
    String? phone,
    String? email,
    required String city,
    required String bio,
    String? localAvatarPath,
    bool wantsHelperAccount = false,
    String? ownerPinIfFirstAccount,
  }) async {
    final willBeOwner = !hasOwnerRegistered && registeredAccounts.isEmpty;
    if (willBeOwner) {
      if (ownerPinIfFirstAccount == null ||
          !securityService.isValidPinFormat(ownerPinIfFirstAccount)) {
        throw ArgumentError('Owner PIN (4-8 digits) is required for Owner account.');
      }
      await securityService.setOwnerPin(ownerPinIfFirstAccount);
    }

    final created = await authRepo.registerAccount(
      name: name,
      handle: handle,
      phone: phone,
      email: email,
      city: city,
      bio: bio,
      localAvatarPath: localAvatarPath,
      wantsHelperAccount: wantsHelperAccount,
    );

    registeredAccounts = await authRepo.loadAccounts();
    ownerAccountId = await authRepo.loadOwnerAccountId();
    currentUser = created;

    final prefs = await SharedPreferences.getInstance();
    isHelperMode = created.role == AccountRole.helper;
    await prefs.setBool(_kHelperMode, isHelperMode);
    _syncActiveUserFields(prefs);
    notifyListeners();
    return created;
  }

  Future<UserAccount> loginExistingAccount(UserAccount account) async {
    final loggedIn = await authRepo.loginAccount(account);
    currentUser = loggedIn;
    ownerAccountId = await authRepo.loadOwnerAccountId();
    registeredAccounts = await authRepo.loadAccounts();

    final prefs = await SharedPreferences.getInstance();
    isHelperMode = loggedIn.role == AccountRole.helper;
    await prefs.setBool(_kHelperMode, isHelperMode);
    _syncActiveUserFields(prefs);
    notifyListeners();
    return loggedIn;
  }

  Future<void> logout() async {
    await authRepo.logout();
    currentUser = null;
    isHelperMode = false;
    final prefs = await SharedPreferences.getInstance();
    _syncActiveUserFields(prefs);
    notifyListeners();
  }

  Future<bool> updateProfile({
    required String name,
    required String handle,
    required String city,
    required String bio,
    String? localAvatarPath,
    bool ownerUnlocked = false,
  }) async {
    // HARD SECURITY RULE: Owner name / bio / photo changes require Owner unlock.
    if (isOwner && !ownerUnlocked) {
      return false;
    }

    final nextName = name.trim().isEmpty ? userName : name.trim();
    final nextHandle = handle.trim().isEmpty
        ? userHandle
        : (handle.trim().startsWith('@') ? handle.trim() : '@${handle.trim()}');
    final nextCity = city.trim().isEmpty ? userCity : city.trim();
    final nextBio = bio.trim();
    final nextAvatar = localAvatarPath ?? userAvatarPath;

    if (currentUser != null) {
      final updated = currentUser!.copyWith(
        name: nextName,
        handle: nextHandle,
        city: nextCity,
        bio: nextBio,
        localAvatarPath: nextAvatar,
      );
      currentUser = await authRepo.updateAccount(
        updated,
        callerIsOwner: isOwner && ownerUnlocked,
      );
      registeredAccounts = await authRepo.loadAccounts();
    }

    userName = nextName;
    userHandle = nextHandle;
    userCity = nextCity;
    userBio = nextBio;
    userAvatarPath = nextAvatar;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kUserName, userName);
    await prefs.setString(_kUserHandle, userHandle);
    await prefs.setString(_kUserCity, userCity);
    await prefs.setString(_kUserBio, userBio);
    notifyListeners();
    return true;
  }

  /// HARD SECURITY RULE: Only the single unlocked Owner can modify Support QR.
  Future<bool> updateSupportQr({
    required String upiId,
    required String payeeName,
    bool ownerUnlocked = false,
  }) async {
    if (!isOwner || !ownerUnlocked || currentUser == null) {
      return false;
    }
    final cleanUpi = upiId.trim();
    final cleanName = payeeName.trim();
    if (cleanUpi.isEmpty || !cleanUpi.contains('@')) {
      return false;
    }

    supportUpiId = cleanUpi;
    if (cleanName.isNotEmpty) {
      supportPayeeName = cleanName;
    }
    final nowIso = DateTime.now().toIso8601String();
    supportQrUpdatedAt = nowIso;

    final cfg = SupportQrConfig(
      upiId: supportUpiId,
      payeeName: supportPayeeName,
      updatedAtIso: nowIso,
      updatedByUserId: currentUser!.id,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSupportUpi, supportUpiId);
    await prefs.setString(_kSupportName, supportPayeeName);
    await prefs.setString(_kSupportConfigJson, jsonEncode(cfg.toJson()));
    notifyListeners();
    return true;
  }

  /// Saves optional Donation Feedback ("Ray"), max 200 chars, private to Owner only.
  /// Never posted to public bio or public feed.
  Future<bool> submitDonationFeedback({
    required String message,
    required bool isAnonymous,
  }) async {
    final trimmed = message.trim();
    if (trimmed.isEmpty) return false;
    final bounded = trimmed.length > DonationFeedback.maxLength
        ? trimmed.substring(0, DonationFeedback.maxLength)
        : trimmed;

    final entry = DonationFeedback(
      id: 'fb_${DateTime.now().millisecondsSinceEpoch}',
      message: bounded,
      isAnonymous: isAnonymous,
      senderName: isAnonymous ? null : userName,
      senderHandle: isAnonymous ? null : userHandle,
      createdAtIso: DateTime.now().toIso8601String(),
    );

    _donationFeedbacks = [entry, ..._donationFeedbacks];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kDonationFeedbacksJson,
      jsonEncode(_donationFeedbacks.map((e) => e.toJson()).toList()),
    );
    notifyListeners();
    return true;
  }

  /// Owner-only private feedback list. Returns empty if caller is not unlocked Owner.
  List<DonationFeedback> getOwnerDonationFeedbacks({
    required bool ownerUnlocked,
  }) {
    if (!isOwner || !ownerUnlocked) return const [];
    return List<DonationFeedback>.unmodifiable(_donationFeedbacks);
  }

  Future<bool> deleteDonationFeedback(
    String feedbackId, {
    required bool ownerUnlocked,
  }) async {
    if (!isOwner || !ownerUnlocked) return false;
    _donationFeedbacks =
        _donationFeedbacks.where((f) => f.id != feedbackId).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kDonationFeedbacksJson,
      jsonEncode(_donationFeedbacks.map((e) => e.toJson()).toList()),
    );
    notifyListeners();
    return true;
  }

  void toggleLikePost(String id) {
    if (!likedPostIds.add(id)) likedPostIds.remove(id);
    notifyListeners();
  }

  void toggleSavePost(String id) {
    if (!savedPostIds.add(id)) savedPostIds.remove(id);
    notifyListeners();
  }

  void toggleLikeReel(String id) {
    if (!likedReelIds.add(id)) likedReelIds.remove(id);
    notifyListeners();
  }

  void toggleFollow(String handle) {
    if (!followedHandles.add(handle)) followedHandles.remove(handle);
    notifyListeners();
  }

  void markStoryViewed(String id) {
    stories = stories
        .map((s) => s.id == id ? s.copyWith(isViewed: true) : s)
        .toList();
    notifyListeners();
  }

  void addComment(String postId, String comment) {
    final trimmed = comment.trim();
    if (trimmed.isEmpty) return;
    posts = posts
        .map((p) => p.id == postId
            ? p.copyWith(comments: [...p.comments, '$userName: $trimmed'])
            : p)
        .toList();
    notifyListeners();
  }

  void addPostAndStory({
    required String caption,
    required String location,
    required String occasion,
    required SevaCategory category,
    String? localImagePath,
    String? gpsStamp,
  }) {
    final id = 'p_${DateTime.now().millisecondsSinceEpoch}';
    final fallbackAsset = switch (category) {
      SevaCategory.tree => 'assets/images/seva_tree.jpg',
      SevaCategory.food => 'assets/images/seva_food.jpg',
      SevaCategory.animal => 'assets/images/seva_animal.jpg',
      SevaCategory.clean => 'assets/images/seva_clean.jpg',
      SevaCategory.custom => 'assets/images/shubh_emblem.png',
    };

    posts = [
      SevaPost(
        id: id,
        authorName: userName,
        authorHandle: userHandle,
        location: location,
        imageAsset: fallbackAsset,
        localImagePath: localImagePath,
        caption: caption,
        occasion: occasion,
        category: category,
        timeAgo: tr('अभी-अभी', 'Just now'),
        likes: 1,
        gpsStamp: gpsStamp,
      ),
      ...posts,
    ];
    stories = [
      SevaStory(
        id: 's_${DateTime.now().millisecondsSinceEpoch}',
        userName: userName.split(' ').first,
        handle: userHandle,
        imageAsset: fallbackAsset,
        localImagePath: localImagePath,
        caption: caption,
        location: location,
        timeAgo: 'Now',
      ),
      ...stories,
    ];
    notifyListeners();
  }

  ChatThread createOrderAndOpenChat({
    required HelperProfile helper,
    required String occasion,
    required SevaCategory category,
    required String dedicatedTo,
    required String summary,
    required String location,
    String? gpsStamp,
  }) {
    final id = 't_${DateTime.now().millisecondsSinceEpoch}';
    final msg = ChatMessage(
      id: 'm_${DateTime.now().millisecondsSinceEpoch}',
      fromMe: true,
      type: ChatMsgType.text,
      text:
          '${tr("नमस्ते", "Hello")} ${helper.name}! $occasion — "$dedicatedTo" ${tr("के लिए", "for")} $summary. ${tr("स्थान", "Location")}: $location. ${tr("कृपया दुकानदार का QR, बिल और अपना सेवा चार्ज यहाँ चैट में बताएं।", "Please share shopkeeper QR, bill, and your service charge here in chat.")}',
      time: _nowTime(),
      gpsStamp: gpsStamp,
    );
    final thread = ChatThread(
      id: id,
      helperId: helper.id,
      helperName: helper.name,
      helperHandle: helper.handle,
      avatarAsset: helper.avatarAsset,
      location: location,
      occasion: occasion,
      category: category,
      orderSummary: '$summary • For: $dedicatedTo',
      orderStatus: 'Active • Negotiation',
      isOnline: helper.online,
      unreadCount: 0,
      messages: [msg],
    );
    threads = [thread, ...threads];
    notifyListeners();
    return thread;
  }

  void markThreadRead(String threadId) {
    threads = threads
        .map((t) => t.id == threadId ? t.copyWith(unreadCount: 0) : t)
        .toList();
    notifyListeners();
  }

  Future<FilterResult> sendFilteredText(String threadId, String rawText) async {
    final result = SafetyFilter.checkMessage(rawText, lang);
    if (result.isBlocked) {
      aiStrikes += 1;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kStrikes, aiStrikes);
      _appendMessage(
        threadId,
        ChatMessage(
          id: 'sys_${DateTime.now().millisecondsSinceEpoch}',
          fromMe: false,
          type: ChatMsgType.systemWarning,
          text: '${result.reason}\n${tr("चेतावनी", "Strike")}: $aiStrikes / 3',
          time: _nowTime(),
        ),
      );
      return result;
    }

    _appendMessage(
      threadId,
      ChatMessage(
        id: 'm_${DateTime.now().millisecondsSinceEpoch}',
        fromMe: true,
        type: ChatMsgType.text,
        text: rawText.trim(),
        time: _nowTime(),
      ),
    );
    return result;
  }

  void sendChatCard(String threadId, ChatMessage msg) {
    _appendMessage(threadId, msg);
  }

  void respondToDealCard(String threadId, String msgId, bool accept) {
    threads = threads.map((t) {
      if (t.id != threadId) return t;
      int? agreed = t.agreedServiceFee;
      final updatedMsgs = t.messages.map((m) {
        if (m.id == msgId) {
          if (accept) agreed = m.amount;
          return m.copyWith(dealStatus: accept ? 'accepted' : 'declined');
        }
        return m;
      }).toList();
      return t.copyWith(
        agreedServiceFee: agreed,
        orderStatus: accept
            ? 'Confirmed • In Progress'
            : 'Active • Re-negotiation',
        messages: updatedMsgs,
      );
    }).toList();
    notifyListeners();
  }

  void addCertificateFromProof(ChatThread thread, {String? localImagePath}) {
    final cert = CertificateItem(
      id: 'c_${DateTime.now().millisecondsSinceEpoch}',
      dedicatedTo: thread.orderSummary,
      occasion: thread.occasion,
      sevaDetails: categoryLabel(thread.category, lang),
      location: thread.location,
      helperName: '${thread.helperName} (${thread.helperHandle})',
      dateText: _todayDate(),
      imageAsset: thread.avatarAsset,
      localImagePath: localImagePath,
    );
    certificates = [cert, ...certificates];
    threads = threads
        .map((t) => t.id == thread.id
            ? t.copyWith(orderStatus: 'Completed • Proof Verified')
            : t)
        .toList();
    notifyListeners();
  }

  void blockThread(String threadId) {
    blockedThreadIds.add(threadId);
    notifyListeners();
  }

  void reportItem(String id) {
    reportedIds.add(id);
    notifyListeners();
  }

  Future<void> resetStrikes() async {
    aiStrikes = 0;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kStrikes, 0);
    notifyListeners();
  }

  Future<bool> deleteAccountAndReset({bool ownerUnlocked = false}) async {
    if (isOwner && !ownerUnlocked) {
      return false;
    }

    final prefs = await SharedPreferences.getInstance();
    if (currentUser != null) {
      final deletingOwner = currentUser!.isOwner;
      await authRepo.deleteAccount(
        currentUser!.id,
        callerIsOwner: deletingOwner && ownerUnlocked,
      );
      if (deletingOwner) {
        await securityService.clearOwnerPin();
      }
    } else {
      await prefs.clear();
    }

    currentUser = null;
    registeredAccounts = await authRepo.loadAccounts();
    ownerAccountId = await authRepo.loadOwnerAccountId();
    isHelperMode = false;
    _syncActiveUserFields(prefs);
    aiStrikes = 0;
    likedPostIds.clear();
    savedPostIds.clear();
    likedReelIds.clear();
    blockedThreadIds.clear();
    reportedIds.clear();
    _seedInitialData();
    notifyListeners();
    return true;
  }

  void _appendMessage(String threadId, ChatMessage msg) {
    threads = threads
        .map((t) => t.id == threadId
            ? t.copyWith(messages: [...t.messages, msg])
            : t)
        .toList();
    notifyListeners();
  }

  String _nowTime() {
    final now = DateTime.now();
    final h = now.hour > 12 ? now.hour - 12 : (now.hour == 0 ? 12 : now.hour);
    final m = now.minute.toString().padLeft(2, '0');
    final ap = now.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $ap';
  }

  String _todayDate() {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final d = DateTime.now();
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }
}
