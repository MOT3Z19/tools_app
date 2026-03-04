import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/ad_banner_widget.dart';

enum _Direction { up, down, left, right }

class SnakeScreen extends StatefulWidget {
  const SnakeScreen({super.key});

  @override
  State<SnakeScreen> createState() => _SnakeScreenState();
}

class _SnakeScreenState extends State<SnakeScreen> {
  static const int _rows = 20;
  static const int _cols = 20;
  static const String _bestScoreKey = 'snake_best_score';

  final Random _random = Random();
  final List<Point<int>> _snake = <Point<int>>[];

  Timer? _gameTimer;

  Point<int> _food = const Point<int>(10, 10);
  _Direction _direction = _Direction.right;
  _Direction _nextDirection = _Direction.right;

  bool _isRunning = false;
  bool _isGameOver = false;

  int _score = 0;
  int _bestScore = 0;

  double _tickMs = 150;

  bool get _isPaused => !_isRunning && !_isGameOver;

  @override
  void initState() {
    super.initState();
    _loadBestScore();
    _startNewGame();
  }

  @override
  void dispose() {
    _gameTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadBestScore() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _bestScore = prefs.getInt(_bestScoreKey) ?? 0;
    });
  }

  Future<void> _saveBestScoreIfNeeded() async {
    if (_score <= _bestScore) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_bestScoreKey, _score);
    if (!mounted) return;
    setState(() => _bestScore = _score);
  }

  void _startNewGame() {
    _gameTimer?.cancel();

    setState(() {
      _snake
        ..clear()
        ..addAll([
          const Point<int>(8, 10),
          const Point<int>(9, 10),
          const Point<int>(10, 10),
        ]);
      _direction = _Direction.right;
      _nextDirection = _Direction.right;
      _score = 0;
      _tickMs = 150;
      _isRunning = true;
      _isGameOver = false;
      _spawnFood();
    });

    _startLoop();
  }

  void _startLoop() {
    _gameTimer?.cancel();
    _gameTimer = Timer.periodic(Duration(milliseconds: _tickMs.round()), (_) {
      if (!_isRunning || _isGameOver) {
        return;
      }
      _step();
    });
  }

  void _pauseOrResume() {
    if (_isGameOver) return;
    setState(() => _isRunning = !_isRunning);
  }

  void _step() {
    _direction = _nextDirection;
    final head = _snake.last;

    Point<int> newHead;
    switch (_direction) {
      case _Direction.up:
        newHead = Point<int>(head.x, head.y - 1);
      case _Direction.down:
        newHead = Point<int>(head.x, head.y + 1);
      case _Direction.left:
        newHead = Point<int>(head.x - 1, head.y);
      case _Direction.right:
        newHead = Point<int>(head.x + 1, head.y);
    }

    if (_hitWall(newHead) || _snake.contains(newHead)) {
      _endGame();
      return;
    }

    setState(() {
      _snake.add(newHead);
      if (newHead == _food) {
        _score += 10;
        _speedUp();
        _spawnFood();
      } else {
        _snake.removeAt(0);
      }
    });
  }

  bool _hitWall(Point<int> p) {
    return p.x < 0 || p.y < 0 || p.x >= _cols || p.y >= _rows;
  }

  void _spawnFood() {
    Point<int> next;
    do {
      next = Point<int>(_random.nextInt(_cols), _random.nextInt(_rows));
    } while (_snake.contains(next));
    _food = next;
  }

  void _speedUp() {
    final next = max(85.0, _tickMs - 4);
    if (next != _tickMs) {
      _tickMs = next;
      _startLoop();
    }
  }

  Future<void> _endGame() async {
    _gameTimer?.cancel();
    setState(() {
      _isRunning = false;
      _isGameOver = true;
    });
    await _saveBestScoreIfNeeded();
  }

  void _setDirection(_Direction newDirection) {
    if (!_isRunning || _isGameOver) return;

    final blocked =
        (_direction == _Direction.up && newDirection == _Direction.down) ||
        (_direction == _Direction.down && newDirection == _Direction.up) ||
        (_direction == _Direction.left && newDirection == _Direction.right) ||
        (_direction == _Direction.right && newDirection == _Direction.left);

    if (blocked) return;
    _nextDirection = newDirection;
  }

  void _onSwipe(DragEndDetails details) {
    final velocity = details.velocity.pixelsPerSecond;
    if (velocity.dx.abs() > velocity.dy.abs()) {
      if (velocity.dx > 0) {
        _setDirection(_Direction.right);
      } else {
        _setDirection(_Direction.left);
      }
    } else {
      if (velocity.dy > 0) {
        _setDirection(_Direction.down);
      } else {
        _setDirection(_Direction.up);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Snake',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF111827),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _pauseOrResume,
            icon: Icon(_isRunning ? Icons.pause : Icons.play_arrow),
            tooltip: _isRunning ? 'إيقاف مؤقت' : 'استكمال',
          ),
          IconButton(
            onPressed: _startNewGame,
            icon: const Icon(Icons.refresh),
            tooltip: 'إعادة',
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF5DB), Color(0xFFFFE8B3)],
          ),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            _infoBar(),
            const SizedBox(height: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: GestureDetector(
                  onVerticalDragEnd: _onSwipe,
                  onHorizontalDragEnd: _onSwipe,
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF0B0F19),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFFFF9E00),
                          width: 2,
                        ),
                      ),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _SnakePainter(
                                rows: _rows,
                                cols: _cols,
                                snake: _snake,
                                food: _food,
                              ),
                            ),
                          ),
                          if (_isPaused || _isGameOver)
                            Positioned.fill(
                              child: _gameOverlay(
                                title: _isGameOver
                                    ? 'انتهت اللعبة'
                                    : 'إيقاف مؤقت',
                                subtitle: _isGameOver
                                    ? 'النقاط: $_score • الأفضل: $_bestScore'
                                    : 'اضغط متابعة للاستمرار',
                                primaryText: _isGameOver
                                    ? 'إعادة اللعب'
                                    : 'متابعة',
                                onPrimary: _isGameOver
                                    ? _startNewGame
                                    : _pauseOrResume,
                                showSecondary: _isGameOver,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            _controls(),
            const SizedBox(height: 10),
            const AdBannerWidget(
              margin: EdgeInsets.symmetric(vertical: 4),
              showCloseButton: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _gameOverlay({
    required String title,
    required String subtitle,
    required String primaryText,
    required VoidCallback onPrimary,
    bool showSecondary = false,
  }) {
    return Container(
      color: Colors.black.withValues(alpha: 0.55),
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF111827),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFFF9E00)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: onPrimary,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF9E00),
                    foregroundColor: Colors.black,
                  ),
                  child: Text(primaryText),
                ),
              ),
              if (showSecondary) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() {
                        _isGameOver = false;
                      });
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white38),
                    ),
                    child: const Text('إغلاق اللوحة'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          Expanded(child: _chip('النقاط', '$_score')),
          const SizedBox(width: 8),
          Expanded(child: _chip('الأفضل', '$_bestScore')),
          const SizedBox(width: 8),
          Expanded(
            child: _chip('السرعة', '${(1000 / _tickMs).toStringAsFixed(1)}x'),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFC16B)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _controls() {
    return SizedBox(
      height: 140,
      child: Column(
        children: [
          _dirButton(
            Icons.keyboard_arrow_up,
            () => _setDirection(_Direction.up),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _dirButton(
                Icons.keyboard_arrow_left,
                () => _setDirection(_Direction.left),
              ),
              const SizedBox(width: 42),
              _dirButton(
                Icons.keyboard_arrow_right,
                () => _setDirection(_Direction.right),
              ),
            ],
          ),
          _dirButton(
            Icons.keyboard_arrow_down,
            () => _setDirection(_Direction.down),
          ),
        ],
      ),
    );
  }

  Widget _dirButton(IconData icon, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: const Color(0xFF111827),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: const Color(0xFFFF9E00)),
        ),
        child: Icon(icon, color: Colors.white),
      ),
    );
  }
}

