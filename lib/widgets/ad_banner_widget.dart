// lib/widgets/ad_banner_widget.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../utils/constants.dart';

class AdBannerWidget extends StatefulWidget {
  final AdSize? adSize;
  final bool showCloseButton;
  final EdgeInsets margin;
  final bool autoRefresh;
  final int refreshInterval;

  const AdBannerWidget({
    super.key,
    this.adSize,
    this.showCloseButton = true,
    this.margin = const EdgeInsets.symmetric(vertical: 8.0),
    this.autoRefresh = true,
    this.refreshInterval = 90, // كل دقيقة ونصف
  });

  @override
  State<AdBannerWidget> createState() => _AdBannerWidgetState();
}

class _AdBannerWidgetState extends State<AdBannerWidget> {
  BannerAd? _bannerAd;
  bool _isAdLoaded = false;
  bool _isVisible = true;
  Timer? _refreshTimer;
  bool _hasError = false;
  int _retryCount = 0;
  final int _maxRetries = 3;

  @override
  void initState() {
    super.initState();
    // تأخير تحميل الإعلان حتى لا يؤثر على بدء التطبيق
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 1500), () {
        _loadBannerAd();
      });
    });
  }

  void _loadBannerAd() {
    if (!mounted) return;

    final adSize = widget.adSize ?? _getOptimalAdSize();

    _bannerAd = BannerAd(
      adUnitId: AdHelper.bannerId,
      size: adSize,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) return;

          setState(() {
            _isAdLoaded = true;
            _hasError = false;
            _retryCount = 0;
          });

          if (widget.autoRefresh) {
            _startAutoRefresh();
          }
        },
        onAdFailedToLoad: (ad, error) {
          if (!mounted) return;

          ad.dispose();

          setState(() {
            _isAdLoaded = false;
            _hasError = true;
          });

          if (_retryCount < _maxRetries) {
            _retryCount++;
            Future.delayed(Duration(seconds: _retryCount * 2), () {
              if (mounted) _loadBannerAd();
            });
          }
        },
      ),
    );

    _bannerAd!.load();
  }

  AdSize _getOptimalAdSize() {
    final screenWidth = MediaQuery.of(context).size.width;

    if (screenWidth >= 728) {
      return AdSize.mediumRectangle;
    } else if (screenWidth >= 468) {
      return AdSize.fullBanner;
    } else {
      return AdSize.banner;
    }
  }

  void _startAutoRefresh() {
    if (!widget.autoRefresh) return;

    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(
      Duration(seconds: widget.refreshInterval),
          (timer) {
        if (mounted && _isVisible) {
          _refreshBannerAd();
        }
      },
    );
  }

  void _refreshBannerAd() {
    if (_bannerAd != null) {
      _bannerAd!.dispose();
      _bannerAd = null;
    }

    setState(() {
      _isAdLoaded = false;
    });

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) _loadBannerAd();
    });
  }

  void _hideBanner() {
    setState(() {
      _isVisible = false;
    });

    _refreshTimer?.cancel();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('تم إخفاء الإعلان لهذه الجلسة'),
        duration: const Duration(seconds: 2),
        action: SnackBarAction(
          label: 'تراجع',
          onPressed: () {
            setState(() {
              _isVisible = true;
            });
            _loadBannerAd();
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isVisible) {
      return Container();
    }

    return Container(
      margin: widget.margin,
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              border: Border.all(
                color: Colors.grey.shade300,
                width: 0.5,
              ),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Stack(
              children: [
                if (_isAdLoaded && _bannerAd != null)
                  Container(
                    width: _bannerAd!.size.width.toDouble(),
                    height: _bannerAd!.size.height.toDouble(),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: AdWidget(ad: _bannerAd!),
                  )
                else
                  Container(
                    width: 320,
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Center(
                      child: _hasError
                          ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 20,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'فشل تحميل الإعلان',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      )
                          : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.grey.shade400,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'جاري تحميل الإعلان...',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                if (widget.showCloseButton && _isAdLoaded)
                  Positioned(
                    top: 2,
                    left: 2,
                    child: GestureDetector(
                      onTap: _hideBanner,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'إعلان',
            style: TextStyle(
              fontSize: 9,
              color: Colors.grey.shade500,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}