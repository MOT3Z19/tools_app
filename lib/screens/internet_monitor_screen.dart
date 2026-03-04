import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../widgets/ad_banner_widget.dart';

class InternetMonitorScreen extends StatefulWidget {
  const InternetMonitorScreen({super.key});

  @override
  State<InternetMonitorScreen> createState() => _InternetMonitorScreenState();
}

enum TestPhase { idle, checking, download, upload, analyzing, done }

class _InternetMonitorScreenState extends State<InternetMonitorScreen> {
  bool _isRunning = false;
  bool _isConnected = false;

  TestPhase _phase = TestPhase.idle;
  String _connectionStatus = 'Tap to start speed test';

  String _selectedRegion = 'Global';
  int _selectedSizeMb = 10;

  TestServer? _bestServer;

  double _pingMs = 0;
  double _jitterMs = 0;
  double _packetLossPercent = 0;
  double _dnsLookupMs = 0;

  double _downloadMbps = 0;
  double _uploadMbps = 0;

  double _currentDownload = 0;
  double _currentUpload = 0;

  final List<double> _downloadSeries = [];
  final List<double> _uploadSeries = [];
  final List<SpeedHistoryItem> _history = [];

  final List<TestServer> _servers = const [
    TestServer(name: 'Cloudflare DNS', ip: '1.1.1.1', region: 'Global'),
    TestServer(name: 'Google DNS', ip: '8.8.8.8', region: 'Global'),
    TestServer(name: 'OpenDNS', ip: '208.67.222.222', region: 'US'),
    TestServer(name: 'Quad9', ip: '9.9.9.9', region: 'US'),
    TestServer(name: 'AdGuard DNS', ip: '94.140.14.14', region: 'Europe'),
    TestServer(name: 'Cloudflare Secondary', ip: '1.0.0.1', region: 'Asia'),
  ];

  final Map<int, List<String>> _downloadUrls = const {
    10: [
      'https://proof.ovh.net/files/10Mb.dat',
      'https://speed.hetzner.de/10MB.bin',
    ],
    20: [
      'https://proof.ovh.net/files/20Mb.dat',
      'https://speed.hetzner.de/20MB.bin',
    ],
  };

  Future<void> _runFullTest() async {
    if (_isRunning) {
      return;
    }

    setState(() {
      _isRunning = true;
      _isConnected = false;
      _phase = TestPhase.checking;
      _connectionStatus = 'Checking connection...';
      _bestServer = null;
      _pingMs = 0;
      _jitterMs = 0;
      _packetLossPercent = 0;
      _dnsLookupMs = 0;
      _downloadMbps = 0;
      _uploadMbps = 0;
      _currentDownload = 0;
      _currentUpload = 0;
      _downloadSeries.clear();
      _uploadSeries.clear();
    });

    final server = await _selectBestServer();

    if (!mounted) {
      return;
    }

    if (server == null) {
      setState(() {
        _isConnected = false;
        _connectionStatus = 'No reachable server';
        _phase = TestPhase.done;
        _isRunning = false;
      });
      return;
    }

    final metrics = await _measureNetworkMetrics(server);
    if (!mounted) {
      return;
    }

    setState(() {
      _bestServer = server;
      _isConnected = metrics.successCount > 0;
      _pingMs = metrics.avgPing;
      _jitterMs = metrics.jitter;
      _packetLossPercent = metrics.packetLossPercent;
      _dnsLookupMs = metrics.dnsLookupMs;
      _connectionStatus = _isConnected ? 'Connected' : 'Weak connection';
    });

    if (!_isConnected) {
      setState(() {
        _phase = TestPhase.done;
        _isRunning = false;
      });
      return;
    }

    setState(() {
      _phase = TestPhase.download;
      _connectionStatus = 'Testing download...';
    });
    _downloadMbps = await _testDownloadSpeed();

    if (!mounted) {
      return;
    }

    setState(() {
      _phase = TestPhase.upload;
      _connectionStatus = 'Testing upload...';
    });
    _uploadMbps = await _testUploadSpeed();

    if (!mounted) {
      return;
    }

    setState(() {
      _phase = TestPhase.analyzing;
      _connectionStatus = 'Analyzing result...';
    });

    await Future<void>.delayed(const Duration(milliseconds: 450));

    if (!mounted) {
      return;
    }

    setState(() {
      _phase = TestPhase.done;
      _connectionStatus = 'Test completed';
      _isRunning = false;
      _addToHistory();
    });
  }

