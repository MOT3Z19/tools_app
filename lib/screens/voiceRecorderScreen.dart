import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart' show ShareParams, SharePlus;

import '../utils/colors.dart';
import '../widgets/ad_banner_widget.dart';

class VoiceRecorderScreen extends StatefulWidget {
  const VoiceRecorderScreen({super.key});

  @override
  State<VoiceRecorderScreen> createState() => _VoiceRecorderScreenState();
}

enum RecordingQuality { standard, high, studio }

enum RecordingSort { newest, oldest, longest, largest }

class _VoiceRecorderScreenState extends State<VoiceRecorderScreen> {
  static const int _waveBars = 36;

  bool _isRecording = false;
  bool _isPaused = false;
  int _recordDurationSec = 0;
  double _recordSizeKb = 0;

  RecordingQuality _selectedQuality = RecordingQuality.high;
  RecordingSort _selectedSort = RecordingSort.newest;

  Timer? _recordTimer;
  Timer? _waveTimer;

  final Random _random = Random();
  final TextEditingController _searchController = TextEditingController();

  List<double> _waveSamples = List<double>.filled(_waveBars, 0.14);
  String _searchQuery = '';

  final List<RecordingItem> _recordings = [];

  @override
  void initState() {
    super.initState();
    _startWaveEngine();
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _waveTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _startWaveEngine() {
    _waveTimer = Timer.periodic(const Duration(milliseconds: 120), (_) {
      if (!_isRecording || _isPaused || !mounted) {
        return;
      }
      setState(() {
        final base = switch (_selectedQuality) {
          RecordingQuality.standard => 0.26,
          RecordingQuality.high => 0.34,
          RecordingQuality.studio => 0.42,
        };
        _waveSamples = List<double>.generate(
          _waveBars,
          (_) => base + (_random.nextDouble() * (1 - base)),
        );
      });
    });
  }

  void _startRecording() {
    setState(() {
      _isRecording = true;
      _isPaused = false;
      _recordDurationSec = 0;
      _recordSizeKb = 0;
    });

    _recordTimer?.cancel();
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_isRecording || _isPaused || !mounted) {
        return;
      }

      final kbPerSec = _qualityKbps(_selectedQuality) / 8;
      final drift = (_random.nextDouble() * 3) - 1.5;
      setState(() {
        _recordDurationSec += 1;
        _recordSizeKb += (kbPerSec + drift).clamp(4, 64).toDouble();
      });
    });
  }

  void _pauseRecording() {
    setState(() => _isPaused = true);
  }

  void _resumeRecording() {
    setState(() => _isPaused = false);
  }

  void _stopRecording() {
    _recordTimer?.cancel();

    if (_recordDurationSec == 0) {
      setState(() {
        _isRecording = false;
        _isPaused = false;
        _waveSamples = List<double>.filled(_waveBars, 0.14);
      });
      _snack('تم إلغاء التسجيل الفارغ');
      return;
    }

    final item = RecordingItem(
      name: 'تسجيل ${_recordings.length + 1}',
      durationSec: _recordDurationSec,
      sizeKb: _recordSizeKb,
      date: DateTime.now(),
      quality: _selectedQuality,
      isFavorite: false,
    );

    setState(() {
      _recordings.insert(0, item);
      _isRecording = false;
      _isPaused = false;
      _recordDurationSec = 0;
      _recordSizeKb = 0;
      _waveSamples = List<double>.filled(_waveBars, 0.14);
    });

    _snack('تم حفظ التسجيل بنجاح');
  }

  String _formatDuration(int sec) {
    final h = sec ~/ 3600;
    final m = (sec % 3600) ~/ 60;
    final s = sec % 60;
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _formatSize(double sizeKb) {
    if (sizeKb >= 1024 * 1024) {
      return '${(sizeKb / (1024 * 1024)).toStringAsFixed(2)} GB';
    }
    if (sizeKb >= 1024) {
      return '${(sizeKb / 1024).toStringAsFixed(2)} MB';
    }
    return '${sizeKb.toStringAsFixed(0)} KB';
  }

  int _qualityKbps(RecordingQuality quality) {
    return switch (quality) {
      RecordingQuality.standard => 64,
      RecordingQuality.high => 128,
      RecordingQuality.studio => 256,
    };
  }

  String _qualityName(RecordingQuality quality) {
    return switch (quality) {
      RecordingQuality.standard => 'قياسي',
      RecordingQuality.high => 'عالي',
      RecordingQuality.studio => 'ستوديو',
    };
  }

  String _sortName(RecordingSort sort) {
    return switch (sort) {
      RecordingSort.newest => 'الأحدث',
      RecordingSort.oldest => 'الأقدم',
      RecordingSort.longest => 'الأطول',
      RecordingSort.largest => 'الأكبر',
    };
  }

  double _currentPeak() {
    if (_waveSamples.isEmpty) {
      return 0;
    }
    return _waveSamples.reduce(max);
  }

  int get _totalDurationSec {
    return _recordings.fold(0, (sum, item) => sum + item.durationSec);
  }

  double get _totalSizeKb {
    return _recordings.fold(0, (sum, item) => sum + item.sizeKb);
  }

  List<RecordingItem> get _visibleRecordings {
    final query = _searchQuery.trim().toLowerCase();
    var items = _recordings.where((item) {
      if (query.isEmpty) {
        return true;
      }
      return item.name.toLowerCase().contains(query) ||
          _qualityName(item.quality).toLowerCase().contains(query);
    }).toList();

    items.sort((a, b) {
      return switch (_selectedSort) {
        RecordingSort.newest => b.date.compareTo(a.date),
        RecordingSort.oldest => a.date.compareTo(b.date),
        RecordingSort.longest => b.durationSec.compareTo(a.durationSec),
        RecordingSort.largest => b.sizeKb.compareTo(a.sizeKb),
      };
    });

    return items;
  }

  Future<void> _renameRecording(int index) async {
    final controller = TextEditingController(text: _recordings[index].name);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إعادة تسمية'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'اسم التسجيل'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isNotEmpty) {
                setState(() {
                  _recordings[index] = _recordings[index].copyWith(name: value);
                });
              }
              Navigator.pop(context);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  Future<void> _shareRecording(RecordingItem item) async {
    await SharePlus.instance.share(
      ShareParams(
        text:
            'تسجيل صوتي: ${item.name}\nالمدة: ${_formatDuration(item.durationSec)}\nالحجم: ${_formatSize(item.sizeKb)}\nالجودة: ${_qualityName(item.quality)}',
      ),
    );
  }

  void _deleteRecording(int index) {
    setState(() => _recordings.removeAt(index));
    _snack('تم حذف التسجيل');
  }

  void _toggleFavorite(int index) {
    final item = _recordings[index];
    setState(() {
      _recordings[index] = item.copyWith(isFavorite: !item.isFavorite);
    });
    _snack(
      _recordings[index].isFavorite
          ? 'تمت إضافته إلى المفضلة'
          : 'تمت إزالته من المفضلة',
    );
  }

  void _playRecording(RecordingItem item) {
    _snack('تشغيل: ${item.name} (وضع تجريبي)');
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleItems = _visibleRecordings;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      appBar: AppBar(
        title: const Text(
          'Voice Recorder',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: const Color(0xFF0F172A),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _recorderCard(),
                  const SizedBox(height: 12),
                  _summaryCard(),
                  const SizedBox(height: 12),
                  _recordingsListCard(visibleItems),
                ],
              ),
            ),
          ),
          const AdBannerWidget(
            margin: EdgeInsets.symmetric(vertical: 4),
            showCloseButton: true,
          ),
        ],
      ),
    );
  }

  Widget _recorderCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              _micIndicator(),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _formatDuration(_recordDurationSec),
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      _isRecording
                          ? (_isPaused ? 'متوقف مؤقتا' : 'يتم التسجيل الآن...')
                          : 'جاهز لبدء التسجيل',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFFCBD5E1),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _metaChip(
                          Icons.album,
                          _isRecording && !_isPaused ? 'REC' : 'IDLE',
                          _isRecording && !_isPaused
                              ? const Color(0xFFEF4444)
                              : const Color(0xFF64748B),
                        ),
                        _metaChip(
                          Icons.data_object,
                          _formatSize(_recordSizeKb),
                          const Color(0xFF22C55E),
                        ),
                        _metaChip(
                          Icons.tune,
                          '${_qualityName(_selectedQuality)} • ${_qualityKbps(_selectedQuality)}kbps',
                          const Color(0xFF60A5FA),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _waveformView(),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            minHeight: 6,
            value: _currentPeak().clamp(0, 1),
            borderRadius: BorderRadius.circular(8),
            backgroundColor: Colors.white.withValues(alpha: 0.2),
            valueColor: AlwaysStoppedAnimation<Color>(
              _isRecording ? const Color(0xFFFB7185) : const Color(0xFF94A3B8),
            ),
          ),
          const SizedBox(height: 14),
          _qualitySelector(),
          const SizedBox(height: 14),
          _controlsRow(),
        ],
      ),
    );
  }

  Widget _micIndicator() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: 94,
      height: 94,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _isRecording
            ? Colors.red.withValues(alpha: 0.18)
            : Colors.white.withValues(alpha: 0.10),
        border: Border.all(
          color: _isRecording ? Colors.red : const Color(0xFF475569),
          width: 2.5,
        ),
      ),
      child: Icon(
        _isRecording ? Icons.mic : Icons.mic_none_rounded,
        size: 46,
        color: _isRecording ? Colors.red : const Color(0xFFCBD5E1),
      ),
    );
  }

  Widget _metaChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.32)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _waveformView() {
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: _waveSamples
            .map(
              (v) => Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      height: 7 + (v * 52),
                      decoration: BoxDecoration(
                        color: _isRecording
                            ? const Color(0xFFFB7185)
                            : const Color(0xFF94A3B8),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _qualitySelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: RecordingQuality.values.map((quality) {
        final selected = _selectedQuality == quality;
        return ChoiceChip(
          label: Text('${_qualityName(quality)} ${_qualityKbps(quality)}kbps'),
          selected: selected,
          selectedColor: const Color(0xFFDBEAFE),
          backgroundColor: Colors.white.withValues(alpha: 0.10),
          side: BorderSide(
            color: selected
                ? const Color(0xFF60A5FA)
                : Colors.white.withValues(alpha: 0.22),
          ),
          labelStyle: TextStyle(
            color: selected ? const Color(0xFF1D4ED8) : const Color(0xFFE2E8F0),
            fontWeight: FontWeight.w600,
          ),
          onSelected: _isRecording
              ? null
              : (_) => setState(() => _selectedQuality = quality),
        );
      }).toList(),
    );
  }

  Widget _controlsRow() {
    if (_isRecording) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FloatingActionButton(
            heroTag: 'pause-resume',
            onPressed: _isPaused ? _resumeRecording : _pauseRecording,
            backgroundColor: const Color(0xFFF59E0B),
            child: Icon(
              _isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
            ),
          ),
          const SizedBox(width: 12),
          FloatingActionButton(
            heroTag: 'stop',
            onPressed: _stopRecording,
            backgroundColor: const Color(0xFFEF4444),
            child: const Icon(Icons.stop_rounded),
          ),
        ],
      );
    }

    return FloatingActionButton.extended(
      heroTag: 'start',
      onPressed: _startRecording,
      backgroundColor: const Color(0xFFEF4444),
      icon: const Icon(Icons.fiber_manual_record_rounded),
      label: const Text('بدء التسجيل'),
    );
  }

  Widget _summaryCard() {
    final favorites = _recordings.where((item) => item.isFavorite).length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: _summaryMetric(
              'عدد التسجيلات',
              '${_recordings.length}',
              Icons.library_music_rounded,
            ),
          ),
          Expanded(
            child: _summaryMetric(
              'المدة الكلية',
              _formatDuration(_totalDurationSec),
              Icons.timelapse_rounded,
            ),
          ),
          Expanded(
            child: _summaryMetric(
              'الحجم الكلي',
              _formatSize(_totalSizeKb),
              Icons.sd_storage_rounded,
            ),
          ),
          Expanded(
            child: _summaryMetric('المفضلة', '$favorites', Icons.star_rounded),
          ),
        ],
      ),
    );
  }

  Widget _summaryMetric(String title, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 20, color: const Color(0xFF334155)),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
        ),
      ],
    );
  }

  Widget _recordingsListCard(List<RecordingItem> visibleItems) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.folder_copy_rounded, color: AppColors.primary),
              SizedBox(width: 8),
              Text(
                'مكتبة التسجيلات',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _searchQuery = value),
            decoration: InputDecoration(
              hintText: 'بحث بالاسم أو الجودة',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchQuery.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<RecordingSort>(
            initialValue: _selectedSort,
            decoration: InputDecoration(
              labelText: 'ترتيب النتائج',
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
            items: RecordingSort.values
                .map(
                  (sort) => DropdownMenuItem(
                    value: sort,
                    child: Text(_sortName(sort)),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => _selectedSort = value);
              }
            },
          ),
          const SizedBox(height: 12),
          if (visibleItems.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'لا توجد تسجيلات مطابقة حاليا',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF64748B)),
              ),
            )
          else
            ...visibleItems.map((item) {
              final index = _recordings.indexOf(item);
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: item.isFavorite
                          ? const Color(0xFFF59E0B).withValues(alpha: 0.16)
                          : const Color(0xFFEF4444).withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      item.isFavorite ? Icons.star_rounded : Icons.mic_rounded,
                      color: item.isFavorite
                          ? const Color(0xFFD97706)
                          : const Color(0xFFDC2626),
                    ),
                  ),
                  title: Text(item.name),
                  subtitle: Text(
                    '${_formatDuration(item.durationSec)} • ${_formatSize(item.sizeKb)} • ${_qualityName(item.quality)} • ${_formatDate(item.date)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (index < 0) {
                        return;
                      }
                      if (value == 'play') {
                        _playRecording(item);
                      } else if (value == 'favorite') {
                        _toggleFavorite(index);
                      } else if (value == 'rename') {
                        _renameRecording(index);
                      } else if (value == 'share') {
                        _shareRecording(item);
                      } else if (value == 'delete') {
                        _deleteRecording(index);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(value: 'play', child: Text('تشغيل')),
                      PopupMenuItem(
                        value: 'favorite',
                        child: Text(
                          item.isFavorite
                              ? 'إزالة من المفضلة'
                              : 'إضافة للمفضلة',
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'rename',
                        child: Text('إعادة تسمية'),
                      ),
                      const PopupMenuItem(
                        value: 'share',
                        child: Text('مشاركة'),
                      ),
                      const PopupMenuItem(value: 'delete', child: Text('حذف')),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class RecordingItem {
  final String name;
  final int durationSec;
  final double sizeKb;
  final DateTime date;
  final RecordingQuality quality;
  final bool isFavorite;

  const RecordingItem({
    required this.name,
    required this.durationSec,
    required this.sizeKb,
    required this.date,
    required this.quality,
    required this.isFavorite,
  });

  RecordingItem copyWith({
    String? name,
    int? durationSec,
    double? sizeKb,
    DateTime? date,
    RecordingQuality? quality,
    bool? isFavorite,
  }) {
    return RecordingItem(
      name: name ?? this.name,
      durationSec: durationSec ?? this.durationSec,
      sizeKb: sizeKb ?? this.sizeKb,
      date: date ?? this.date,
      quality: quality ?? this.quality,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}
