import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/colors.dart';
import '../widgets/ad_banner_widget.dart';

class PasswordGeneratorScreen extends StatefulWidget {
  const PasswordGeneratorScreen({super.key});

  @override
  State<PasswordGeneratorScreen> createState() =>
      _PasswordGeneratorScreenState();
}

enum GeneratorMode { password, passphrase }

class _PasswordGeneratorScreenState extends State<PasswordGeneratorScreen> {
  static const String _placeholder = 'اضغط توليد لإنشاء كلمة مرور';

  final Random _random = Random.secure();

  String _output = _placeholder;
  double _length = 14;
  bool _includeUppercase = true;
  bool _includeLowercase = true;
  bool _includeNumbers = true;
  bool _includeSymbols = true;
  bool _excludeAmbiguous = true;
  GeneratorMode _mode = GeneratorMode.password;

  int _wordsCount = 4;
  String _separator = '-';
  int _strength = 0;
  double _entropy = 0;
  Timer? _clipboardTimer;

  final _uppercase = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  final _lowercase = 'abcdefghijklmnopqrstuvwxyz';
  final _numbers = '0123456789';
  final _symbols = '!@#\$%^&*()_+-=[]{}|;:,.<>?';

  final _ambiguous = {'O', '0', 'I', 'l', '1'};

  final List<String> _wordBank = const [
    'river',
    'stone',
    'falcon',
    'forest',
    'signal',
    'cloud',
    'desert',
    'winter',
    'silver',
    'pixel',
    'matrix',
    'rocket',
    'safety',
    'orange',
    'planet',
    'bridge',
    'garden',
    'coffee',
    'hunter',
    'circle',
    'window',
    'tiger',
    'violet',
    'castle',
    'energy',
    'vision',
    'delta',
    'sunset',
    'oasis',
    'alpha',
  ];

  @override
  void dispose() {
    _clipboardTimer?.cancel();
    super.dispose();
  }

  void _applyPreset(_Preset preset) {
    setState(() {
      _mode = GeneratorMode.password;
      _length = preset.length.toDouble();
      _includeUppercase = preset.upper;
      _includeLowercase = preset.lower;
      _includeNumbers = preset.numbers;
      _includeSymbols = preset.symbols;
      _excludeAmbiguous = preset.excludeAmbiguous;
    });
    _generate();
  }

  void _generate() {
    if (_mode == GeneratorMode.passphrase) {
      _generatePassphrase();
      return;
    }

    final pools = <String>[];
    if (_includeUppercase) pools.add(_sanitizeSet(_uppercase));
    if (_includeLowercase) pools.add(_sanitizeSet(_lowercase));
    if (_includeNumbers) pools.add(_sanitizeSet(_numbers));
    if (_includeSymbols) pools.add(_sanitizeSet(_symbols));

    if (pools.isEmpty) {
      _showSnack('اختر خيار واحد على الأقل');
      return;
    }

    final allChars = pools.join();
    final length = _length.toInt();
    final chars = <String>[];

    for (final pool in pools) {
      chars.add(pool[_random.nextInt(pool.length)]);
    }

    while (chars.length < length) {
      chars.add(allChars[_random.nextInt(allChars.length)]);
    }

    chars.shuffle(_random);
    final password = chars.take(length).join();

    _setOutput(password, alphabetSize: allChars.length);
  }

  void _generatePassphrase() {
    final words = List.generate(
      _wordsCount,
      (_) => _wordBank[_random.nextInt(_wordBank.length)],
    );
    final value = words.join(_separator);
    _setOutput(value, alphabetSize: _wordBank.length);
  }

  String _sanitizeSet(String chars) {
    if (!_excludeAmbiguous) return chars;
    return chars.split('').where((ch) => !_ambiguous.contains(ch)).join();
  }

  void _setOutput(String value, {required int alphabetSize}) {
    final length = _mode == GeneratorMode.password
        ? _length.toInt()
        : _wordsCount;
    final entropy = _mode == GeneratorMode.password
        ? length * (log(alphabetSize) / ln2)
        : _wordsCount * (log(_wordBank.length) / ln2);

    setState(() {
      _output = value;
      _entropy = entropy;
      _strength = _strengthFromEntropy(entropy);
    });
  }

  int _strengthFromEntropy(double entropy) {
    if (entropy < 45) return 25;
    if (entropy < 60) return 50;
    if (entropy < 75) return 75;
    return 100;
  }

  Color _strengthColor() {
    if (_strength < 40) return Colors.red;
    if (_strength < 70) return Colors.orange;
    if (_strength < 90) return Colors.green;
    return Colors.teal;
  }

  String _strengthText() {
    if (_strength < 40) return 'ضعيفة';
    if (_strength < 70) return 'متوسطة';
    if (_strength < 90) return 'قوية';
    return 'قوية جدًا';
  }

  String _crackEstimate() {
    final guessesPerSec = 1e10;
    final seconds = pow(2, _entropy) / guessesPerSec;
    if (seconds < 60) return 'أقل من دقيقة';
    if (seconds < 3600) return '${(seconds / 60).toStringAsFixed(0)} دقيقة';
    if (seconds < 86400) return '${(seconds / 3600).toStringAsFixed(0)} ساعة';
    if (seconds < 31536000) {
      return '${(seconds / 86400).toStringAsFixed(0)} يوم';
    }
    return '${(seconds / 31536000).toStringAsFixed(0)} سنة';
  }