  Future<TestServer?> _selectBestServer() async {
    final candidates = _selectedRegion == 'Global'
        ? _servers
        : _servers.where((s) => s.region == _selectedRegion).toList();

    int bestPing = 1 << 30;
    TestServer? best;

    for (final server in candidates) {
      final ping = await _pingServer(server.ip, attempts: 2);
      if (ping > 0 && ping < bestPing) {
        bestPing = ping;
        best = server;
      }
    }

    if (best != null) {
      return best;
    }

    for (final server in _servers) {
      final ping = await _pingServer(server.ip, attempts: 1);
      if (ping > 0) {
        return server;
      }
    }

    return null;
  }

  Future<NetworkMetrics> _measureNetworkMetrics(TestServer server) async {
    const attempts = 8;
    final pings = <int>[];

    final dnsWatch = Stopwatch()..start();
    try {
      await InternetAddress.lookup(server.ip);
    } catch (_) {}
    dnsWatch.stop();

    for (int i = 0; i < attempts; i++) {
      final ping = await _pingServer(server.ip, attempts: 1);
      if (ping > 0) {
        pings.add(ping);
      }
      await Future<void>.delayed(const Duration(milliseconds: 80));
    }

    final success = pings.length;
    final loss = ((attempts - success) / attempts) * 100;

    double avg = 0;
    if (pings.isNotEmpty) {
      avg = pings.reduce((a, b) => a + b) / pings.length;
    }

    double jitter = 0;
    if (pings.length > 1) {
      final diffs = <int>[];
      for (int i = 1; i < pings.length; i++) {
        diffs.add((pings[i] - pings[i - 1]).abs());
      }
      jitter = diffs.reduce((a, b) => a + b) / diffs.length;
    }

    return NetworkMetrics(
      avgPing: avg,
      jitter: jitter,
      packetLossPercent: loss,
      dnsLookupMs: dnsWatch.elapsedMilliseconds.toDouble(),
      successCount: success,
    );
  }

  Future<int> _pingServer(String ip, {required int attempts}) async {
    int best = -1;
    for (int i = 0; i < attempts; i++) {
      try {
        final watch = Stopwatch()..start();
        final socket = await Socket.connect(
          ip,
          53,
          timeout: const Duration(seconds: 2),
        );
        socket.destroy();
        watch.stop();
        final ms = watch.elapsedMilliseconds;
        if (best < 0 || ms < best) {
          best = ms;
        }
      } catch (_) {}
    }
    return best;
  }

  Future<double> _testDownloadSpeed() async {
    final urls = _downloadUrls[_selectedSizeMb] ?? _downloadUrls[10]!;
    final runs = 2;
    final speeds = <double>[];

    for (int run = 0; run < runs; run++) {
      final speed = await _downloadOnce(urls);
      if (speed > 0) {
        speeds.add(speed);
      }
    }

    if (speeds.isEmpty) {
      return 0;
    }
    return speeds.reduce((a, b) => a + b) / speeds.length;
  }

