import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:qr_code_scanner_plus/qr_code_scanner_plus.dart';

import '../../../admitCard/candidate_details.dart';

class QRScanCard extends StatefulWidget {
  final bool isSubmitting;
  const QRScanCard({super.key, required, required this.isSubmitting});

  @override
  State<QRScanCard> createState() => _QRScanCardState();
}

class _QRScanCardState extends State<QRScanCard>
    with SingleTickerProviderStateMixin {
  final GlobalKey qrKey = GlobalKey(debugLabel: 'QR');
  bool isScanned = false;
  QRViewController? controller;

  late AnimationController _animationController;
  late Animation<double> _scanAnimation;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _scanAnimation = Tween<double>(begin: -110, end: 110).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    controller?.dispose();
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: .9.sw,
      height: 300.h,
      decoration: BoxDecoration(
        color: const Color(0xff32415D),
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: Colors.white24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.25),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18.r),
        child: Stack(
          children: [
            /// Camera
            LayoutBuilder(
              builder: (context, constraints) {
                final cutOut = constraints.maxWidth * 0.72;

                return QRView(
                  key: qrKey,
                  onQRViewCreated: _onQRViewCreated,
                  cameraFacing: CameraFacing.front,
                  overlay: QrScannerOverlayShape(
                    borderColor: Colors.redAccent,
                    borderRadius: 18,
                    borderWidth: 5,
                    borderLength: 30,
                    cutOutSize: cutOut,
                    overlayColor: Colors.black.withValues(alpha: .45),
                  ),
                );
              },
            ),

            if (!isScanned)
              AnimatedBuilder(
                animation: _scanAnimation,
                builder: (_, _) {
                  return Center(
                    child: Transform.translate(
                      offset: Offset(0, _scanAnimation.value),
                      child: Container(
                        width: 220.w,
                        height: 3.h,
                        decoration: BoxDecoration(
                          color: const Color(0xff2F6BFF),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xff2F6BFF).withValues(alpha: .8),
                              blurRadius: 12,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  void _onQRViewCreated(QRViewController controller) {
    this.controller = controller;

    controller.scannedDataStream.listen((scanData) async {
      if (isScanned) return;

      isScanned = true;

      _animationController.stop();
      await controller.pauseCamera();

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CandidateDetailsScreen(
            isSubmitting: widget.isSubmitting,
            qrData: scanData.code ?? "",
          ),
        ),
      ).then((_) {
        restartScanner();
      });
    });
  }

  Future<void> restartScanner() async {
    isScanned = false;

    _animationController.repeat(reverse: true);

    await controller?.resumeCamera();

    setState(() {});
  }
}
