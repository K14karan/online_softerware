import 'package:flutter/material.dart';
import 'package:online_exam/feature/printer/services/exam_print_service.dart';

class ActionButton extends StatefulWidget {
  final bool completed;

  const ActionButton({
    super.key,
    required this.completed,
  });

  @override
  State<ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<ActionButton> {
  bool _isPrinting = false;

  Future<void> _onPrintPressed() async {
    setState(() => _isPrinting = true);

    try {
      await ExamPrintService.printExamPaper(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Print error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isPrinting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.completed) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      width: 200,
      height: 48,
      child: ElevatedButton.icon(
        onPressed: _isPrinting ? null : _onPrintPressed,
        icon: _isPrinting
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.print, color: Colors.white, size: 18),
        label: Text(
          _isPrinting ? "Printing..." : "PRINT PAPER",
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            letterSpacing: .5,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: _isPrinting
              ? const Color(0xff065F46)
              : const Color(0xff0F8F47),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          disabledBackgroundColor: const Color(0xff065F46),
        ),
      ),
    );
  }
}