  Future<double> _downloadOnce(List<String> urls) async {
    for (final url in urls) {
      final client = HttpClient();
      try {
        final watch = Stopwatch()..start();
        int bytes = 0;

        final request = await client.getUrl(Uri.parse(url));
        final response = await request.close();

        if (response.statusCode < 200 || response.statusCode >= 400) {
          continue;
        }

        await for (final chunk in response) {
          bytes += chunk.length;
          final sec = watch.elapsedMilliseconds / 1000;
          if (sec > 0 && mounted) {
            final mbps = (bytes * 8) / (1024 * 1024 * sec);
            setState(() {
              _currentDownload = mbps;
              _appendSeries(_downloadSeries, mbps);
            });
          }
        }

        watch.stop();
        final sec = max(0.001, watch.elapsedMilliseconds / 1000);
        return (bytes * 8) / (1024 * 1024 * sec);
      } catch (_) {
      } finally {
        client.close(force: true);
      }
    }

    return 0;
  }

  Future<double> _testUploadSpeed() async {
    const endpoint = 'https://httpbin.org/post';
    final runs = 2;
    final speeds = <double>[];

    for (int i = 0; i < runs; i++) {
      final speed = await _uploadOnce(endpoint);
      if (speed > 0) {
        speeds.add(speed);
      }
    }

    if (speeds.isEmpty) {
      return 0;
    }
    return speeds.reduce((a, b) => a + b) / speeds.length;
  }

  Future<double> _uploadOnce(String endpoint) async {
    final client = HttpClient();
    try {
      final payloadMb = _selectedSizeMb.clamp(10, 20);
      final totalBytes = payloadMb * 1024 * 1024;
      final random = Random();
      final bytes = Uint8List.fromList(
        List<int>.generate(totalBytes, (_) => random.nextInt(256)),
      );

      final watch = Stopwatch()..start();
      final req = await client.postUrl(Uri.parse(endpoint));
      req.headers.contentType = ContentType.binary;
      req.headers.set('Content-Length', totalBytes.toString());

      const chunkSize = 64 * 1024;
      int sent = 0;
      while (sent < totalBytes) {
        final end = min(sent + chunkSize, totalBytes);
        req.add(bytes.sublist(sent, end));
        sent = end;

        final sec = watch.elapsedMilliseconds / 1000;
        if (sec > 0 && mounted) {
          final mbps = (sent * 8) / (1024 * 1024 * sec);
          setState(() {
            _currentUpload = mbps;
            _appendSeries(_uploadSeries, mbps);
          });
        }
      }

      final response = await req.close();
      await response.drain<void>();
      watch.stop();

      final sec = max(0.001, watch.elapsedMilliseconds / 1000);
      return (totalBytes * 8) / (1024 * 1024 * sec);
    } catch (_) {
      return 0;
    } finally {
      client.close(force: true);
    }
  }

  void _appendSeries(List<double> list, double value) {
    list.add(value);
    if (list.length > 40) {
      list.removeAt(0);
    }
  }

  void _addToHistory() {
    _history.insert(
      0,
      SpeedHistoryItem(
        date: DateTime.now(),
        serverName: _bestServer?.name ?? '-',
        downloadMbps: _downloadMbps,
        uploadMbps: _uploadMbps,
        pingMs: _pingMs,
      ),
    );

    if (_history.length > 6) {
      _history.removeLast();
    }
  }

  String _phaseText() {
    return switch (_phase) {
      TestPhase.idle => 'Idle',
      TestPhase.checking => 'Checking',
      TestPhase.download => 'Download',
      TestPhase.upload => 'Upload',
      TestPhase.analyzing => 'Analyzing',
      TestPhase.done => 'Done',
    };
  }

