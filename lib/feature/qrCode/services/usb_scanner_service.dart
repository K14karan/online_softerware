import 'package:flutter/services.dart';

class UsbScannerService {
  static const MethodChannel _channel = MethodChannel('com.online_exam/usb_scanner');

  /// Check if any USB HID scanner/keyboard device is connected
  static Future<bool> isUsbDeviceConnected() async {
    try {
      final bool result = await _channel.invokeMethod('isUsbDeviceConnected');
      return result;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      // Fallback for platforms that don't implement the channel
      return false;
    }
  }
}
