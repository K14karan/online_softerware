import 'package:flutter/material.dart';

class BackgroundLayer extends StatelessWidget {
  final Widget child;

  const BackgroundLayer({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: const Color(0xff071C43),
      child: SafeArea(
        child: child,
      ),
    );
  }
}