import 'dart:async';

import 'package:flutter/material.dart';
import 'package:online_exam/feature/printer/widgets/paper_ready_card.dart';
import 'package:online_exam/feature/printer/widgets/printer_card.dart';

class PrintingScreen extends StatefulWidget {
  const PrintingScreen({super.key});

  @override
  State<PrintingScreen> createState() => _PrintingScreenState();
}

class _PrintingScreenState extends State<PrintingScreen> {
  double progress = 0;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    startPrinting();
  }

  void startPrinting() {
    timer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      setState(() {
        progress += 0.01;

        if (progress >= 1) {
          progress = 1;
          timer.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: progress >= 1
            ? const PaperReadyCard()
            : PrinterCard(progress: progress),
      ),
    );
  }
}