  double get _gaugeSpeed {
    if (_phase == TestPhase.upload) return _currentUpload;
    if (_phase == TestPhase.download || _phase == TestPhase.checking) {
      return _currentDownload;
    }
    return _downloadMbps;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF090A14),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111320),
        elevation: 0,
        foregroundColor: Colors.white,
        title: const Text('FlashSpeed'),
        actions: [
          IconButton(
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Column(
                children: [
                  _networkLabel(),
                  const SizedBox(height: 18),
                  _speedGauge(),
                  const SizedBox(height: 18),
                  _statsGrid(),
                  const SizedBox(height: 18),
                  _historyChart(),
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
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFFFF4F3F),
        foregroundColor: Colors.white,
        onPressed: _isRunning ? null : _runFullTest,
        child: _isRunning
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(Colors.white),
                ),
              )
            : const Icon(Icons.play_arrow_rounded),
      ),
    );
  }

  Widget _networkLabel() {
    final connectionLabel = _selectedRegion == 'Global'
        ? 'Mobile Data'
        : _selectedRegion;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.signal_cellular_alt_rounded,
              color: Colors.white70,
              size: 17,
            ),
            const SizedBox(width: 6),
            Text(
              connectionLabel,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          _isRunning ? _phaseText() : _connectionStatus,
          style: const TextStyle(color: Colors.white54, fontSize: 11),
        ),
      ],
    );
  }

  Widget _speedGauge() {
    final speed = _gaugeSpeed;
    final progress = (speed / 120).clamp(0.0, 1.0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1020),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF262A3C)),
      ),
      child: Column(
        children: [
          SizedBox(
            width: 220,
            height: 220,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 210,
                  height: 210,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF252A3D),
                      width: 7,
                    ),
                  ),
                ),
                SizedBox(
                  width: 210,
                  height: 210,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 7,
                    backgroundColor: Colors.transparent,
                    valueColor: const AlwaysStoppedAnimation(Color(0xFFC6B9FF)),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      speed.toStringAsFixed(1),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 52,
                        height: 1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Mbps',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 28,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isRunning ? 'Testing...' : 'Tap start to run speed test',
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statsGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 1.62,
      children: [
        _metricCard(
          title: 'DOWNLOAD',
          value: '${_downloadMbps.toStringAsFixed(1)} Mbps',
          color: const Color(0xFF35D06C),
          icon: Icons.download_rounded,
        ),
        _metricCard(
          title: 'UPLOAD',
          value: '${_uploadMbps.toStringAsFixed(1)} Mbps',
          color: const Color(0xFF2E9BFF),
          icon: Icons.upload_rounded,
        ),
        _metricCard(
          title: 'PING',
          value: '${_pingMs.toStringAsFixed(0)} ms',
          color: const Color(0xFFF7A528),
          icon: Icons.network_ping_rounded,
        ),
        _metricCard(
          title: 'JITTER',
          value: '${_jitterMs.toStringAsFixed(1)} ms',
          color: const Color(0xFFC44CFF),
          icon: Icons.multiline_chart_rounded,
        ),
      ],
    );
  }

  Widget _metricCard({
    required String title,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF0F1221),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.6)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.08),
            blurRadius: 10,
            spreadRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(
                  color: color.withValues(alpha: 0.9),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 28,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _historyChart() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF0F1221),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF2E3346)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Speed History',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: const [
              _HistoryLegend(label: 'Download', color: Color(0xFF35D06C)),
              SizedBox(width: 12),
              _HistoryLegend(label: 'Upload', color: Color(0xFF2E9BFF)),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 150,
            child: CustomPaint(
              painter: _SpeedChartPainter(
                downloadSeries: _downloadSeries,
                uploadSeries: _uploadSeries,
              ),
              child: const SizedBox.expand(),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: const [
              Text(
                '0 Mbps',
                style: TextStyle(color: Colors.white38, fontSize: 11),
              ),
              Spacer(),
              Text(
                'Live',
                style: TextStyle(color: Colors.white38, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openSettings() {
    final regions = ['Global', 'US', 'Europe', 'Asia'];

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF111426),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Settings',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedRegion,
                dropdownColor: const Color(0xFF171A2A),
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Server Region',
                  labelStyle: TextStyle(color: Colors.white70),
                  border: OutlineInputBorder(),
                ),
                items: regions
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedRegion = value);
                  }
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text(
                    'Test Size',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(width: 10),
                  ChoiceChip(
                    label: const Text('10MB'),
                    selected: _selectedSizeMb == 10,
                    onSelected: (_) => setState(() => _selectedSizeMb = 10),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('20MB'),
                    selected: _selectedSizeMb == 20,
                    onSelected: (_) => setState(() => _selectedSizeMb = 20),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Server: ${_bestServer?.name ?? '-'} | DNS ${_dnsLookupMs.toStringAsFixed(0)} ms',
                style: const TextStyle(color: Colors.white60, fontSize: 12),
              ),
              const SizedBox(height: 6),
              Text(
                'Packet Loss: ${_packetLossPercent.toStringAsFixed(1)}%',
                style: const TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
        );
      },
    );
  }
}

