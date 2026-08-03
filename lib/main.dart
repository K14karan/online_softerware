import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import 'app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  late List<CameraDescription> cameras;
  cameras = await availableCameras();
  runApp(const ExamKiosk ()); 
}


