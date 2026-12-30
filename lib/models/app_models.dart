import 'package:material_ui/material_ui.dart';

enum AppLang { hi, en }

enum AccountRole { owner, user, helper }

enum SevaCategory { tree, food, animal, clean, custom }

enum ChatMsgType {
  text,
  systemWarning,
  shopQr,
  bill,
  dealCard,
  liveProof,
  supportQr,
}

class UserAccount {
  final String id;
  final String name;
  final String handle;
  final String? phone;
  final String? email;
  final String city;
  final String bio;
  final String? localAvatarPath;
  final AccountRole role;
  final String createdAtIso;

  const UserAccount({
    required this.id,
    required this.name,
    required this.handle,
    this.phone,
    this.email,
    required this.city,
    required this.bio,
    this.localAvatarPath,
    required this.role,
    required this.createdAtIso,
  });

  bool get isOwner => role == AccountRole.owner;

  UserAccount copyWith({
    String? name,
    String? handle,
    String? phone,
    String? email,
    String? city,
    String? bio,
    String? localAvatarPath,
    AccountRole? role,
  }) =>
      UserAccount(
        id: id,
        name: name ?? this.name,
        handle: handle ?? this.handle,
        phone: phone ?? this.phone,
        email: email ?? this.email,
        city: city ?? this.city,
        bio: bio ?? this.bio,
        localAvatarPath: localAvatarPath ?? this.localAvatarPath,
        role: role ?? this.role,
        createdAtIso: createdAtIso,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'handle': handle,
        'phone': phone,
        'email': email,
        'city': city,
        'bio': bio,
        'localAvatarPath': localAvatarPath,
        'role': role.name,
        'createdAtIso': createdAtIso,
      };

  factory UserAccount.fromJson(Map<String, dynamic> json) {
    final roleName = json['role'] as String? ?? 'user';
    final parsedRole = AccountRole.values.firstWhere(
      (r) => r.name == roleName,
      orElse: () => AccountRole.user,
    );
    return UserAccount(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Shubh Member',
      handle: json['handle'] as String? ?? '@shubh_member',
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      city: json['city'] as String? ?? 'Jaipur, Rajasthan',
      bio: json['bio'] as String? ?? '',
      localAvatarPath: json['localAvatarPath'] as String?,
      role: parsedRole,
      createdAtIso:
          json['createdAtIso'] as String? ?? DateTime.now().toIso8601String(),
    );
  }
}

class SupportQrConfig {
  final String upiId;
  final String payeeName;
  final String updatedAtIso;
  final String updatedByUserId;

  const SupportQrConfig({
    required this.upiId,
    required this.payeeName,
    required this.updatedAtIso,
    required this.updatedByUserId,
  });

  Map<String, dynamic> toJson() => {
        'upiId': upiId,
        'payeeName': payeeName,
        'updatedAtIso': updatedAtIso,
        'updatedByUserId': updatedByUserId,
      };

  factory SupportQrConfig.fromJson(Map<String, dynamic> json) => SupportQrConfig(
        upiId: json['upiId'] as String? ?? 'shubhkariy.support@upi',
        payeeName: json['payeeName'] as String? ?? 'Shubh Kariy App Support',
        updatedAtIso:
            json['updatedAtIso'] as String? ?? DateTime.now().toIso8601String(),
        updatedByUserId: json['updatedByUserId'] as String? ?? '',
      );
}

class DonationFeedback {
  static const int maxLength = 200;

  final String id;
  final String message;
  final bool isAnonymous;
  final String? senderName;
  final String? senderHandle;
  final String createdAtIso;

  const DonationFeedback({
    required this.id,
    required this.message,
    required this.isAnonymous,
    this.senderName,
    this.senderHandle,
    required this.createdAtIso,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'message': message,
        'isAnonymous': isAnonymous,
        'senderName': senderName,
        'senderHandle': senderHandle,
        'createdAtIso': createdAtIso,
      };

  factory DonationFeedback.fromJson(Map<String, dynamic> json) =>
      DonationFeedback(
        id: json['id'] as String? ?? '',
        message: json['message'] as String? ?? '',
        isAnonymous: json['isAnonymous'] as bool? ?? true,
        senderName: json['senderName'] as String?,
        senderHandle: json['senderHandle'] as String?,
        createdAtIso:
            json['createdAtIso'] as String? ?? DateTime.now().toIso8601String(),
      );
}

class OccasionItem {
  final String id;
  final String hi;
  final String en;
  final String emoji;

