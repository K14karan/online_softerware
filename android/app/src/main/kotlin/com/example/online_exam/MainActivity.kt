package com.example.online_exam

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.hardware.usb.UsbManager
import android.view.InputDevice
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val USB_CHANNEL = "com.online_exam/usb_scanner"
    private val RD_SERVICE_CHANNEL = "com.online_exam/rd_service"
    private val RD_SERVICE_CAPTURE_REQUEST = 2468

    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, USB_CHANNEL)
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

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, RD_SERVICE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "captureFingerprint" -> {
                        val pidOptions = call.argument<String>("pidOptions")
                            ?: "<PidOptions ver=\"2.0\"><Opts env=\"P\" fCount=\"1\" fType=\"2\" format=\"0\" iCount=\"0\" iType=\"0\" pCount=\"0\" pType=\"0\" pidVer=\"2.0\" posh=\"UNKNOWN\" timeout=\"10000\"/></PidOptions>"
                        captureFingerprint(pidOptions, result)
                    }
                    else -> {
                        result.notImplemented()
                    }
                }
            }
    }

    private fun captureFingerprint(pidOptions: String, result: MethodChannel.Result) {
        if (pendingResult != null) {
            result.error("BUSY", "Another fingerprint capture operation is in progress.", null)
            return
        }
        pendingResult = result
        try {
            val intent = Intent("in.gov.uidai.rdservice.fp.CAPTURE")
            intent.putExtra("PID_OPTIONS", pidOptions)
            startActivityForResult(intent, RD_SERVICE_CAPTURE_REQUEST)
        } catch (e: ActivityNotFoundException) {
            pendingResult?.error(
                "RD_SERVICE_NOT_INSTALLED",
                "Mantra RD Service application is not installed on this device.",
                e.message
            )
            pendingResult = null
        } catch (e: Exception) {
            pendingResult?.error("CAPTURE_ERROR", e.localizedMessage, null)
            pendingResult = null
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == RD_SERVICE_CAPTURE_REQUEST) {
            val currentResult = pendingResult ?: return
            pendingResult = null

            if (data != null) {
                val pidData = data.getStringExtra("PID_DATA")
                val dncData = data.getStringExtra("DNC_DATA")

                if (!pidData.isNullOrEmpty()) {
                    currentResult.success(pidData)
                } else if (!dncData.isNullOrEmpty()) {
                    currentResult.success(dncData)
                } else {
                    val extrasBundle = data.extras
                    val keys = extrasBundle?.keySet()
                    var resultStr: String? = null
                    if (keys != null) {
                        for (key in keys) {
                            val valObj = extrasBundle.get(key)
                            if (valObj != null) {
                                resultStr = valObj.toString()
                                break
                            }
                        }
                    }
                    if (resultStr != null) {
                        currentResult.success(resultStr)
                    } else {
                        currentResult.error("EMPTY_RESPONSE", "No PID_DATA returned from RD Service", null)
                    }
                }
            } else {
                currentResult.error("CANCELLED", "Fingerprint capture cancelled or no data returned", null)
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

