// ملف: video_downloader_screen.dart
import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../utils/colors.dart';
import '../widgets/ad_banner_widget.dart';

class VideoDownloaderScreen extends StatefulWidget {
  const VideoDownloaderScreen({super.key});

  @override
  State<VideoDownloaderScreen> createState() => _VideoDownloaderScreenState();
}

class _VideoDownloaderScreenState extends State<VideoDownloaderScreen> {
  final TextEditingController _urlController = TextEditingController();
  final YoutubeExplode _yt = YoutubeExplode();

  bool _isLoading = false;
  bool _isDownloading = false;
  double _downloadProgress = 0.0;
  String? _videoTitle;
  String? _videoThumbnail;
  String? _videoDuration;
  String? _videoId;
  String? _selectedPlatform;
  List<VideoQuality> _availableQualities = [];
  VideoQuality? _selectedQuality;
  bool _showVideoInfo = false;
  List<DownloadedVideo> _downloadHistory = [];

  // مواقع خدمات التحميل الموصى بها
  final Map<String, Map<String, dynamic>> _downloaderServices = {
    'YouTube': {
      'name': 'YouTube Direct',
      'description': 'تحميل مباشر من التطبيق',
      'color': Colors.red,
    },
    'Facebook': {
      'url': 'https://getmyfb.com',
      'name': 'GetMyFB',
      'description': 'أفضل موقع لتحميل فيديوهات الفيسبوك',
      'color': Color(0xFF1877F2),
    },
    'Instagram': {
      'url': 'https://www.save-free.com/ar/video-downloader/',
      'name': 'FastDL',
      'description': 'يدعم تحميل الريلات والستوريات',
      'color': Color(0xFFE4405F),
    },
    'TikTok': {
      'url': 'https://snaptik.app',
      'name': 'SnapTik',
      'description': 'بدون علامة مائية وبجودة عالية',
      'color': Colors.black,
    },
    'Twitter': {
      'url': 'https://twitsave.com',
      'name': 'TwitSave',
      'description': 'يدعم تحميل فيديوهات تويتر',
      'color': Color(0xFF1DA1F2),
    },
    'Vimeo': {
      'url': 'https://vimeodownloader.com',
      'name': 'Vimeo Downloader',
      'description': 'مخصص لتحميل فيديوهات Vimeo',
      'color': Color(0xFF1AB7EA),
    },
    'Dailymotion': {
      'url': 'https://ddownr.com',
      'name': 'DDownr',
      'description': 'أداة متخصصة لـ Dailymotion',
      'color': Color(0xFF0066DC),
    },
    'عام': {
      'url': 'https://getvideo.org',
      'name': 'GetVideo',
      'description': 'يدعم أكثر من 1000 موقع',
      'color': Colors.grey,
    },
  };

  final List<PlatformInfo> _supportedPlatforms = [
    PlatformInfo('YouTube', Icons.play_circle, Colors.red, ['youtube.com', 'youtu.be'], true),
    PlatformInfo('Facebook', Icons.facebook, Color(0xFF1877F2), ['facebook.com', 'fb.watch'], false),
    PlatformInfo('Instagram', Icons.camera_alt, Color(0xFFE4405F), ['instagram.com', 'instagr.am'], false),
    PlatformInfo('TikTok', Icons.music_note, Colors.black, ['tiktok.com', 'vm.tiktok.com'], false),
    PlatformInfo('Twitter', Icons.edit_note, Color(0xFF1DA1F2), ['twitter.com', 'x.com', 't.co'], false),
    PlatformInfo('Vimeo', Icons.videocam, Color(0xFF1AB7EA), ['vimeo.com'], false),
    PlatformInfo('Dailymotion', Icons.play_arrow, Color(0xFF0066DC), ['dailymotion.com'], false),
    PlatformInfo('عام', Icons.cloud_download, Colors.grey, [], false),
  ];

  @override
  void initState() {
    super.initState();
    _loadSavedState();
  }

  @override
  void dispose() {
    _saveState();
    _urlController.dispose();
    _yt.close();
    super.dispose();
  }

