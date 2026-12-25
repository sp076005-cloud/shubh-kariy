import '../models/app_models.dart';

class FilterResult {
  final bool isBlocked;
  final String reason;

  const FilterResult({required this.isBlocked, this.reason = ''});
}

/// Smart AI-style contact blocker for in-app DM chat.
/// Prevents sharing phone numbers, WhatsApp/Instagram handles, emails, or external links
/// so both Client and Helper stay safe inside Shubh Kariy.
class SafetyFilter {
  static const Map<String, String> _devanagariDigits = {
    '०': '0',
    '१': '1',
    '२': '2',
    '३': '3',
    '४': '4',
    '५': '5',
    '६': '6',
    '७': '7',
    '८': '8',
    '९': '9',
  };

  static const Set<String> _numberWords = {
    'zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine',
    'shunya', 'ek', 'do', 'teen', 'char', 'paanch', 'panch', 'chhe', 'che', 'saat',
    'sat', 'aath', 'ath', 'nau', 'no', 'das',
    'शून्य', 'एक', 'दो', 'तीन', 'चार', 'पांच', 'पाँच', 'छह', 'सात', 'आठ', 'नौ',
  };

  static final List<RegExp> _blockedContactPatterns = [
    RegExp(r'\b(whatsapp|whatsap|watsapp|whtsapp|wa\.me|wp\s*no|wp\s*number)\b', caseSensitive: false),
    RegExp(r'\b(instagram|insta|ig\s*id|insta\s*id|snapchat|telegram|t\.me|facebook|fb\s*id)\b', caseSensitive: false),
    RegExp(r'\b(call\s*me\s*at|call\s*karo\s*is\s*no|contact\s*me\s*outside|number\s*de|no\.?\s*bhejo|phone\s*number|mobile\s*number)\b', caseSensitive: false),
    RegExp(r'[\w\.\-]+@[\w\.\-]+\.\w{2,}', caseSensitive: false),
    RegExp(r'(https?://|www\.)\S+', caseSensitive: false),
  ];

  static final RegExp _upiOrAtHandle = RegExp(
    r'@[a-zA-Z0-9_\.]{3,}',
    caseSensitive: false,
  );

  static String _normalizeDigits(String input) {
    final buf = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      buf.write(_devanagariDigits[ch] ?? ch);
    }
    return buf.toString();
  }

  static FilterResult checkMessage(String rawText, AppLang lang) {
    final text = rawText.trim();
    if (text.isEmpty) return const FilterResult(isBlocked: false);

    final normalized = _normalizeDigits(text);

    // 1. Block 7+ continuous/separated digits (Indian phone numbers, +91, spaced tricks)
    final digitsOnly = normalized.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.length >= 8 &&
        RegExp(r'(\+?91[\s\-\.]?)?[6-9]\d{6,}|\d{9,}').hasMatch(digitsOnly)) {
      return FilterResult(
        isBlocked: true,
        reason: lang == AppLang.hi
            ? 'AI Safety Block: चैट में मोबाइल/फ़ोन नंबर भेजना सख़्त मना है। केवल इसी ऐप में चैट, ऑडियो/वीडियो कॉल या QR इस्तेमाल करें।'
            : 'AI Safety Block: Sharing phone numbers is blocked in chat. Please use in-app chat, audio/video call, or QR only.',
      );
    }

    // 2. Block spelled-out phone numbers (e.g. "nau aath saat che...")
    final words = normalized
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z\u0900-\u097f\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    int numWordCount = 0;
    for (final w in words) {
      if (_numberWords.contains(w)) numWordCount++;
    }
    if (numWordCount >= 5) {
      return FilterResult(
        isBlocked: true,
        reason: lang == AppLang.hi
            ? 'AI Safety Block: शब्दों में फ़ोन नंबर लिखना पकड़ा गया। सुरक्षा के लिए नंबर साझा करना बंद है।'
            : 'AI Safety Block: Spelled-out phone number detected. External contact sharing is restricted for safety.',
      );
    }

    // 3. Block WhatsApp, Instagram, links, emails, external contact keywords
    for (final pattern in _blockedContactPatterns) {
      if (pattern.hasMatch(normalized)) {
        return FilterResult(
          isBlocked: true,
          reason: lang == AppLang.hi
              ? 'AI Safety Block: WhatsApp, Instagram, ईमेल या बाहरी लिंक भेजना मना है। सभी बातचीत इसी ऐप में सुरक्षित रखें।'
              : 'AI Safety Block: Sharing WhatsApp, Instagram, email, or external links is blocked. Keep all conversation inside Shubh Kariy.',
        );
      }
    }

    // 4. Block @handles / raw UPI strings pasted inside plain text (must use QR card!)
    if (_upiOrAtHandle.hasMatch(normalized)) {
      return FilterResult(
        isBlocked: true,
        reason: lang == AppLang.hi
            ? 'AI Safety Block: चैट में @ID या नंबर न लिखें। पेमेंट के लिए नीचे "+" बटन से सुरक्षित QR कार्ड भेजें।'
            : 'AI Safety Block: Do not paste @IDs in text. Use the "+" button to share a verified QR card safely.',
      );
    }

    return const FilterResult(isBlocked: false);
  }
}
