import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

class FingerprintCard extends StatefulWidget {
  final bool isScanning;
  final bool isSuccess;
  final String? errorMessage;
  final String statusMessage;

  const FingerprintCard({
    super.key,
    this.isScanning = false,
    this.isSuccess = false,
    this.errorMessage,
    this.statusMessage = "Place thumb on Mantra MFS110 scanner",
  });

  @override
  State<FingerprintCard> createState() => _FingerprintCardState();
}

class _FingerprintCardState extends State<FingerprintCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scanAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _scanAnimation = Tween<double>(begin: 0.05, end: 0.95).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );

    if (widget.isScanning) {
      _animationController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant FingerprintCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isScanning && !_animationController.isAnimating) {
      _animationController.repeat(reverse: true);
      HapticFeedback.mediumImpact();
    } else if (!widget.isScanning && _animationController.isAnimating) {
      _animationController.stop();
      _animationController.reset();
      if (widget.isSuccess) {
        HapticFeedback.heavyImpact();
      } else if (widget.errorMessage != null) {
        HapticFeedback.vibrate();
      }
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Color iconColor = Colors.white54;
    IconData iconData = Icons.fingerprint;
    Color borderAccent = Colors.white24;

    if (widget.isSuccess) {
      iconColor = const Color(0xff00E676);
      iconData = Icons.check_circle;
      borderAccent = const Color(0xff00E676);
    } else if (widget.errorMessage != null) {
      iconColor = const Color(0xffFF5252);
      iconData = Icons.error;
      borderAccent = const Color(0xffFF5252);
    } else if (widget.isScanning) {
      iconColor = const Color(0xff00E5FF);
      iconData = Icons.fingerprint;
      borderAccent = const Color(0xff00E5FF);
    }

    final double boxDimension = 300.w;

    return Container(
      width: 0.94.sw,
      padding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 16.w),
      decoration: BoxDecoration(
        color: const Color(0xff162846),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: borderAccent,
          width: widget.isScanning || widget.isSuccess ? 2.0 : 1.0,
        ),
        boxShadow: widget.isScanning
            ? [
                BoxShadow(
                  color: const Color(0xff00E5FF).withValues(alpha: 0.25),
                  blurRadius: 16.r,
                  spreadRadius: 2.r,
                ),
              ]
            : (widget.isSuccess
                ? [
                    BoxShadow(
                      color: const Color(0xff00E676).withValues(alpha: 0.25),
                      blurRadius: 16.r,
                      spreadRadius: 2.r,
                    ),
                  ]
                : []),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Live status badge
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: widget.isSuccess
                  ? const Color(0xff00E676).withValues(alpha: 0.15)
                  : (widget.errorMessage != null
                      ? const Color(0xffFF5252).withValues(alpha: 0.15)
                      : const Color(0xff00E5FF).withValues(alpha: 0.15)),
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(
                color: borderAccent.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.isScanning) ...[
                  SizedBox(
                    width: 16.sp,
                    height: 16.sp,
                    child: const CircularProgressIndicator(
                      strokeWidth: 2.0,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(Color(0xff00E5FF)),
                    ),
                  ),
                  SizedBox(width: 8.w),
                ],
                Text(
                  widget.isScanning
                      ? "SCANNER ACTIVE - PLACE THUMB NOW"
                      : (widget.isSuccess
                          ? "SCAN SUCCESSFUL"
                          : (widget.errorMessage != null
                              ? "SCAN ERROR"
                              : "SCANNER READY")),
                  style: TextStyle(
                    color: borderAccent,
                    fontSize: 38.sp,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.0,
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 10.h),

          // Scanner Box
          SizedBox(
            width: boxDimension,
            height: boxDimension,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: boxDimension,
                  height: boxDimension,
                  decoration: BoxDecoration(
                    color: const Color(0xff0C1A30),
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(color: borderAccent.withValues(alpha: 0.4)),
                  ),
                  child: Icon(
                    iconData,
                    size: 220.sp,
                    color: iconColor,
                  ),
                ),

                // Animated Laser Line moving up & down
                if (widget.isScanning)
                  AnimatedBuilder(
                    animation: _scanAnimation,
                    builder: (context, child) {
                      return Positioned(
                        top: _scanAnimation.value * (boxDimension - 14.h),
                        child: Container(
                          width: boxDimension - 20.w,
                          height: 4.h,
                          decoration: BoxDecoration(
                            color: const Color(0xff00E5FF),
                            borderRadius: BorderRadius.circular(2.r),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xff00E5FF),
                                blurRadius: 10.r,
                                spreadRadius: 2.r,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),

          SizedBox(height: 10.h),

          // Primary status message
          Text(
            widget.statusMessage,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: widget.isSuccess
                  ? const Color(0xff00E676)
                  : (widget.errorMessage != null
                      ? const Color(0xffFF5252)
                      : Colors.white),
              fontSize: 46.sp,
              fontWeight: FontWeight.bold,
            ),
          ),

          if (widget.errorMessage != null) ...[
            SizedBox(height: 6.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12.w),
              child: Text(
                widget.errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 38.sp,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
