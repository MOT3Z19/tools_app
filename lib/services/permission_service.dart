import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  // طلب إذن الكاميرا
  static Future<bool> requestCameraPermission() async {
    final status = await Permission.camera.request();
    return status.isGranted;
  }

  // التحقق من إذن الكاميرا
  static Future<bool> checkCameraPermission() async {
    final status = await Permission.camera.status;
    return status.isGranted;
  }

  // طلب إذن التخزين
  static Future<bool> requestStoragePermission() async {
    final status = await Permission.storage.request();
    return status.isGranted;
  }

  // التحقق من إذن التخزين
  static Future<bool> checkStoragePermission() async {
    final status = await Permission.storage.status;
    return status.isGranted;
  }

  // طلب إذن الموقع
  static Future<bool> requestLocationPermission() async {
    final status = await Permission.location.request();
    return status.isGranted;
  }

  // التحقق من إذن الموقع
  static Future<bool> checkLocationPermission() async {
    final status = await Permission.location.status;
    return status.isGranted;
  }

  // طلب إذن الصور
  static Future<bool> requestPhotosPermission() async {
    final status = await Permission.photos.request();
    return status.isGranted;
  }

  // طلب جميع الأذونات الضرورية
  static Future<Map<Permission, PermissionStatus>> requestAllPermissions() async {
    return await [
      Permission.camera,
      Permission.storage,
      Permission.location,
      Permission.photos,
    ].request();
  }

  // فتح إعدادات التطبيق
  static Future<void> openAppSettings() async {
    await openAppSettings();
  }

  // التحقق من رفض الإذن بشكل دائم
  static Future<bool> isPermissionPermanentlyDenied(Permission permission) async {
    final status = await permission.status;
    return status.isPermanentlyDenied;
  }
}