  Future<void> _saveState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_url', _urlController.text);
    final historyJson = _downloadHistory.map((v) => v.toJson()).toList();
    await prefs.setString('download_history', jsonEncode(historyJson));
    if (_selectedPlatform != null) {
      await prefs.setString('selected_platform', _selectedPlatform!);
    }
  }

  Future<void> _loadSavedState() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      final lastUrl = prefs.getString('last_url');
      if (lastUrl != null && lastUrl.isNotEmpty) {
        _urlController.text = lastUrl;
      }
      final historyString = prefs.getString('download_history');
      if (historyString != null) {
        try {
          final List<dynamic> historyJson = jsonDecode(historyString);
          _downloadHistory = historyJson
              .map((json) => DownloadedVideo.fromJson(json))
              .toList();
        } catch (e) {
          _downloadHistory = [];
        }
      }
      _selectedPlatform = prefs.getString('selected_platform');
    });
  }

  Future<void> _pasteFromClipboard() async {
    try {
      final clipboardData = await Clipboard.getData('text/plain');
      if (clipboardData != null && clipboardData.text != null) {
        setState(() {
          _urlController.text = clipboardData.text!.trim();
          _detectPlatform(clipboardData.text!);
        });
      }
    } catch (e) {
      _showSnackBar('❌ خطأ في لصق الرابط', isError: true);
    }
  }

  bool _isValidUrl(String url) {
    try {
      final uri = Uri.parse(url);
      return uri.hasScheme && (uri.scheme == 'http' || uri.scheme == 'https');
    } catch (e) {
      return false;
    }
  }

  bool _containsSupportedDomain(String url) {
    for (var platform in _supportedPlatforms) {
      for (var domain in platform.domains) {
        if (url.contains(domain)) {
          return true;
        }
      }
    }
    return false;
  }

  void _detectPlatform(String url) {
    // إذا كان الرابط غير صالح
    if (!_isValidUrl(url)) {
      setState(() {
        _selectedPlatform = null;
      });
      return;
    }

    // إذا كان الرابط لا يحتوي على نطاق مدعوم
    if (!_containsSupportedDomain(url)) {
      setState(() {
        _selectedPlatform = 'عام';
      });
      return;
    }

    // اكتشاف المنصة
    for (var platform in _supportedPlatforms) {
      for (var domain in platform.domains) {
        if (url.contains(domain)) {
          setState(() {
            _selectedPlatform = platform.name;
          });
          return;
        }
      }
    }
  }

  Future<void> _fetchVideoInfo() async {
    final url = _urlController.text.trim();

    // التحقق من أن الحقل ليس فارغًا
    if (url.isEmpty) {
      _showSnackBar('الرجاء إدخال رابط الفيديو', isError: true);
      return;
    }

    // التحقق من أن الرابط صالح
    if (!_isValidUrl(url)) {
      _showSnackBar('❌ الرابط غير صالح. يجب أن يبدأ بـ http:// أو https://', isError: true);
      return;
    }

    // التحقق من أن الرابط يحتوي على نطاق معروف
    if (!_containsSupportedDomain(url)) {
      _showSnackBar('⚠️ هذا الرابط قد لا يكون مدعوماً. سيتم استخدام خدمة عامة.', isError: false);
    }

    _detectPlatform(url);

    // إذا كانت المنصة YouTube، استخدم الطريقة المباشرة
    if (_selectedPlatform == 'YouTube') {
      setState(() {
        _isLoading = true;
        _showVideoInfo = false;
      });

      try {
        await _fetchYouTubeInfo();
      } catch (e) {
        setState(() => _isLoading = false);
        _showSnackBar('❌ خطأ في جلب معلومات الفيديو: ${e.toString()}', isError: true);
      }
    } else {
      // للمنصات الأخرى، افتح المتصفح الخارجي مباشرة
      _openExternalDownloader();
    }
  }

  Future<void> _fetchYouTubeInfo() async {
    try {
      final video = await _yt.videos.get(_urlController.text);
      final manifest = await _yt.videos.streamsClient.getManifest(video.id);

      final qualities = <VideoQuality>[];

      // جودة MP4 المدمجة (فيديو + صوت)
      for (var stream in manifest.muxed) {
        final qualityLabel = stream.qualityLabel;
        final sizeInMB = (stream.size.totalBytes / (1024 * 1024)).toStringAsFixed(1);
        final resolution = '${stream.videoResolution.width}x${stream.videoResolution.height}';

        qualities.add(VideoQuality(
          qualityLabel,
          '$sizeInMB MB',
          resolution,
          stream.url.toString(),
          true,
        ));
      }

      // جودة الفيديو فقط (عالية الجودة)
      for (var stream in manifest.videoOnly) {
        final qualityLabel = stream.qualityLabel;
        final sizeInMB = (stream.size.totalBytes / (1024 * 1024)).toStringAsFixed(1);
        final resolution = '${stream.videoResolution.width}x${stream.videoResolution.height}';

        qualities.add(VideoQuality(
          qualityLabel,
          '$sizeInMB MB',
          resolution,
          stream.url.toString(),
          false,
        ));
      }

      setState(() {
        _isLoading = false;
        _showVideoInfo = true;
        _videoTitle = video.title;
        _videoThumbnail = video.thumbnails.mediumResUrl;
        _videoDuration = _formatDuration(video.duration ?? Duration.zero);
        _videoId = video.id.value;
        _availableQualities = qualities;
        _selectedQuality = qualities.isNotEmpty ? qualities.first : null;
      });
    } catch (e) {
      throw Exception('فشل في جلب معلومات يوتيوب: $e');
    }
  }

  Future<void> _openExternalDownloader() async {
    final url = _urlController.text.trim();
    final platform = _selectedPlatform ?? 'عام';

    // إظهار مؤشر التحميل
    setState(() {
      _isLoading = true;
    });

    try {
      // الحصول على رابط خدمة التحميل المناسبة
      String? serviceUrl;
      String serviceName = 'خدمة التحميل';

      if (_downloaderServices.containsKey(platform)) {
        final serviceInfo = _downloaderServices[platform]!;
        serviceName = serviceInfo['name'] ?? 'خدمة التحميل';
        if (platform != 'YouTube') {
          serviceUrl = serviceInfo['url'];
        }
      }

      // إذا لم يكن هناك رابط مخصص، استخدم خدمة عامة
      if (serviceUrl == null) {
        serviceUrl = 'https://getvideo.org';
      }

      // إعداد الرابط النهائي
      final encodedUrl = Uri.encodeComponent(url);
      final finalUrl = '$serviceUrl?url=$encodedUrl';

      // محاولة فتح الرابط في المتصفح
      final uri = Uri.parse(finalUrl);

      // إخفاء مؤشر التحميل
      setState(() {
        _isLoading = false;
      });

      // عرض تأكيد قبل الفتح
      final shouldOpen = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.open_in_browser, color: Colors.blue),
              SizedBox(width: 10),
              Text('فتح في المتصفح'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('سيتم فتح الرابط في متصفح جهازك:'),
              SizedBox(height: 10),
              Container(
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  serviceName,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _getPlatformColor(platform),
                  ),
                ),
              ),
              SizedBox(height: 10),
              Text(
                'ملاحظة: بعض خدمات التحميل قد تحتوي على إعلانات. استخدم زر التحميل فقط.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: _getPlatformColor(platform),
              ),
              child: Text('فتح'),
            ),
          ],
        ),
      );

      if (shouldOpen == true) {
        final canLaunch = await canLaunchUrl(uri);
        if (canLaunch) {
          await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          );
          _showSnackBar('✅ تم فتح المتصفح. استخدم خدمة التحميل لتنزيل الفيديو.', isError: false);
        } else {
          throw Exception('لا يمكن فتح المتصفح');
        }
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showSnackBar('❌ خطأ في فتح المتصفح: ${e.toString()}', isError: true);
    }
  }

  Widget _buildExternalDownloadOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: color.withOpacity(0.3)),
          borderRadius: BorderRadius.circular(12),
          color: color.withOpacity(0.05),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: color,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: 16, color: color),
          ],
        ),
      ),
    );
  }

  Color _getPlatformColor([String? platformName]) {
    final platform = _supportedPlatforms.firstWhere(
          (p) => p.name == (platformName ?? _selectedPlatform),
      orElse: () => _supportedPlatforms.last,
    );
    return platform.color;
  }

  IconData _getPlatformIcon([String? platformName]) {
    final platform = _supportedPlatforms.firstWhere(
          (p) => p.name == (platformName ?? _selectedPlatform),
      orElse: () => _supportedPlatforms.last,
    );
    return platform.icon;
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '$hours:${twoDigits(minutes)}:${twoDigits(seconds)}';
    }
    return '${twoDigits(minutes)}:${twoDigits(seconds)}';
  }

  Future<void> _downloadVideo() async {
    if (_selectedQuality == null) {
      _showSnackBar('اختر جودة الفيديو أولاً', isError: true);
      return;
    }

    if (!await _requestStoragePermission()) {
      _showSnackBar('يجب السماح بالوصول للتخزين', isError: true);
      return;
    }

    setState(() {
      _isDownloading = true;
      _downloadProgress = 0.0;
    });

    try {
      Directory? directory;
      if (Platform.isAndroid) {
        directory = Directory('/storage/emulated/0/Download');
        if (!await directory.exists()) {
          directory = await getExternalStorageDirectory();
        }
      } else {
        directory = await getApplicationDocumentsDirectory();
      }

      final fileName = '${_sanitizeFilename(_videoTitle ?? 'video')}_${DateTime.now().millisecondsSinceEpoch}.mp4';
      final filePath = '${directory!.path}/$fileName';

      final dio = Dio();
      await dio.download(
        _selectedQuality!.url,
        filePath,
        onReceiveProgress: (received, total) {
          if (total != -1) {
            setState(() {
              _downloadProgress = received / total;
            });
          }
        },
      );

      final downloadedVideo = DownloadedVideo(
        title: _videoTitle ?? 'فيديو',
        quality: _selectedQuality!.quality,
        size: _selectedQuality!.size,
        date: DateTime.now(),
        platform: _selectedPlatform ?? 'عام',
        filePath: filePath,
      );

      setState(() {
        _downloadHistory.insert(0, downloadedVideo);
        _isDownloading = false;
        _downloadProgress = 0.0;
      });

      await _saveState();
      _showSnackBar('✅ تم التحميل بنجاح', isError: false);

      // عرض تفاصيل التحميل
      _showDownloadCompleteDialog(filePath);

      setState(() {
        _showVideoInfo = false;
        _urlController.clear();
      });

    } catch (e) {
      setState(() {
        _isDownloading = false;
        _downloadProgress = 0.0;
      });
      _showSnackBar('❌ خطأ في التحميل: ${e.toString()}', isError: true);
    }
  }

  void _showDownloadCompleteDialog(String filePath) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green),
            SizedBox(width: 10),
            Text('تم التحميل بنجاح'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('تم حفظ الفيديو في:'),
            SizedBox(height: 10),
            Container(
              padding: EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: SelectableText(
                filePath,
                style: TextStyle(fontSize: 12),
              ),
            ),
            SizedBox(height: 10),
            Text(
              'يمكنك العثور على الفيديو في مجلد التحميلات',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('حسناً'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _showSnackBar('تم فتح مجلد التحميلات', isError: false);
            },
            child: Text('فتح المجلد'),
          ),
        ],
      ),
    );
  }

  String _sanitizeFilename(String filename) {
    return filename
        .replaceAll(RegExp(r'[<>:"/\\|?*]'), '')
        .replaceAll(' ', '_')
        .substring(0, filename.length > 50 ? 50 : filename.length);
  }

  Future<bool> _requestStoragePermission() async {
    if (Platform.isAndroid) {
      if (await Permission.storage.isGranted) {
        return true;
      }
      final status = await Permission.storage.request();
      if (status.isGranted) {
        return true;
      }
      if (status.isPermanentlyDenied) {
        await openAppSettings();
      }
      return false;
    }
    return true;
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: isError ? 4 : 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'تحميل الفيديوهات',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.deepPurple,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'السجل',
            onPressed: _showHistoryDialog,
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'معلومات',
            onPressed: _showInfoDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildSupportedPlatforms(),
                  const SizedBox(height: 24),
                  _buildUrlInputField(),
                  const SizedBox(height: 16),
                  _buildFetchButton(),

                  if (_showVideoInfo && _selectedPlatform == 'YouTube') ...[
                    const SizedBox(height: 24),
                    _buildVideoInfo(),
                    const SizedBox(height: 16),
                    _buildQualitySelector(),
                    const SizedBox(height: 16),
                    _buildDownloadButton(),
                  ],

                  if (!_showVideoInfo && !_isDownloading) ...[
                    const SizedBox(height: 24),
                    _buildInstructions(),
                  ],

                  if (_isDownloading) ...[
                    const SizedBox(height: 24),
                    _buildDownloadProgress(),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSupportedPlatforms() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.cloud_download, color: Colors.deepPurple),
              const SizedBox(width: 8),
              Text(
                'المنصات المدعومة',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'YouTube: تحميل مباشر • المنصات الأخرى: عبر متصفح الجهاز',
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _supportedPlatforms.map((platform) {
              final isSelected = _selectedPlatform == platform.name;
              return FilterChip(
                selected: isSelected,
                avatar: Icon(
                  platform.icon,
                  size: 18,
                  color: isSelected ? Colors.white : platform.color,
                ),
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(platform.name),
                    if (platform.isDirectDownload)
                      const Padding(
                        padding: EdgeInsets.only(right: 4),
                        child: Icon(Icons.check_circle, size: 14),
                      ),
                  ],
                ),
                backgroundColor: platform.color.withOpacity(0.1),
                selectedColor: platform.color,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : Colors.black87,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
                onSelected: (selected) {
                  setState(() {
                    _selectedPlatform = platform.name;
                  });
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildUrlInputField() {
    bool isValidUrl = _urlController.text.isNotEmpty && _isValidUrl(_urlController.text);
    bool isSupported = _containsSupportedDomain(_urlController.text);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Text(
                  'رابط الفيديو',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (_selectedPlatform != null) ...[
                  const SizedBox(width: 8),
                  Chip(
                    label: Text(_selectedPlatform!, style: const TextStyle(fontSize: 11)),
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    backgroundColor: _getPlatformColor().withOpacity(0.2),
                  ),
                ],
                if (_urlController.text.isNotEmpty && !isValidUrl) ...[
                  const SizedBox(width: 8),
                  Chip(
                    label: Text('رابط غير صالح', style: TextStyle(fontSize: 10, color: Colors.white)),
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    backgroundColor: Colors.red,
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _urlController,
              decoration: InputDecoration(
                hintText: 'https://www.youtube.com/watch?v=...',
                prefixIcon: const Icon(Icons.link),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.content_paste),
                      onPressed: _pasteFromClipboard,
                      tooltip: 'لصق',
                    ),
                    if (_urlController.text.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _urlController.clear();
                            _selectedPlatform = null;
                            _showVideoInfo = false;
                          });
                        },
                        tooltip: 'مسح',
                      ),
                  ],
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey.shade50,
                errorText: _urlController.text.isNotEmpty && !isValidUrl
                    ? 'يجب أن يبدأ الرابط بـ http:// أو https://'
                    : null,
              ),
              maxLines: 3,
              minLines: 1,
              onChanged: (text) {
                if (text.isNotEmpty) {
                  _detectPlatform(text);
                } else {
                  setState(() {
                    _selectedPlatform = null;
                    _showVideoInfo = false;
                  });
                }
              },
            ),
          ),
          if (_urlController.text.isNotEmpty && !isSupported && isValidUrl)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning, color: Colors.orange.shade700, size: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'هذا الرابط قد لا يكون مدعوماً بشكل كامل. سيتم استخدام خدمة تحميل عامة.',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.orange.shade800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildFetchButton() {
    final isValidUrl = _urlController.text.isNotEmpty && _isValidUrl(_urlController.text);

    return ElevatedButton.icon(
      onPressed: (_isLoading || _isDownloading || !isValidUrl) ? null : _fetchVideoInfo,
      icon: _isLoading
          ? SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: Colors.white,
        ),
      )
          : Icon(_selectedPlatform == 'YouTube' ? Icons.search : Icons.open_in_browser),
      label: Text(
        _isLoading
            ? 'جاري التحميل...'
            : _selectedPlatform == 'YouTube'
            ? 'جلب معلومات الفيديو'
            : 'فتح في المتصفح',
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: isValidUrl ? Colors.deepPurple : Colors.grey,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Widget _buildVideoInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, color: Colors.deepPurple),
              const SizedBox(width: 8),
              Text(
                'معلومات الفيديو',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_videoThumbnail != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                _videoThumbnail!,
                width: double.infinity,
                height: 180,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    width: double.infinity,
                    height: 180,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.video_library, size: 60, color: Colors.grey.shade600),
                  );
                },
              ),
            )
          else
            Container(
              width: double.infinity,
              height: 180,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.deepPurple.shade300, Colors.deepPurple.shade600],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.play_circle_fill, size: 80, color: Colors.white),
            ),
          const SizedBox(height: 12),
          Text(
            _videoTitle ?? '',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.access_time, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text(
                _videoDuration ?? '',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(width: 16),
              Icon(Icons.play_circle, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text(
                _selectedPlatform ?? 'عام',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const Spacer(),
              Chip(
                label: Text(
                  '${_availableQualities.length} جودة متاحة',
                  style: const TextStyle(fontSize: 12),
                ),
                backgroundColor: Colors.deepPurple.withOpacity(0.1),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQualitySelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'اختر الجودة',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          ..._availableQualities.map((quality) {
            return RadioListTile<VideoQuality>(
              title: Text(quality.quality),
              subtitle: Text('${quality.size} • ${quality.resolution}'),
              value: quality,
              groupValue: _selectedQuality,
              onChanged: (value) {
                setState(() {
                  _selectedQuality = value;
                });
              },
              activeColor: Colors.deepPurple,
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildDownloadButton() {
    return ElevatedButton.icon(
      onPressed: (_isLoading || _isDownloading) ? null : _downloadVideo,
      icon: const Icon(Icons.download),
      label: const Text('تحميل الفيديو'),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Widget _buildDownloadProgress() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Text(
            'جاري التحميل...',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          LinearProgressIndicator(
            value: _downloadProgress,
            minHeight: 10,
            backgroundColor: Colors.grey.shade200,
            valueColor: const AlwaysStoppedAnimation<Color>(Colors.green),
          ),
          const SizedBox(height: 12),
          Text(
            '${(_downloadProgress * 100).toStringAsFixed(1)}%',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructions() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_outline, color: Colors.blue.shade700),
              const SizedBox(width: 8),
              Text(
                'كيفية الاستخدام',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '📱 YouTube:\n'
                '• تحميل مباشر بجميع الجودات\n'
                '• اختر الجودة ثم حمّل\n\n'
                '🌐 المنصات الأخرى:\n'
                '• سيتم فتح المتصفح الخارجي\n'
                '• استخدم خدمة التحميل المفتوحة\n'
                '• انسخ رابط الفيديو وألصقه\n\n'
                '⚠️ ملاحظات هامة:\n'
                '• تأكد أن الرابط يبدأ بـ http:// أو https://\n'
                '• بعض خدمات التحميل تحتوي على إعلانات\n'
                '• استخدم فقط أزرار التحميل الموثوقة',
            style: TextStyle(
              fontSize: 12,
              color: Colors.blue.shade800,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  void _showHistoryDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.history, color: Colors.deepPurple),
            const SizedBox(width: 8),
            const Text('سجل التحميلات'),
          ],
        ),
        content: _downloadHistory.isEmpty
            ? const SizedBox(
          height: 100,
          child: Center(child: Text('لا يوجد تحميلات بعد')),
        )
            : SizedBox(
          width: double.maxFinite,
          height: 400,
          child: ListView.builder(
            itemCount: _downloadHistory.length,
            itemBuilder: (context, index) {
              final video = _downloadHistory[index];
              final platformInfo = _supportedPlatforms.firstWhere(
                    (p) => p.name == video.platform,
                orElse: () => _supportedPlatforms.last,
              );
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: platformInfo.color.withOpacity(0.1),
                    child: Icon(platformInfo.icon, color: platformInfo.color, size: 20),
                  ),
                  title: Text(
                    video.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${video.quality} • ${video.size}'),
                      Text(
                        video.filePath,
                        style: const TextStyle(fontSize: 10),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _formatDate(video.date),
                        style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                      ),
                      Text(
                        video.platform,
                        style: TextStyle(
                          fontSize: 9,
                          color: platformInfo.color,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        actions: [
          if (_downloadHistory.isNotEmpty)
            TextButton.icon(
              onPressed: () {
                setState(() {
                  _downloadHistory.clear();
                });
                _saveState();
                Navigator.pop(context);
                _showSnackBar('تم مسح السجل', isError: false);
              },
              icon: const Icon(Icons.delete_sweep, color: Colors.red),
              label: const Text('مسح الكل', style: TextStyle(color: Colors.red)),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    );
  }

  void _showInfoDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.info, color: Colors.deepPurple),
            const SizedBox(width: 8),
            const Text('معلومات التطبيق'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildInfoItem(
                '✅ YouTube',
                'تحميل مباشر بجميع الجودات (144p - 4K)',
              ),
              const Divider(),
              _buildInfoItem(
                '🌐 المنصات الأخرى',
                'Facebook, Instagram, TikTok, Twitter - عبر متصفح خارجي',
              ),
              const Divider(),
              _buildInfoItem(
                '🔗 شروط الرابط',
                'يجب أن يبدأ الرابط بـ http:// أو https://',
              ),
              const Divider(),
              _buildInfoItem(
                '💾 حفظ تلقائي',
                'يتم حفظ الرابط والسجل تلقائياً',
              ),
              const Divider(),
              _buildInfoItem(
                '📁 موقع التحميل',
                Platform.isAndroid
                    ? 'مجلد Download'
                    : 'مجلد المستندات',
              ),
              const Divider(),
              _buildInfoItem(
                '⚠️ ملاحظة هامة',
                'للمنصات غير اليوتيوب: ستفتح في المتصفح الخارجي',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('فهمت'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String title, String content) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            content,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}

// الكلاسات المساعدة
class VideoQuality {
  final String quality;
  final String size;
  final String resolution;
  final String url;
  final bool isMuxed;

  VideoQuality(this.quality, this.size, this.resolution, this.url, this.isMuxed);

  Map<String, dynamic> toJson() => {
    'quality': quality,
    'size': size,
    'resolution': resolution,
    'url': url,
    'isMuxed': isMuxed,
  };

  factory VideoQuality.fromJson(Map<String, dynamic> json) => VideoQuality(
    json['quality'],
    json['size'],
    json['resolution'],
    json['url'],
    json['isMuxed'],
  );
}

class PlatformInfo {
  final String name;
  final IconData icon;
  final Color color;
  final List<String> domains;
  final bool isDirectDownload;

  PlatformInfo(this.name, this.icon, this.color, this.domains, this.isDirectDownload);
}

class DownloadedVideo {
  final String title;
  final String quality;
  final String size;
  final DateTime date;
  final String platform;
  final String filePath;

  DownloadedVideo({
    required this.title,
    required this.quality,
    required this.size,
    required this.date,
    required this.platform,
    required this.filePath,
  });

  Map<String, dynamic> toJson() => {
    'title': title,
    'quality': quality,
    'size': size,
    'date': date.toIso8601String(),
    'platform': platform,
    'filePath': filePath,
  };

  factory DownloadedVideo.fromJson(Map<String, dynamic> json) => DownloadedVideo(
    title: json['title'],
    quality: json['quality'],
    size: json['size'],
    date: DateTime.parse(json['date']),
    platform: json['platform'],
    filePath: json['filePath'],
  );
}