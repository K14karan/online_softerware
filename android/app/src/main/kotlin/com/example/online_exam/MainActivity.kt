package com.example.online_exam

import android.content.Context
import android.hardware.usb.UsbManager
import android.view.InputDevice
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.online_exam/usb_scanner"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isUsbDeviceConnected" -> {
                        result.success(isExternalUsbInputDeviceConnected())
                    }
                    else -> {
                        result.notImplemented()
                    }
                }
            }
    }

    private fun isExternalUsbInputDeviceConnected(): Boolean {
        // Check via InputDevice API for external USB HID devices
        val deviceIds = InputDevice.getDeviceIds()
        for (id in deviceIds) {
            val device = InputDevice.getDevice(id) ?: continue
            val sources = device.sources

            // Check if device is external and is a keyboard/scanner (HID)
            val isExternal = !device.isVirtual
            val isKeyboard = (sources and InputDevice.SOURCE_KEYBOARD) == InputDevice.SOURCE_KEYBOARD
            val isHidDevice = (sources and InputDevice.SOURCE_DPAD) == InputDevice.SOURCE_DPAD ||
                              (sources and InputDevice.SOURCE_GAMEPAD) == InputDevice.SOURCE_GAMEPAD

            if (isExternal && isKeyboard) {
                // Filter out the built-in on-screen keyboard
                val name = device.name.lowercase()
                if (!name.contains("virtual") && !name.contains("built-in")) {
                    return true
                }
            }
        }

        // Also check UsbManager for connected USB devices
        val usbManager = getSystemService(Context.USB_SERVICE) as? UsbManager
        if (usbManager != null) {
            val deviceList = usbManager.deviceList
            if (deviceList.isNotEmpty()) {
                return true
            }
        }

        return false
    }
}
