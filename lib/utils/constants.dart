class AppConstants {
  // معلومات التطبيق
  static const String appName = 'بيت الادوات';
  static const String appVersion = '1.0.0';
  static const String appDescription = 'مجموعة أدوات متكاملة في تطبيق واحد';

  // أسماء الأدوات
  static const String scannerTool = 'ماسح المستندات';
  static const String calculatorTool = 'الحاسبة';
  static const String flashlightTool = 'المصباح';
  static const String compassTool = 'البوصلة';
  static const String rulerTool = 'المسطرة';
  static const String converterTool = 'محول الوحدات';
  static const String qrTool = 'ماسح QR';
  static const String imageToolsTool = 'أدوات الصور';
  static const String levelTool = 'الميزان';

  // إعدادات الإعلانات
  static const int interstitialAdInterval = 3; // عرض إعلان كل 3 استخدامات
  static const int adLoadTimeout = 10; // ثواني
}

class AdHelper {
  // Test IDs للتطوير (آمنة للاستخدام)
  static const String bannerAdTestId = 'ca-app-pub-3940256099942544/6300978111';
  static const String interstitialAdTestId = 'ca-app-pub-3940256099942544/1033173712';
  static const String rewardedAdTestId = 'ca-app-pub-3940256099942544/5224354917';

  // IDs الحقيقية - استبدلها بـ IDs الخاصة بك من AdMob
  static const String bannerAdRealId = 'ca-app-pub-6054043406436300~8006891914';
  static const String interstitialAdRealId = 'ca-app-pub-6054043406436300~8006891914';
  static const String rewardedAdRealId = 'ca-app-pub-6054043406436300~8006891914';

  // استخدم Test Mode أثناء التطوير
  // غيرها إلى false قبل النشر على Google Play
  static const bool isTestMode = true;

  // الحصول على الـ IDs المناسبة
  static String get bannerId => isTestMode ? bannerAdTestId : bannerAdRealId;
  static String get interstitialId => isTestMode ? interstitialAdTestId : interstitialAdRealId;
  static String get rewardedId => isTestMode ? rewardedAdTestId : rewardedAdRealId;
}

class StorageKeys {
  static const String toolUsageCount = 'tool_usage_count';
  static const String adShownCount = 'ad_shown_count';
  static const String firstLaunch = 'first_launch';
  static const String darkMode = 'dark_mode';
}