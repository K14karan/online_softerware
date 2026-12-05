import 'package:flutter/material.dart';
import '../printer/printing_screen.dart';
import '../qrCode/presentation/qr_code_screen.dart';
import 'choose_mode.dart';




class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController controller;
  late Animation<double> scaleAnimation;
  late Animation<double> opacityAnimation;

  @override
  void initState() {
    super.initState();

    controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    scaleAnimation = Tween<double>(
      begin: 0.7,
      end: 1,
    ).animate(CurvedAnimation(parent: controller, curve: Curves.easeOutBack));

    opacityAnimation = Tween<double>(begin: 0, end: 1).animate(controller);

    controller.forward();

    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      // Navigator.push(
      //   context,
      //  MaterialPageRoute(builder: (_) => const QrCodeScreen()),
      //        // MaterialPageRoute(builder: (_) => const PrintingScreen()),
      //  //     MaterialPageRoute(builder: (_) => const FingerprintScreen()),
      //  );
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ExamModePage(
            onModeSelected: (examType) {
              debugPrint('Selected Mode: $examType');
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => QrCodeScreen(examType: examType),
                ),
              );
            },
          ),
        ),
      );
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: FadeTransition(
        opacity: opacityAnimation,
        child: ScaleTransition(
          scale: scaleAnimation,
          child: Center(
            child: Image.asset(
              // "assets/pariksha.jpg",
              "assets/appLogo.png",
              height: 350,
              width: 350,
            ),
          ),
        )
      ),

    );
  }
}
