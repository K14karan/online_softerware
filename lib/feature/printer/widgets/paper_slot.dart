import 'package:flutter/material.dart';

class PaperSlot extends StatelessWidget {
  const PaperSlot({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 90,
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xff050A1E),
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(18),
        ),
      ),
      child: Center(
        child: Container(
          width: 300,
          height: 42,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Icon(
            Icons.description_outlined,
            size: 28,
            color: Colors.black,
          ),
        ),
      ),
    );
  }
}