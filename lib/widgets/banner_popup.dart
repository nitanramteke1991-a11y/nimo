import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:nimo/constant/constants.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class BannerPopupService {
  static final BannerPopupService _instance = BannerPopupService._internal();
  factory BannerPopupService() => _instance;
  BannerPopupService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _lastShownBannerKey = 'last_shown_banner';

  /// Check and show banner popup on app launch
  Future<void> checkAndShowBannerPopup(BuildContext context) async {
    try {
      // Get current banner data
      final bannerData = await _getCurrentBannerData();

      if (bannerData == null ||
          bannerData['isActive'] != true ||
          bannerData['imageUrl'] == null ||
          bannerData['imageUrl'].toString().isEmpty) {
        return;
      }

      // Check if we should show this banner (if it's different from last shown)
      final shouldShow = await _shouldShowBanner(bannerData);

      if (shouldShow && context.mounted) {
        // Small delay to ensure home screen is loaded
        await Future.delayed(const Duration(milliseconds: 500));

        if (context.mounted) {
          _showBannerPopup(context, bannerData);
        }
      }
    } catch (e) {
      debugPrint('Error checking banner popup: $e');
    }
  }

  /// Get current banner data from Firestore
  Future<Map<String, dynamic>?> _getCurrentBannerData() async {
    try {
      final DocumentSnapshot snapshot =
          await _firestore.collection('app_config').doc('banner').get();

      if (snapshot.exists && snapshot.data() != null) {
        return snapshot.data() as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      debugPrint('Error fetching banner data: $e');
      return null;
    }
  }

  /// Check if banner should be shown based on last shown data
  Future<bool> _shouldShowBanner(Map<String, dynamic> bannerData) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastShownData = prefs.getString(_lastShownBannerKey);

      if (lastShownData == null) return true;

      final lastShown = jsonDecode(lastShownData);

      // Show if image URL is different or if it's been more than 24 hours
      final lastShownTime =
          DateTime.fromMillisecondsSinceEpoch(lastShown['timestamp']);
      final now = DateTime.now();
      final hoursDifference = now.difference(lastShownTime).inHours;

      return lastShown['imageUrl'] != bannerData['imageUrl'] ||
          hoursDifference >= 24;
    } catch (e) {
      debugPrint('Error checking last shown banner: $e');
      return true;
    }
  }

  /// Save last shown banner data
  Future<void> _saveLastShownBanner(Map<String, dynamic> bannerData) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final dataToSave = {
        'imageUrl': bannerData['imageUrl'],
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      };
      await prefs.setString(_lastShownBannerKey, jsonEncode(dataToSave));
    } catch (e) {
      debugPrint('Error saving last shown banner: $e');
    }
  }

  /// Show banner popup
  void _showBannerPopup(BuildContext context, Map<String, dynamic> bannerData) {
    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withOpacity(0.7),
      builder: (context) => BannerPopupDialog(
        bannerData: bannerData,
        onClose: () {
          Navigator.of(context).pop();
          _saveLastShownBanner(bannerData);
        },
        onAction: (actionUrl) async {
          Navigator.of(context).pop();
          _saveLastShownBanner(bannerData);

          if (actionUrl != null && actionUrl.isNotEmpty) {
            await _launchUrl(actionUrl);
          }
        },
      ),
    );
  }

  /// Launch URL
  Future<void> _launchUrl(String url) async {
    try {
      final Uri uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('Error launching URL: $e');
    }
  }

  /// Force show banner popup (for testing or manual trigger)
  Future<void> forceShowBannerPopup(BuildContext context) async {
    final bannerData = await _getCurrentBannerData();

    if (bannerData != null &&
        bannerData['isActive'] == true &&
        bannerData['imageUrl'] != null &&
        bannerData['imageUrl'].toString().isNotEmpty &&
        context.mounted) {
      _showBannerPopup(context, bannerData);
    }
  }
}

class BannerPopupDialog extends StatefulWidget {
  final Map<String, dynamic> bannerData;
  final VoidCallback onClose;
  final Function(String?) onAction;

