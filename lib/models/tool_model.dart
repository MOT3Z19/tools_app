import 'package:flutter/material.dart';

class Tool {
  final String id;
  final String name;
  final String description;
  final IconData icon;
  final Color color;
  final String route;
  final bool isPremium;

  Tool({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
    required this.route,
    this.isPremium = false,
  });

  // قائمة الأدوات المتاحة (محدثة مع أدوات جديدة)
  static List<Tool> getAllTools() {
    return [
      // === الأدوات الموجودة ===
      Tool(
        id: 'scanner',
        name: 'ماسح المستندات',
        description: 'مسح وتحويل المستندات لـ PDF',
        icon: Icons.document_scanner,
        color: const Color(0xFF00BCD4),
        route: '/scanner',
      ),
      Tool(
        id: 'calculator',
        name: 'الحاسبة',
        description: 'حاسبة علمية متقدمة',
        icon: Icons.calculate,
        color: const Color(0xFF9C27B0),
        route: '/calculator',
      ),
      Tool(
        id: 'medicine',
        name: 'الصيدلية',
        description: 'اسماء الادوية مع استخدامها',
        icon: Icons.medical_services_outlined,
        color: const Color(0xFF21EAA7),
        route: '/medicine',
      ),
      Tool(
        id: 'compass',
        name: 'البوصلة',
        description: 'بوصلة دقيقة واتجاه القبلة',
        icon: Icons.explore,
        color: const Color(0xFF3F51B5),
        route: '/compass',
      ),
      Tool(
        id: 'ruler',
        name: 'المسطرة',
        description: 'قياس الأطوال بدقة',
        icon: Icons.straighten,
        color: const Color(0xFFFF5722),
        route: '/ruler',
      ),
      Tool(
        id: 'converter',
        name: 'محول الوحدات',
        description: 'تحويل بين جميع الوحدات',
        icon: Icons.swap_horiz,
        color: const Color(0xFF4CAF50),
        route: '/converter',
      ),
      Tool(
        id: 'currency_converter',
        name: 'تحويل العملات',
        description: 'تحويل العملات بأسعار محدثة',
        icon: Icons.currency_exchange,
        color: const Color(0xFFFF9800),
        route: '/currency-converter',
      ),
      /* Tool(
        id: 'qr',
        name: 'ماسح QR',
        description: 'مسح وإنشاء رموز QR',
        icon: Icons.qr_code_scanner,
        color: const Color(0xFF009688),
        route: '/qr',
      ),*/
      Tool(
        id: 'image_tools',
        name: 'أدوات الصور',
        description: 'ضغط وتعديل الصور',
        icon: Icons.image,
        color: const Color(0xFFE91E63),
        route: '/image-tools',
      ),
      Tool(
        id: 'level',
        name: 'الميزان',
        description: 'ميزان مائي رقمي',
        icon: Icons.water_drop,
        color: const Color(0xFF795548),
        route: '/level',
      ),

      // === أدوات جديدة مقترحة ===

      // 1. مسجل الصوت
      Tool(
        id: 'voice_recorder',
        name: 'مسجل الصوت',
        description: 'تسجيل ملاحظات صوتية',
        icon: Icons.mic,
        color: const Color(0xFFF44336),
        route: '/voice-recorder',
      ),
      // تحميل الفيديوهات
      Tool(
        id: 'video_downloader',
        name: 'تحميل الفيديوهات',
        description: 'تحميل من يوتيوب ومواقع أخرى',
        icon: Icons.download,
        color: const Color(0xFFFF0000),
        route: '/video-downloader',
      ),

      // 2. عداد الخطوات
      Tool(
        id: 'step_counter',
        name: 'عداد الخطوات',
        description: 'تتبع خطواتك اليومية',
        icon: Icons.directions_walk,
        color: const Color(0xFF8BC34A),
        route: '/step-counter',
      ),

      // 3. مؤقت ومنبه
      /*      Tool(
        id: 'timer',
        name: 'المؤقت والمنبه',
        description: 'ضبط مؤقت أو منبه',
        icon: Icons.alarm,
        color: const Color(0xFFFF9800),
        route: '/timer',
      ),*/

      // 4. حاسبة العمر
      Tool(
        id: 'age_calculator',
        name: 'حاسبة العمر',
        description: 'احسب عمرك بالتفصيل',
        icon: Icons.cake,
        color: const Color(0xFFE91E63),
        route: '/age-calculator',
      ),

      // 5. مولد كلمات المرور
      Tool(
        id: 'password_generator',
        name: 'مولد كلمات السر',
        description: 'توليد كلمات مرور قوية',
        icon: Icons.password,
        color: const Color(0xFF607D8B),
        route: '/password-generator',
      ),

      // 6. حاسبة النسبة المئوية
      Tool(
        id: 'percentage_calculator',
        name: 'حاسبة النسبة',
        description: 'حساب النسب والخصومات',
        icon: Icons.percent,
        color: const Color(0xFF03A9F4),
        route: '/percentage-calculator',
      ),

      // 7. حاسبة BMI
      Tool(
        id: 'bmi_calculator',
        name: 'حاسبة الوزن المثالي',
        description: 'احسب مؤشر كتلة الجسم',
        icon: Icons.monitor_weight,
        color: const Color(0xFF4CAF50),
        route: '/bmi-calculator',
      ),

      // 8. قارئ ألوان
      /* Tool(
        id: 'color_picker',
        name: 'قارئ الألوان',
        description: 'التقاط وتحليل الألوان',
        icon: Icons.color_lens,
        color: const Color(0xFF9C27B0),
        route: '/color-picker',
      ),*/

      // 9. مقياس السرعة
      /*  Tool(
        id: 'speedometer',
        name: 'مقياس السرعة',
        description: 'قياس السرعة بدقة GPS',
        icon: Icons.speed,
        color: const Color(0xFFFF5722),
        route: '/speedometer',
      ),
*/
      // 10. حاسبة القروض
      /*  Tool(
        id: 'loan_calculator',
        name: 'حاسبة القروض',
        description: 'حساب الأقساط والفوائد',
        icon: Icons.account_balance,
        color: const Color(0xFF00BCD4),
        route: '/loan-calculator',
      ),*/

      // 13. محول التاريخ
      Tool(
        id: 'date_converter',
        name: 'محول التاريخ',
        description: 'تحويل بين التقويمات',
        icon: Icons.calendar_today,
        color: const Color(0xFF673AB7),
        route: '/date-converter',
      ),

      // 14. قارئ النصوص (OCR)
      /*   Tool(
        id: 'text_scanner',
        name: 'قارئ النصوص',
        description: 'استخراج نص من الصور',
        icon: Icons.text_fields,
        color: const Color(0xFF3F51B5),
        route: '/text-scanner',
      ),*/

      // 15. مراقب الإنترنت
      Tool(
        id: 'internet_monitor',
        name: 'مراقب الإنترنت',
        description: 'قياس سرعة الإنترنت',
        icon: Icons.wifi,
        color: const Color(0xFF00BCD4),
        route: '/internet-monitor',
      ),
    ];
  }

  // البحث عن أداة بالـ ID
  static Tool? getToolById(String id) {
    try {
      return getAllTools().firstWhere((tool) => tool.id == id);
    } catch (e) {
      return null;
    }
  }
}
