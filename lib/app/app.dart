import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:online_exam/feature/auth/splash_screen.dart';

import '../core/theme/theme.dart';
import '../feature/admit_scan/presentation/page/admit_scan_page.dart';

class ExamKiosk extends StatelessWidget {
  const ExamKiosk({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilPlusInit(
      designSize: const Size(1920, 1080),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (_, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.darkTheme,
          home: child,
        );
      },
      child: const SplashScreen(),
    );
  }
}