  const BannerPopupDialog({
    Key? key,
    required this.bannerData,
    required this.onClose,
    required this.onAction,
  }) : super(key: key);

  @override
  State<BannerPopupDialog> createState() => _BannerPopupDialogState();
}

class _BannerPopupDialogState extends State<BannerPopupDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.7,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutBack,
    ));

    _opacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _closeWithAnimation() {
    _animationController.reverse().then((_) {
      widget.onClose();
    });
  }

  void _actionWithAnimation() {
    _animationController.reverse().then((_) {
      widget.onAction(widget.bannerData['actionUrl']);
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final dialogWidth = screenSize.width * 0.85;
    final maxDialogWidth = 400.0;
    final finalWidth =
        dialogWidth > maxDialogWidth ? maxDialogWidth : dialogWidth;

    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Opacity(
          opacity: _opacityAnimation.value,
          child: Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.all(20),
            child: Transform.scale(
              scale: _scaleAnimation.value,
              child: Container(
                width: finalWidth,
                constraints: BoxConstraints(
                  maxHeight: screenSize.height * 0.8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 20,
                      spreadRadius: 2,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Close button
                    Align(
                      alignment: Alignment.topRight,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: GestureDetector(
                          onTap: _closeWithAnimation,
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: Colors.grey.withOpacity(0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close,
                              size: 20,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Banner Image
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      child: Column(
                        children: [
                          // Image container
                          Container(
                            width: double.infinity,
                            constraints: BoxConstraints(
                              maxHeight: screenSize.height * 0.5,
                              minHeight: 200,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 8,
                                  spreadRadius: 1,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: GestureDetector(
                                onTap: widget.bannerData['actionUrl'] != null &&
                                        widget.bannerData['actionUrl']
                                            .toString()
                                            .isNotEmpty
                                    ? _actionWithAnimation
                                    : null,
                                child: CachedNetworkImage(
                                  imageUrl: widget.bannerData['imageUrl'],
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => Container(
                                    height: 200,
                                    color: Colors.grey[100],
                                    child: const Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  ),
                                  errorWidget: (context, url, error) =>
                                      Container(
                                    height: 200,
                                    color: Colors.grey[100],
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.image_not_supported,
                                          size: 50,
                                          color: Colors.grey[400],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Failed to load image',
                                          style: TextStyle(
                                            color: Colors.grey[600],
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 20),

                          // Action buttons
                          Row(
                            children: [
                              // I Understand button
                              Expanded(
                                flex: widget.bannerData['actionUrl'] != null &&
                                        widget.bannerData['actionUrl']
                                            .toString()
                                            .isNotEmpty
                                    ? 1
                                    : 2,
                                child: ElevatedButton(
                                  onPressed: _closeWithAnimation,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        myPrimaryColor, // Purple color similar to your app
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      side:
                                          BorderSide(color: Colors.grey[300]!),
                                    ),
                                  ),
                                  child: const Text(
                                    'I Understand',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),

                              // Action button (if action URL exists)
                              if (widget.bannerData['actionUrl'] != null &&
                                  widget.bannerData['actionUrl']
                                      .toString()
                                      .isNotEmpty) ...[
                                const SizedBox(width: 12),
                                Expanded(
                                  flex: 2,
                                  child: ElevatedButton(
                                    onPressed: _actionWithAnimation,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor:
                                          myPrimaryColor, // Purple color similar to your app
                                      foregroundColor: Colors.white,
                                      elevation: 2,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: const Text(
                                      'Open Link',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// Extension to easily show banner popup
extension BannerPopupExtension on BuildContext {
  /// Check and show banner popup on app launch
  Future<void> checkAndShowBannerPopup() async {
    await BannerPopupService().checkAndShowBannerPopup(this);
  }

  /// Force show banner popup
  Future<void> forceShowBannerPopup() async {
    await BannerPopupService().forceShowBannerPopup(this);
  }
}
