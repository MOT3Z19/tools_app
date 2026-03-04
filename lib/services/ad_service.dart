// lib/services/ad_service.dart
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdService {
  static final AdService _instance = AdService._internal();
  factory AdService() => _instance;
  AdService._internal();

  bool _isAdInitialized = false;

  // تهيئة الإعلانات فقط مرة واحدة
  static Future<void> initialize() async {
    if (_instance._isAdInitialized) return;

    try {
      await MobileAds.instance.initialize();
      _instance._isAdInitialized = true;
      print('✅ AdMob Initialized Successfully');
    } catch (e) {
      print('❌ Failed to initialize AdMob: $e');
    }
  }

  // تنظيف الموارد
  void dispose() {}

  // التحقق من التهيئة
  bool get isInitialized => _isAdInitialized;
}