  const OccasionItem({
    required this.id,
    required this.hi,
    required this.en,
    required this.emoji,
  });

  String label(AppLang lang) => lang == AppLang.hi ? hi : en;
}

class PlantVariety {
  final String id;
  final String nameHi;
  final String nameEn;
  final int minPrice;
  final int maxPrice;
  final String bestPlace;
  final IconData icon;

  const PlantVariety({
    required this.id,
    required this.nameHi,
    required this.nameEn,
    required this.minPrice,
    required this.maxPrice,
    required this.bestPlace,
    required this.icon,
  });

  String name(AppLang lang) => lang == AppLang.hi ? nameHi : nameEn;
  String get priceRange => '₹$minPrice – ₹$maxPrice';
}

class SevaStory {
  final String id;
  final String userName;
  final String handle;
  final String imageAsset;
  final String? localImagePath;
  final String caption;
  final String location;
  final String timeAgo;
  final bool isVerified;
  final bool isViewed;

  const SevaStory({
    required this.id,
    required this.userName,
    required this.handle,
    required this.imageAsset,
    this.localImagePath,
    required this.caption,
    required this.location,
    required this.timeAgo,
    this.isVerified = true,
    this.isViewed = false,
  });

  SevaStory copyWith({bool? isViewed}) => SevaStory(
        id: id,
        userName: userName,
        handle: handle,
        imageAsset: imageAsset,
        localImagePath: localImagePath,
        caption: caption,
        location: location,
        timeAgo: timeAgo,
        isVerified: isVerified,
        isViewed: isViewed ?? this.isViewed,
      );
}

class SevaPost {
  final String id;
  final String authorName;
  final String authorHandle;
  final String location;
  final String imageAsset;
  final String? localImagePath;
  final String caption;
  final String occasion;
  final SevaCategory category;
  final String timeAgo;
  final int likes;
  final List<String> comments;
  final bool isVerified;
  final bool isSponsored;
  final String? sponsorCta;
  final String? gpsStamp;

  const SevaPost({
    required this.id,
    required this.authorName,
    required this.authorHandle,
    required this.location,
    required this.imageAsset,
    this.localImagePath,
    required this.caption,
    required this.occasion,
    required this.category,
    required this.timeAgo,
    required this.likes,
    this.comments = const [],
    this.isVerified = true,
    this.isSponsored = false,
    this.sponsorCta,
    this.gpsStamp,
  });

  SevaPost copyWith({List<String>? comments}) => SevaPost(
        id: id,
        authorName: authorName,
        authorHandle: authorHandle,
        location: location,
        imageAsset: imageAsset,
        localImagePath: localImagePath,
        caption: caption,
        occasion: occasion,
        category: category,
        timeAgo: timeAgo,
        likes: likes,
        comments: comments ?? this.comments,
        isVerified: isVerified,
        isSponsored: isSponsored,
        sponsorCta: sponsorCta,
        gpsStamp: gpsStamp,
      );
}

class SevaReel {
  final String id;
  final String creatorName;
  final String handle;
  final String imageAsset;
  final String caption;
  final String location;
  final String audioName;
  final SevaCategory category;
  final int likes;
  final int comments;
  final bool isSponsored;
  final String? sponsorBrand;

  const SevaReel({
    required this.id,
    required this.creatorName,
    required this.handle,
    required this.imageAsset,
    required this.caption,
    required this.location,
    required this.audioName,
    required this.category,
    required this.likes,
    required this.comments,
    this.isSponsored = false,
    this.sponsorBrand,
  });
}

class HelperProfile {
  final String id;
  final String name;
  final String handle;
  final String city;
  final String area;
  final double rating;
  final int completedSeva;
  final String distanceKm;
  final String specialty;
  final bool online;
  final String avatarAsset;
  final double lat;
  final double lng;

