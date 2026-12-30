import '../models/app_models.dart';

/// Future-ready multi-language structure.
/// Primary languages: Hindi (hi) and English (en).
/// Prepared structure for future expansion: Arabic (ar), French (fr),
/// Italian (it), Chinese (zh).
enum FutureAppLocale { hi, en, ar, fr, it, zh }

class LocalizationService {
  LocalizationService._();

  static FutureAppLocale fromAppLang(AppLang lang) =>
      lang == AppLang.hi ? FutureAppLocale.hi : FutureAppLocale.en;

  static String localeDisplayName(FutureAppLocale locale) {
    switch (locale) {
      case FutureAppLocale.hi:
        return 'हिन्दी';
      case FutureAppLocale.en:
        return 'English';
      case FutureAppLocale.ar:
        return 'العربية (Coming Soon)';
      case FutureAppLocale.fr:
        return 'Français (Coming Soon)';
      case FutureAppLocale.it:
        return 'Italiano (Coming Soon)';
      case FutureAppLocale.zh:
        return '中文 (Coming Soon)';
    }
  }

  /// Centralized dictionary for Phase 1 & extensible future locales.
  static const Map<String, Map<FutureAppLocale, String>> _strings = {
    'app_name': {
      FutureAppLocale.hi: 'Shubh Kariy',
      FutureAppLocale.en: 'Shubh Kariy',
      FutureAppLocale.ar: 'Shubh Kariy',
      FutureAppLocale.fr: 'Shubh Kariy',
      FutureAppLocale.it: 'Shubh Kariy',
      FutureAppLocale.zh: 'Shubh Kariy',
    },
    'owner_badge': {
      FutureAppLocale.hi: 'ऐप ओनर (Single Admin)',
      FutureAppLocale.en: 'App Owner (Single Admin)',
    },
    'support_feedback_prompt': {
      FutureAppLocale.hi: 'अपनी राय / सुझाव भेजें (वैकल्पिक)',
      FutureAppLocale.en: 'Apni ray / suggestion bhejein (optional)',
    },
  };

  static String text(
    String key,
    AppLang lang, {
    required String hi,
    required String en,
  }) {
    final locale = fromAppLang(lang);
    return _strings[key]?[locale] ?? (lang == AppLang.hi ? hi : en);
  }
}
