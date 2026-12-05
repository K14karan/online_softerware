import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:online_exam/feature/admitCard/model/candidate_model.dart';
import 'package:online_exam/feature/iris/iris_scan_screen.dart';

import '../../core/services/voice_service.dart';
import 'bloc/face_recognition_bloc.dart';
import 'bloc/face_recognition_event.dart';
import 'bloc/face_recognition_state.dart';
import 'widget/face_detector_widget.dart';
import 'widget/face_painter.dart';

class FaceRecognitionScreen extends StatelessWidget {
  final bool isSubmitting;
  final CandidateModel? candidate;

  const FaceRecognitionScreen({
    super.key,
    this.isSubmitting = false,
    this.candidate,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider<FaceRecognitionBloc>(
      create: (context) => FaceRecognitionBloc()..add(const StartFaceScanEvent()),
      child: FaceRecognitionView(
        isSubmitting: isSubmitting,
        candidate: candidate,
      ),
    );
  }
}

class FaceRecognitionView extends StatefulWidget {
  final bool isSubmitting;
  final CandidateModel? candidate;

  const FaceRecognitionView({
    super.key,
    required this.isSubmitting,
    this.candidate,
  });

  @override
  State<FaceRecognitionView> createState() => _FaceRecognitionViewState();
}

class _FaceRecognitionViewState extends State<FaceRecognitionView>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    VoiceService.instance.play(VoiceService.faceScan, owner: this);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _pulseAnim = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    VoiceService.instance.stop(owner: this);
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<FaceRecognitionBloc, FaceRecognitionState>(
      listener: (context, state) {
        if (state is FaceRecognitionSuccess && !_hasNavigated) {
          _hasNavigated = true;
          VoiceService.instance.stop(owner: this);
          _pulseController.stop();
          Future.delayed(const Duration(milliseconds: 800), () {
            if (!mounted || !context.mounted) return;
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => IrisScanScreen(
                  isSubmitting: widget.isSubmitting,
                  candidate: widget.candidate,
                ),
              ),
            );
          });
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xff061731),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 40.w, vertical: 20.h),
            child: Column(
              children: [
                SizedBox(height: 10.h),

                // ── Title ──
                Text(
                  'Biometric Face Verification',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 90.sp,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),

                SizedBox(height: 6.h),

                Text(
                  'Align your face within the scanner frame',
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: 60.sp,
                  ),
                ),

                // Candidate details badge if available
                if (widget.candidate != null) ...[
                  SizedBox(height: 10.h),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10.r),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(
                          radius: 18.r,
                          backgroundColor: const Color(0xff2F6BFF),
                          backgroundImage: widget.candidate!.getImageProvider(),
                          child: widget.candidate!.getImageProvider() == null
                              ? Icon(Icons.person, color: Colors.white70, size: 24.sp)
                              : null,
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          "${widget.candidate!.name} (${widget.candidate!.rollNo})",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 40.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                SizedBox(height: 25.h),

                // ── Live Guidance Status Pill ──
                const _GuidanceBanner(),

                SizedBox(height: 20.h),

                // ── Camera Card ──
                _CameraCard(pulseAnim: _pulseAnim),

                SizedBox(height: 22.h),

                // ── Verification Checklist ──
                BlocBuilder<FaceRecognitionBloc, FaceRecognitionState>(
                  builder: (context, state) {
                    return _ChecklistCard(
                      faceDetected: state.faceDetected,
                      livenessCheck: state.livenessCheck,
                      identityMatch: state.identityMatch,
                    );
                  },
                ),

                SizedBox(height: 18.h),

                // ── Tip / Retry Actions ──
                BlocBuilder<FaceRecognitionBloc, FaceRecognitionState>(
                  builder: (context, state) {
                    if (state is FaceRecognitionFailure) {
                      return Column(
                        children: [
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 20.w),
                            decoration: BoxDecoration(
                              color: const Color(0xff3B1219),
                              borderRadius: BorderRadius.circular(14.r),
                              border: Border.all(color: const Color(0xffEF4444)),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.error_outline, color: const Color(0xffEF4444), size: 60.sp),
                                SizedBox(width: 12.w),
                                Expanded(
                                  child: Text(
                                    state.error,
                                    style: TextStyle(
                                      color: const Color(0xffEF4444),
                                      fontSize: 60.sp,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 15.h),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xff2F6BFF),
                              padding: EdgeInsets.symmetric(horizontal: 40.w, vertical: 15.h),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                            ),
                            onPressed: () {
                              context.read<FaceRecognitionBloc>().add(RetryFaceScanEvent());
                            },
                            icon: const Icon(Icons.refresh, color: Colors.white),
                            label: Text(
                              "Retry Verification",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 65.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      );
                    }

                    if (state is FaceRecognitionSuccess) {
                      return Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(vertical: 16.h),
                        decoration: BoxDecoration(
                          color: const Color(0xff0F2A1A),
                          borderRadius: BorderRadius.circular(14.r),
                          border: Border.all(color: const Color(0xff22C55E)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.check_circle,
                                color: const Color(0xff22C55E), size: 65.sp),
                            SizedBox(width: 10.w),
                            Text(
                              'Verified! Redirecting...',
                              style: TextStyle(
                                color: const Color(0xff22C55E),
                                fontSize: 70.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return Container();
                  },
                ),

                SizedBox(height: 20.h),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// Guidance Banner Widget
// ─────────────────────────────────────────
class _GuidanceBanner extends StatelessWidget {
  const _GuidanceBanner();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FaceRecognitionBloc, FaceRecognitionState>(
      builder: (context, state) {
        Color statusColor = const Color(0xff2F6BFF);
        IconData iconData = Icons.center_focus_weak;

        if (state is FaceRecognitionSuccess) {
          statusColor = const Color(0xff22C55E);
          iconData = Icons.verified_user;
        } else if (state is FaceRecognitionFailure) {
          statusColor = const Color(0xffEF4444);
          iconData = Icons.gpp_bad;
        } else if (state.scanProgress > 0) {
          statusColor = const Color(0xff00F2FE);
          iconData = Icons.sync;
        }

        return Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h),
          decoration: BoxDecoration(
            color: const Color(0xff0E2447),
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: statusColor.withValues(alpha: 0.5), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: statusColor.withValues(alpha: 0.15),
                blurRadius: 10,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(iconData, color: statusColor, size: 55.sp),
                  SizedBox(width: 10.w),
                  Flexible(
                    child: Text(
                      state.statusMessage,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 62.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              if (state.scanProgress > 0 && state is! FaceRecognitionSuccess && state is! FaceRecognitionFailure) ...[
                SizedBox(height: 10.h),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10.r),
                  child: LinearProgressIndicator(
                    value: state.scanProgress,
                    backgroundColor: Colors.white12,
                    valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                    minHeight: 6.h,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────
// Camera Card Widget
// ─────────────────────────────────────────
class _CameraCard extends StatelessWidget {
  final Animation<double> pulseAnim;

  const _CameraCard({required this.pulseAnim});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FaceRecognitionBloc, FaceRecognitionState>(
      builder: (context, state) {
        final isSuccess = state is FaceRecognitionSuccess;
        final isFailure = state is FaceRecognitionFailure;

        final borderColor = isSuccess
            ? const Color(0xff22C55E)
            : isFailure
                ? const Color(0xffEF4444)
                : state.scanProgress > 0
                    ? const Color(0xff00F2FE)
                    : const Color(0xff2F6BFF);

        final bgColor = isSuccess
            ? const Color(0xff0F2A1A)
            : isFailure
                ? const Color(0xff2A1215)
                : const Color(0xff162846);

        return Container(
          width: double.infinity,
          padding: EdgeInsets.all(35.w),
          decoration: BoxDecoration(
            color: const Color(0xff0E2243),
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            children: [
              AnimatedBuilder(
                animation: pulseAnim,
                builder: (context, child) {
                  return Transform.scale(
                    scale: (!isSuccess && !isFailure) ? pulseAnim.value : 1.0,
                    child: child,
                  );
                },
                child: Container(
                  width: double.infinity,
                  height: 550.h,
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(50.r),
                    border: Border.all(color: borderColor, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: borderColor.withValues(alpha: 0.3),
                        blurRadius: 15,
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(46.r),
                    child: isSuccess
                        ? Center(
                            child: Icon(
                              Icons.verified,
                              color: const Color(0xff22C55E),
                              size: 260.sp,
                            ),
                          )
                        : isFailure
                            ? Center(
                                child: Icon(
                                  Icons.cancel,
                                  color: const Color(0xffEF4444),
                                  size: 260.sp,
                                ),
                              )
                            : Stack(
                                fit: StackFit.expand,
                                children: [
                                  FaceDetectorWidget(
                                    onFacesDetected: (faces, imageSize, rotation) {
                                      context.read<FaceRecognitionBloc>().add(
                                            FacesDetectedEvent(
                                              faces: faces,
                                              imageSize: imageSize,
                                              rotation: rotation,
                                            ),
                                          );
                                    },
                                    customOverlay: (controller) {
                                      if (state.imageSize == null ||
                                          state.faces.isEmpty ||
                                          state.rotation == null) {
                                        return const SizedBox.shrink();
                                      }
                                      return CustomPaint(
                                        painter: FacePainter(
                                          state.faces,
                                          state.imageSize!,
                                          state.rotation!,
                                          controller.description.lensDirection,
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────
// Checklist Card Widget
// ─────────────────────────────────────────
class _ChecklistCard extends StatelessWidget {
  final bool faceDetected;
  final bool livenessCheck;
  final bool identityMatch;

  const _ChecklistCard({
    required this.faceDetected,
    required this.livenessCheck,
    required this.identityMatch,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: const Color(0xff0E2243),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'VERIFICATION  STATUS',
            style: TextStyle(
              color: Colors.white54,
              fontSize: 55.sp,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
          SizedBox(height: 14.h),
          _CheckItem(label: 'Face Framing & Alignment', done: faceDetected),
          SizedBox(height: 10.h),
          _CheckItem(label: 'Liveness & Anti-Spoofing', done: livenessCheck),
          SizedBox(height: 10.h),
          _CheckItem(label: 'Candidate DB Feature Match', done: identityMatch),
        ],
      ),
    );
  }
}

class _CheckItem extends StatelessWidget {
  final String label;
  final bool done;

  const _CheckItem({required this.label, required this.done});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      child: Row(
        key: ValueKey(done),
        children: [
          Icon(
            done ? Icons.check_circle : Icons.radio_button_unchecked,
            color: done ? const Color(0xff22C55E) : Colors.white38,
            size: 55.sp,
          ),
          SizedBox(width: 10.w),
          Text(
            label,
            style: TextStyle(
              color: done ? const Color(0xff22C55E) : Colors.white60,
              fontSize: 62.sp,
              fontWeight: done ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}