  const HelperProfile({
    required this.id,
    required this.name,
    required this.handle,
    required this.city,
    required this.area,
    required this.rating,
    required this.completedSeva,
    required this.distanceKm,
    required this.specialty,
    required this.online,
    required this.avatarAsset,
    this.lat = 26.9124,
    this.lng = 75.7873,
  });
}

class SevaLocationSpot {
  final String id;
  final String name;
  final String city;
  final String area;
  final SevaCategory category;
  final double lat;
  final double lng;
  final String bestForHi;
  final String bestForEn;
  final String imageAsset;
  final String nearestHelperId;
  final bool verifiedSpot;

  const SevaLocationSpot({
    required this.id,
    required this.name,
    required this.city,
    required this.area,
    required this.category,
    required this.lat,
    required this.lng,
    required this.bestForHi,
    required this.bestForEn,
    required this.imageAsset,
    required this.nearestHelperId,
    this.verifiedSpot = true,
  });

  String bestFor(AppLang lang) => lang == AppLang.hi ? bestForHi : bestForEn;
}

class ChatMessage {
  final String id;
  final bool fromMe;
  final ChatMsgType type;
  final String text;
  final String time;
  final String? upiId;
  final String? payeeName;
  final int? amount;
  final String? dealStatus; // pending, accepted, declined
  final String? imageAsset;
  final String? localImagePath;
  final String? gpsStamp;

  const ChatMessage({
    required this.id,
    required this.fromMe,
    required this.type,
    required this.text,
    required this.time,
    this.upiId,
    this.payeeName,
    this.amount,
    this.dealStatus,
    this.imageAsset,
    this.localImagePath,
    this.gpsStamp,
  });

  ChatMessage copyWith({String? dealStatus}) => ChatMessage(
        id: id,
        fromMe: fromMe,
        type: type,
        text: text,
        time: time,
        upiId: upiId,
        payeeName: payeeName,
        amount: amount,
        dealStatus: dealStatus ?? this.dealStatus,
        imageAsset: imageAsset,
        localImagePath: localImagePath,
        gpsStamp: gpsStamp,
      );
}

class ChatThread {
  final String id;
  final String helperId;
  final String helperName;
  final String helperHandle;
  final String avatarAsset;
  final String location;
  final String occasion;
  final SevaCategory category;
  final String orderSummary;
  final String orderStatus;
  final bool isOnline;
  final int unreadCount;
  final int? agreedServiceFee;
  final List<ChatMessage> messages;

  const ChatThread({
    required this.id,
    required this.helperId,
    required this.helperName,
    required this.helperHandle,
    required this.avatarAsset,
    required this.location,
    required this.occasion,
    required this.category,
    required this.orderSummary,
    required this.orderStatus,
    required this.isOnline,
    this.unreadCount = 0,
    this.agreedServiceFee,
    required this.messages,
  });

  ChatThread copyWith({
    String? orderStatus,
    int? unreadCount,
    int? agreedServiceFee,
    List<ChatMessage>? messages,
  }) =>
      ChatThread(
        id: id,
        helperId: helperId,
        helperName: helperName,
        helperHandle: helperHandle,
        avatarAsset: avatarAsset,
        location: location,
        occasion: occasion,
        category: category,
        orderSummary: orderSummary,
        orderStatus: orderStatus ?? this.orderStatus,
        isOnline: isOnline,
        unreadCount: unreadCount ?? this.unreadCount,
        agreedServiceFee: agreedServiceFee ?? this.agreedServiceFee,
        messages: messages ?? this.messages,
      );
}

class CertificateItem {
  final String id;
  final String dedicatedTo;
  final String occasion;
  final String sevaDetails;
  final String location;
  final String helperName;
  final String dateText;
  final String imageAsset;
  final String? localImagePath;