  Future<void> _copyToClipboard() async {
    if (_output == _placeholder) return;
    await Clipboard.setData(ClipboardData(text: _output));
    _showSnack('تم النسخ. سيتم مسح الحافظة خلال 45 ثانية');

    _clipboardTimer?.cancel();
    _clipboardTimer = Timer(const Duration(seconds: 45), () async {
      await Clipboard.setData(const ClipboardData(text: ''));
    });
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'مولد كلمات المرور',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: const Color(0xFF425A70),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _resultCard(),
                  const SizedBox(height: 16),
                  _presetCard(),
                  const SizedBox(height: 16),
                  _modeCard(),
                  const SizedBox(height: 16),
                  _securityTips(),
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

  Widget _resultCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.shield_rounded, color: Color(0xFF425A70)),
              SizedBox(width: 8),
              Text(
                'النتيجة',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: SelectableText(
              _output,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 18,
                color: _output == _placeholder
                    ? AppColors.textSecondary
                    : AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_output != _placeholder) ...[
            LinearProgressIndicator(
              value: _strength / 100,
              minHeight: 8,
              color: _strengthColor(),
              backgroundColor: Colors.grey.shade200,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  'القوة: ${_strengthText()}',
                  style: TextStyle(
                    color: _strengthColor(),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text(
                  'Entropy: ${_entropy.toStringAsFixed(1)} bit',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'تقدير وقت الكسر: ${_crackEstimate()}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _copyToClipboard,
                  icon: const Icon(Icons.copy),
                  label: const Text('نسخ'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _generate,
                  icon: const Icon(Icons.autorenew),
                  label: const Text('توليد'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF425A70),
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _presetCard() {
    final presets = [
      _Preset('Wi-Fi', 16, true, true, true, true, true),
      _Preset('Email', 14, true, true, true, true, true),
      _Preset('Banking', 20, true, true, true, true, true),
      _Preset('Social', 12, true, true, true, false, true),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Smart Presets',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: presets
                .map(
                  (p) => ActionChip(
                    label: Text(p.name),
                    onPressed: () => _applyPreset(p),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _modeCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'الإعدادات',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 8),
          SegmentedButton<GeneratorMode>(
            segments: const [
              ButtonSegment(
                value: GeneratorMode.password,
                label: Text('Password'),
              ),
              ButtonSegment(
                value: GeneratorMode.passphrase,
                label: Text('Passphrase'),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (values) {
              setState(() => _mode = values.first);
            },
          ),
          const SizedBox(height: 12),
          if (_mode == GeneratorMode.password) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('الطول: ${_length.toInt()}'),
                const Text(
                  '8 - 40',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
            Slider(
              value: _length,
              min: 8,
              max: 40,
              divisions: 32,
              onChanged: (v) => setState(() => _length = v),
            ),
            _opt(
              'أحرف كبيرة (A-Z)',
              _includeUppercase,
              (v) => setState(() => _includeUppercase = v ?? false),
            ),
            _opt(
              'أحرف صغيرة (a-z)',
              _includeLowercase,
              (v) => setState(() => _includeLowercase = v ?? false),
            ),
            _opt(
              'أرقام (0-9)',
              _includeNumbers,
              (v) => setState(() => _includeNumbers = v ?? false),
            ),
            _opt(
              'رموز (!@#)',
              _includeSymbols,
              (v) => setState(() => _includeSymbols = v ?? false),
            ),
            _opt(
              'استبعاد الحروف المربكة',
              _excludeAmbiguous,
              (v) => setState(() => _excludeAmbiguous = v ?? false),
            ),
          ] else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('عدد الكلمات: $_wordsCount'),
                const Text(
                  '3 - 6',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
            Slider(
              value: _wordsCount.toDouble(),
              min: 3,
              max: 6,
              divisions: 3,
              onChanged: (v) => setState(() => _wordsCount = v.toInt()),
            ),
            DropdownButtonFormField<String>(
              initialValue: _separator,
              decoration: const InputDecoration(
                labelText: 'الفاصل بين الكلمات',
              ),
              items: const [
                DropdownMenuItem(value: '-', child: Text('-')),
                DropdownMenuItem(value: '_', child: Text('_')),
                DropdownMenuItem(value: '.', child: Text('.')),
              ],
              onChanged: (v) => setState(() => _separator = v ?? '-'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _securityTips() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: const Text(
        '• استخدم كلمة مختلفة لكل حساب\n'
        '• لا تحفظ كلمات المرور الحساسة كنص مكشوف\n'
        '• يفضّل 14+ حرف للحسابات المهمة',
      ),
    );
  }

  Widget _opt(String title, bool value, ValueChanged<bool?> onChanged) {
    return CheckboxListTile(
      dense: true,
      value: value,
      onChanged: onChanged,
      contentPadding: EdgeInsets.zero,
      title: Text(title),
    );
  }
}

class _Preset {
  final String name;
  final int length;
  final bool upper;
  final bool lower;
  final bool numbers;
  final bool symbols;
  final bool excludeAmbiguous;

  const _Preset(
    this.name,
    this.length,
    this.upper,
    this.lower,
    this.numbers,
    this.symbols,
    this.excludeAmbiguous,
  );
}