class TestServer {
  final String name;
  final String ip;
  final String region;

  const TestServer({
    required this.name,
    required this.ip,
    required this.region,
  });
}

class NetworkMetrics {
  final double avgPing;
  final double jitter;
  final double packetLossPercent;
  final double dnsLookupMs;
  final int successCount;

  const NetworkMetrics({
    required this.avgPing,
    required this.jitter,
    required this.packetLossPercent,
    required this.dnsLookupMs,
    required this.successCount,
  });
}

class SpeedHistoryItem {
  final DateTime date;
  final String serverName;
  final double downloadMbps;
  final double uploadMbps;
  final double pingMs;

  const SpeedHistoryItem({
    required this.date,
    required this.serverName,
    required this.downloadMbps,
    required this.uploadMbps,
    required this.pingMs,
  });
}

class _HistoryLegend extends StatelessWidget {
  final String label;
  final Color color;

  const _HistoryLegend({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }
}

class _SpeedChartPainter extends CustomPainter {
  final List<double> downloadSeries;
  final List<double> uploadSeries;

  const _SpeedChartPainter({
    required this.downloadSeries,
    required this.uploadSeries,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF0C1020), Color(0xFF090C19)],
      ).createShader(Offset.zero & size)
      ..style = PaintingStyle.fill;

    final gridPaint = Paint()
      ..color = const Color(0x22FFFFFF)
      ..strokeWidth = 1;

    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(10)),
      bgPaint,
    );

    for (int i = 1; i <= 3; i++) {
      final y = (size.height / 4) * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    _drawSeries(
      canvas,
      size,
      series: downloadSeries,
      lineColor: const Color(0xFF35D06C),
      fillColor: const Color(0x5535D06C),
    );

    _drawSeries(
      canvas,
      size,
      series: uploadSeries,
      lineColor: const Color(0xFF2E9BFF),
      fillColor: const Color(0x44319CFF),
    );
  }

  void _drawSeries(
    Canvas canvas,
    Size size, {
    required List<double> series,
    required Color lineColor,
    required Color fillColor,
  }) {
    if (series.length < 2) return;

    final maxVal = [...series, 5.0].reduce(max);
    final linePath = Path();

    for (int i = 0; i < series.length; i++) {
      final x = (i / (series.length - 1)) * size.width;
      final y = size.height - ((series[i] / maxVal) * size.height);
      if (i == 0) {
        linePath.moveTo(x, y);
      } else {
        linePath.lineTo(x, y);
      }
    }

    final fillPath = Path.from(linePath)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.3
      ..style = PaintingStyle.stroke;

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(linePath, linePaint);

    final lastX = size.width;
    final lastY = size.height - ((series.last / maxVal) * size.height);
    final pointPaint = Paint()..color = lineColor;
    canvas.drawCircle(Offset(lastX, lastY), 4.3, pointPaint);
  }

  @override
  bool shouldRepaint(covariant _SpeedChartPainter oldDelegate) {
    return oldDelegate.downloadSeries != downloadSeries ||
        oldDelegate.uploadSeries != uploadSeries;
  }
}