  const CertificateItem({
    required this.id,
    required this.dedicatedTo,
    required this.occasion,
    required this.sevaDetails,
    required this.location,
    required this.helperName,
    required this.dateText,
    required this.imageAsset,
    this.localImagePath,
  });
}

String categoryLabel(SevaCategory cat, AppLang lang) {
  switch (cat) {
    case SevaCategory.tree:
      return lang == AppLang.hi ? 'पेड़-पौधे सेवा' : 'Tree Planting';
    case SevaCategory.food:
      return lang == AppLang.hi ? 'गरीब भोजन व मदद' : 'Food & Aid Seva';
    case SevaCategory.animal:
      return lang == AppLang.hi ? 'पशु-पक्षी सेवा' : 'Animal Care';
    case SevaCategory.clean:
      return lang == AppLang.hi ? 'सफाई अभियान' : 'Cleanliness Drive';
    case SevaCategory.custom:
      return lang == AppLang.hi ? 'अन्य शुभ कार्य' : 'Custom Shubh Kariy';
  }
}

IconData categoryIcon(SevaCategory cat) {
  switch (cat) {
    case SevaCategory.tree:
      return Icons.park_rounded;
    case SevaCategory.food:
      return Icons.volunteer_activism_rounded;
    case SevaCategory.animal:
      return Icons.pets_rounded;
    case SevaCategory.clean:
      return Icons.cleaning_services_rounded;
    case SevaCategory.custom:
      return Icons.auto_awesome_rounded;
  }
}

const List<OccasionItem> kOccasions = [
  OccasionItem(id: 'birthday', hi: 'जन्मदिन', en: 'Birthday', emoji: '🎂'),
  OccasionItem(id: 'anniversary', hi: 'सालगिरह', en: 'Anniversary', emoji: '💐'),
  OccasionItem(id: 'baby', hi: 'नन्हे मेहमान की खुशी', en: 'Baby Birth', emoji: '👶'),
  OccasionItem(id: 'wedding', hi: 'शादी / शुभ विवाह', en: 'Wedding', emoji: '💍'),
  OccasionItem(id: 'punyatithi', hi: 'पुण्यतिथि', en: 'Punyatithi', emoji: '🪔'),
  OccasionItem(id: 'parents', hi: 'माता-पिता के नाम', en: 'For Parents', emoji: '🙏'),
  OccasionItem(id: 'festival', hi: 'त्यौहार / पर्व', en: 'Festival', emoji: '✨'),
  OccasionItem(id: 'any', hi: 'अन्य शुभ कार्य', en: 'Any Good Deed', emoji: '🌿'),
];

const List<PlantVariety> kPlantVarieties = [
  PlantVariety(
    id: 'tulsi',
    nameHi: 'तुलसी (Tulsi)',
    nameEn: 'Tulsi (Holy Basil)',
    minPrice: 30,
    maxPrice: 60,
    bestPlace: 'Temple / Home / Park',
    icon: Icons.eco_rounded,
  ),
  PlantVariety(
    id: 'neem',
    nameHi: 'नीम (Neem)',
    nameEn: 'Neem Tree',
    minPrice: 80,
    maxPrice: 150,
    bestPlace: 'Public Park / School',
    icon: Icons.park_rounded,
  ),
  PlantVariety(
    id: 'peepal',
    nameHi: 'पीपल (Peepal)',
    nameEn: 'Peepal Tree',
    minPrice: 90,
    maxPrice: 180,
    bestPlace: 'Open Ground / Temple',
    icon: Icons.nature_rounded,
  ),
  PlantVariety(
    id: 'ashoka',
    nameHi: 'अशोक (Ashoka)',
    nameEn: 'Ashoka Tree',
    minPrice: 100,
    maxPrice: 220,
    bestPlace: 'Garden / Colony Road',
    icon: Icons.forest_rounded,
  ),
  PlantVariety(
    id: 'mango',
    nameHi: 'आम (Mango)',
    nameEn: 'Mango Sapling',
    minPrice: 150,
    maxPrice: 320,
    bestPlace: 'Farm / School / Park',
    icon: Icons.yard_rounded,
  ),
  PlantVariety(
    id: 'guava',
    nameHi: 'अमरूद (Guava)',
    nameEn: 'Guava Plant',
    minPrice: 120,
    maxPrice: 240,
    bestPlace: 'Community Garden',
    icon: Icons.grass_rounded,
  ),
  PlantVariety(
    id: 'banyan',
    nameHi: 'बरगद (Banyan)',
    nameEn: 'Banyan Tree',
    minPrice: 140,
    maxPrice: 280,
    bestPlace: 'Village Ground / Park',
    icon: Icons.nature_people_rounded,
  ),
  PlantVariety(
    id: 'rose',
    nameHi: 'गुलाब / फूल पौधे',
    nameEn: 'Rose / Flowering Plant',
    minPrice: 50,
    maxPrice: 130,
    bestPlace: 'Park / Hospital Lawn',
    icon: Icons.local_florist_rounded,
  ),
];