class _SnakePainter extends CustomPainter {
  final int rows;
  final int cols;
  final List<Point<int>> snake;
  final Point<int> food;

  const _SnakePainter({
    required this.rows,
    required this.cols,
    required this.snake,
    required this.food,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cellW = size.width / cols;
    final cellH = size.height / rows;

    final gridPaint = Paint()
      ..color = const Color(0x1FFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6;

    for (int x = 0; x <= cols; x++) {
      final dx = x * cellW;
      canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), gridPaint);
    }
    for (int y = 0; y <= rows; y++) {
      final dy = y * cellH;
      canvas.drawLine(Offset(0, dy), Offset(size.width, dy), gridPaint);
    }

    final snakePaint = Paint()..color = const Color(0xFFFF9E00);
    final headPaint = Paint()..color = const Color(0xFFFFC107);
    final foodPaint = Paint()..color = const Color(0xFFFF3D00);

    for (int i = 0; i < snake.length; i++) {
      final p = snake[i];
      final rect = Rect.fromLTWH(
        p.x * cellW + 1,
        p.y * cellH + 1,
        cellW - 2,
        cellH - 2,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(4)),
        i == snake.length - 1 ? headPaint : snakePaint,
      );
    }

    final foodRect = Rect.fromLTWH(
      food.x * cellW + 2,
      food.y * cellH + 2,
      cellW - 4,
      cellH - 4,
    );
    canvas.drawOval(foodRect, foodPaint);
  }

  @override
  bool shouldRepaint(covariant _SnakePainter oldDelegate) {
    return oldDelegate.snake != snake || oldDelegate.food != food;
  }
}
