// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:my_tools_app_1/screens/bmi_calculator_screen.dart';
import 'package:my_tools_app_1/screens/calculator_screen.dart';
import 'package:my_tools_app_1/screens/compass_screen.dart';
import 'package:my_tools_app_1/screens/converter_screen.dart';
import 'package:my_tools_app_1/screens/currency_converter_screen.dart';
import 'package:my_tools_app_1/screens/dateConverterScreen.dart';
import 'package:my_tools_app_1/screens/drug_search_screen.dart';
import 'package:my_tools_app_1/screens/image_tools_screen.dart';
import 'package:my_tools_app_1/screens/internet_monitor_screen.dart';
import 'package:my_tools_app_1/screens/level_screen.dart';
import 'package:my_tools_app_1/screens/passwordGeneratorScreen.dart';
import 'package:my_tools_app_1/screens/percentage_calculator_screen.dart';
import 'package:my_tools_app_1/screens/ruler_screen.dart';
import 'package:my_tools_app_1/screens/scanner_screen.dart' show ScannerScreen;
import 'package:my_tools_app_1/screens/snake_screen.dart';
import 'package:my_tools_app_1/screens/step_counter_screen.dart';
import 'package:my_tools_app_1/screens/video_downloader_screen.dart';
import 'package:my_tools_app_1/screens/voiceRecorderScreen.dart';

