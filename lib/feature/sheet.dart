import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_email_sender/flutter_email_sender.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:online_exam/feature/qrCode/presentation/qr_code_screen.dart';

import '../core/services/voice_service.dart';

class SuccessfulScreen extends StatefulWidget {
  /// instead of the OMR sheet.
  final String? answerSheetPath;
  final String? candidateName;
  final String rollNo;
  final String examName;

  const SuccessfulScreen({
    super.key,
    this.answerSheetPath,
    this.candidateName,
    this.rollNo = '',
    this.examName = '',
  });

  @override
  State<SuccessfulScreen> createState() => _SuccessfulScreenState();
}

class _SuccessfulScreenState extends State<SuccessfulScreen> {
  bool _isSending = false;
  bool _isRedirecting = false;

  bool get _isAnswerSheet => widget.answerSheetPath != null;

  /// Plays the best-wishes prompt, then returns to the QR screen once it
  /// finishes — the QR screen starts its own prompt, which would cut this
  /// one off mid-sentence.
  Future<void> _startAutoRedirectTimer() async {
    if (_isRedirecting) return;
    _isRedirecting = true;
    await VoiceService.instance
        .play(VoiceService.bestWishes, owner: this)
        .timeout(const Duration(seconds: 8), onTimeout: () {});
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const QrCodeScreen()),
      (route) => false,
    );
  }

  @override
  void initState() {
    super.initState();
    VoiceService.instance.play(
      _isAnswerSheet ? VoiceService.answerSheetMail : VoiceService.omrMail,
      owner: this,
    );
  }

  @override
  void dispose() {
    VoiceService.instance.stop(owner: this);
    super.dispose();
  }

  Future<void> sendEmail() async {
    VoiceService.instance.stop(owner: this);
    setState(() => _isSending = true);
    try {
      if (_isAnswerSheet) {
        await FlutterEmailSender.send(
          Email(
            body:
                "Congratulations, ${widget.candidateName ?? 'Candidate'}! Your examination has been successfully submitted.📋 Please find your Answer Sheet attached.✨ Thank you for completing your examination successfully. We wish you the very best for your result!",
            subject: 'Answer Sheet',
            recipients: ['bhartiyaparikshaproducts@gmail.com'],
            attachmentPaths: [widget.answerSheetPath!],
            isHTML: false,
          ),
        );
        if (mounted) _startAutoRedirectTimer();
        return;
      }

      final ByteData data = await rootBundle.load('assets/omrSheet.jpeg');
      final Directory tempDir = await getTemporaryDirectory();
      final File imageFile = File('${tempDir.path}/omrSheet.jpeg');
      await imageFile.writeAsBytes(data.buffer.asUint8List());
      final Email email = Email(
        body:
            "Congratulations, ${widget.candidateName ?? 'Candidate'}! Your examination has been successfully submitted.📋 Please find your OMR Scanner Result below.✨ Thank you for completing your examination successfully. We wish you the very best for your result!",
        subject: 'OMR Sheet',
        recipients: ['bhartiyaparikshaproducts@gmail.com'],
        attachmentPaths: [imageFile.path],
        isHTML: false,
      );

      // Open email application
      await FlutterEmailSender.send(email);

      if (mounted) {
        _startAutoRedirectTimer();
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to send email: $e')));
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              Expanded(
                child: _isAnswerSheet
                    ? PdfPreview(
                        build: (_) =>
                            File(widget.answerSheetPath!).readAsBytes(),
                        useActions: false,
                      )
                    : Image.asset('assets/omrSheet.jpeg', fit: BoxFit.contain),
              ),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: (_isSending || _isRedirecting) ? null : sendEmail,
                  icon: const Icon(Icons.email),
                  label: Text(_isSending ? 'Opening Mail...' : 'Send on Email'),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
