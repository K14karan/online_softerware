import 'package:flutter/material.dart';

class ProgressSection extends StatelessWidget {
  final double progress;
  final Color progressColor;

  const ProgressSection({
    super.key,
    required this.progress,
    required this.progressColor,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(50),
      child: LinearProgressIndicator(
        value: progress,
        minHeight: 10,
        backgroundColor: const Color(0xff344255),
        valueColor: AlwaysStoppedAnimation(progressColor),
      ),
    );
  }
}