import '../models/tool_model.dart';
import '../widgets/tool_card.dart';
import '../widgets/ad_banner_widget.dart';
import '../services/ad_service.dart';
import '../utils/colors.dart';
import '../utils/constants.dart';
import 'ageCalculatorScreen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<Tool> _tools = Tool.getAllTools();
  bool _showBannerAd = true;

  final Map<String, int> _priorityOrder = const {
    'scanner': 1,
    'calculator': 2,
    'converter': 3,
    'currency_converter': 4,
    'internet_monitor': 5,
    'percentage_calculator': 17,
    'age_calculator': 18,
    'bmi_calculator': 7,
    'medicine': 8,
    'ruler': 9,
    'level': 10,
    'image_tools': 11,
    'step_counter': 12,
    'password_generator': 13,
    'date_converter': 14,
    'compass': 15,
    'voice_recorder': 16,
    'video_downloader': 6,
  };

  List<Tool> get _orderedTools {
    final list = [..._tools];
    list.sort((a, b) {
      final aPriority = _priorityOrder[a.id] ?? 999;
      final bPriority = _priorityOrder[b.id] ?? 999;
      if (aPriority != bPriority) {
        return aPriority.compareTo(bPriority);
      }
      return a.name.compareTo(b.name);
    });
    return list;
  }

  @override
  void initState() {
    super.initState();
    // تهيئة الإعلانات بعد تأخير
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(seconds: 2), () {
        AdService.initialize();
      });
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  // التنقل للأداة المطلوبة
  void _navigateToTool(Tool tool) async {
    Widget? screen;

    switch (tool.id) {
      // === الأدوات الأساسية ===
      case 'scanner':
        screen = const ScannerScreen();
        break;
      case 'video_downloader':
        screen = const VideoDownloaderScreen();
        break;
      case 'calculator':
        screen = const CalculatorScreen();
        break;
      case 'medicine':
        screen = const DrugSearchScreen();
        break;
      case 'compass':
        screen = const CompassScreen();
        break;
      case 'ruler':
        screen = const RulerScreen();
        break;
      case 'converter':
        screen = const ConverterScreen();
        break;
      case 'currency_converter':
        screen = const CurrencyConverterScreen();
        break;
      case 'qr':
        // screen = const QRScannerScreen();
        break;
      case 'image_tools':
        screen = const ImageToolsScreen();
        break;
      case 'level':
        screen = const LevelScreen();
        break;

      // === الأدوات الجديدة ===
      case 'voice_recorder':
        screen = const VoiceRecorderScreen();
        break;
      case 'age_calculator':
        screen = const AgeCalculatorScreen();
        break;
      case 'password_generator':
        screen = const PasswordGeneratorScreen();
        break;
      case 'timer':
        // screen = const TimerScreen();
        break;
      case 'percentage_calculator':
        screen = const PercentageCalculatorScreen();
        break;
      case 'bmi_calculator':
        screen = const IdealWeightScreen();
        break;
      case 'internet_monitor':
        screen = const InternetMonitorScreen();
        break;
      case 'date_converter':
        screen = const DateConverterScreen();
        break;
      case 'step_counter':
        screen = const StepCounterScreen();
        break;

      default:
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('هذه الأداة قيد التطوير')));
        return;
    }

    if (screen != null) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => screen!),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.construction, color: Colors.white),
            const SizedBox(width: 8),
            Text(
              AppConstants.appName,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        ),
        elevation: 0,
        actions: [
          // زر البحث
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white),
            onPressed: () {
              _showSearchDialog();
            },
          ),
          // زر المعلومات
          IconButton(
            icon: const Icon(Icons.info_outline, color: Colors.white),
            onPressed: () {
              _showAboutDialog();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // المحتوى الرئيسي
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // عنوان ترحيبي
                  Text(
                    'مرحباً بك! 👋',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'الأدوات مرتبة حسب الأهمية والأولوية (${_tools.length})',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // شبكة الأدوات
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.92,
                        ),
                    itemCount: _orderedTools.length,
                    itemBuilder: (context, index) {
                      final tool = _orderedTools[index];
                      return ToolCard(
                        tool: tool,
                        onTap: () => _navigateToTool(tool),
                      );
                    },
                  ),

                  // مسافة قبل الإعلان
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),

          // ✅ إعلان Banner فقط في الأسفل
          if (_showBannerAd)
            Container(
              color: Colors.grey.shade50,
              child: AdBannerWidget(
                margin: const EdgeInsets.symmetric(vertical: 0),
                showCloseButton: true,
                autoRefresh: true,
                refreshInterval: 90,
              ),
            ),
        ],
      ),
    );
  }

  // حوار معلومات التطبيق
  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.construction, color: AppColors.primary),
            const SizedBox(width: 8),
            Text(AppConstants.appName),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppConstants.appDescription,
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            _buildInfoRow(Icons.verified, 'الإصدار', AppConstants.appVersion),
            const SizedBox(height: 8),
            _buildInfoRow(Icons.apps, 'عدد الأدوات', '${_tools.length}'),
            const SizedBox(height: 8),
            _buildInfoRow(Icons.check_circle, 'الحالة', 'متاح مجاناً'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('حسناً'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  // حوار البحث
  void _showSearchDialog() {
    showDialog(
      context: context,
      builder: (context) {
        String searchQuery = '';
        return StatefulBuilder(
          builder: (context, setState) {
            // البحث الذكي المحسن
            final filteredTools =
                _tools.where((tool) {
                  if (searchQuery.isEmpty) return true;

                  // 1. البحث بالاسم
                  bool nameMatch = _normalizeText(
                    tool.name,
                  ).contains(_normalizeText(searchQuery));

                  // 2. البحث بالوصف
                  bool descMatch = _normalizeText(
                    tool.description,
                  ).contains(_normalizeText(searchQuery));

                  // 3. البحث بالكلمات المفتاحية (يمكن إضافتها في مودل الأداة)
                  bool keywordMatch = false;

                  return nameMatch || descMatch || keywordMatch;
                }).toList()..sort((a, b) {
                  // ترتيب حسب مدى التطابق (الاسم أولاً)
                  bool aNameMatch = _normalizeText(
                    a.name,
                  ).contains(_normalizeText(searchQuery));
                  bool bNameMatch = _normalizeText(
                    b.name,
                  ).contains(_normalizeText(searchQuery));

                  if (aNameMatch && !bNameMatch) return -1;
                  if (!aNameMatch && bNameMatch) return 1;
                  return a.name.compareTo(b.name);
                });

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text('البحث عن أداة'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      autofocus: true,
                      decoration: InputDecoration(
                        hintText: 'ابحث عن أداة...',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        suffixIcon: searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  setState(() {
                                    searchQuery = '';
                                  });
                                },
                              )
                            : null,
                      ),
                      onChanged: (value) {
                        setState(() {
                          searchQuery = value;
                        });
                      },
                    ),
                    const SizedBox(height: 16),

                    // مؤشر عدد النتائج
                    if (searchQuery.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 4,
                          horizontal: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${filteredTools.length} نتيجة',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),

                    SizedBox(
                      width: double.maxFinite,
                      height: 350, // زيادة الارتفاع قليلاً
                      child: filteredTools.isEmpty && searchQuery.isNotEmpty
                          ? _buildNoResults(searchQuery)
                          : ListView.builder(
                              shrinkWrap: true,
                              itemCount: filteredTools.length,
                              itemBuilder: (context, index) {
                                final tool = filteredTools[index];
                                return _buildSearchResultItem(
                                  tool,
                                  searchQuery,
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
              actions: [],
            );
          },
        );
      },
    );
  }

  // دالة لتطبيع النص للبحث (إزالة التشكيل والحروف الخاصة)
  String _normalizeText(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[ًٌٍَُِّْـ]'), '') // إزالة التشكيل
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .trim();
  }

  // عنصر نتيجة بحث مخصص
  Widget _buildSearchResultItem(Tool tool, String searchQuery) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                tool.color.withOpacity(0.3),
                tool.color.withOpacity(0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(tool.icon, color: tool.color, size: 24),
        ),
        title: _buildHighlightedText(tool.name, searchQuery),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              tool.description,
              style: const TextStyle(fontSize: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
          ],
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: Colors.grey,
        ),
        onTap: () {
          Navigator.pop(context);
          _navigateToTool(tool);
        },
      ),
    );
  }

  // تنسيق النص مع تمييز نتائج البحث
  Widget _buildHighlightedText(String text, String query) {
    if (query.isEmpty) return Text(text);

    final normalizedText = _normalizeText(text);
    final normalizedQuery = _normalizeText(query);

    if (!normalizedText.contains(normalizedQuery)) {
      return Text(text);
    }

    final index = normalizedText.indexOf(normalizedQuery);
    final endIndex = index + normalizedQuery.length;

    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: text.substring(0, index),
            style: const TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.normal,
            ),
          ),
          TextSpan(
            text: text.substring(index, endIndex),
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
              backgroundColor: AppColors.primary.withOpacity(0.1),
            ),
          ),
          TextSpan(
            text: text.substring(endIndex),
            style: const TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  // واجهة عندما لا توجد نتائج
  Widget _buildNoResults(String query) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 60, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            'لا توجد نتائج لـ "$query"',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'حاول البحث بكلمات أخرى أو مصطلحات مختلفة',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: [
              // اقتراحات للبحث
              _buildSuggestionChip('آلة حاسبة'),
              _buildSuggestionChip('محول'),
              _buildSuggestionChip('عداد'),
            ],
          ),
        ],
      ),
    );
  }

  // شريحة اقتراح البحث
  Widget _buildSuggestionChip(String suggestion) {
    return ActionChip(
      avatar: const Icon(Icons.search, size: 14),
      label: Text(suggestion),
      onPressed: () {
        // يمكنك إضافة منطق للبحث التلقائي هنا
      },
      backgroundColor: AppColors.primary.withOpacity(0.1),
      labelStyle: TextStyle(color: AppColors.primary, fontSize: 12),
    );
  }

  // حوار قريباً
  void _showComingSoonDialog(String toolName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.construction, size: 60, color: AppColors.primary),
            const SizedBox(height: 16),
            Text(
              'قريباً!',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'أداة "$toolName" قيد التطوير\nوستكون متاحة قريباً',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('حسناً'),
          ),
        ],
      ),
    );
  }
}
