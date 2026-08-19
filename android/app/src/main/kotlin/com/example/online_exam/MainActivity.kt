package com.example.online_exam

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import androidx.core.app.NotificationCompat
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.usb.UsbManager
import android.net.Uri
import android.view.InputDevice
import android.os.Environment
import java.io.File
import android.graphics.Color
import android.graphics.PixelFormat
import android.os.Build
import android.provider.Settings
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val USB_CHANNEL = "com.online_exam/usb_scanner"
    private val RD_SERVICE_CHANNEL = "com.online_exam/rd_service"
    private val EPSON_CHANNEL = "com.online_exam/epson_launcher"
    private val EPSON_PACKAGE = "com.epson.documentscan"
    private val EPSON_PACKAGES = listOf("com.epson.documentscan", "com.epson.epsonsmart", "com.epson.iprint", "com.epson.smartpanel")
    private val RD_SERVICE_CAPTURE_REQUEST = 2468
    private val RD_SERVICE_IRIS_CAPTURE_REQUEST = 2469

    private var pendingResult: MethodChannel.Result? = null
    private var overlayView: View? = null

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
                    "captureIris" -> {
                        val pidOptions = call.argument<String>("pidOptions")
                            ?: "<PidOptions ver=\"2.0\"><Opts env=\"P\" fCount=\"0\" fType=\"0\" format=\"0\" iCount=\"1\" iType=\"0\" pCount=\"0\" pType=\"0\" pidVer=\"2.0\" posh=\"UNKNOWN\" timeout=\"10000\"/></PidOptions>"
                        captureIris(pidOptions, result)
                    }
                    else -> {
                        result.notImplemented()
                    }
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, EPSON_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isEpsonSmartPanelInstalled" -> {
                        result.success(isEpsonInstalled())
                    }
                    "launchEpsonSmartPanel" -> {
                        val launched = launchEpsonAppOrPlayStore()
                        result.success(launched)
                    }
                    "bringAppToForeground" -> {
                        bringAppToForeground()
                        result.success(true)
                    }
                    "getRecentScannedFilePath" -> {
                        val thresholdMs = call.argument<Number>("thresholdMs")?.toLong() ?: 0L
                        val filePath = getRecentScannedFilePath(thresholdMs)
                        result.success(filePath)
                    }
                    "showOverlayBanner" -> {
                        showFloatingOverlay()
                        result.success(true)
                    }
                    "hideOverlayBanner" -> {
                        hideFloatingOverlay()
                        result.success(true)
                    }
                    else -> {
                        result.notImplemented()
                    }
                }
            }
    }

    private fun captureFingerprint(pidOptions: String, result: MethodChannel.Result) {
        if (pendingResult != null) {
            result.error("BUSY", "Another biometric capture operation is in progress.", null)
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

    private fun captureIris(pidOptions: String, result: MethodChannel.Result) {
        if (pendingResult != null) {
            result.error("BUSY", "Another biometric capture operation is in progress.", null)
            return
        }
        pendingResult = result
        try {
            val intent = Intent("in.gov.uidai.rdservice.iris.CAPTURE")
            intent.putExtra("PID_OPTIONS", pidOptions)
            startActivityForResult(intent, RD_SERVICE_IRIS_CAPTURE_REQUEST)
        } catch (e: ActivityNotFoundException) {
            pendingResult?.error(
                "RD_SERVICE_NOT_INSTALLED",
                "Mantra MIS100V2 Iris RD Service application is not installed on this device.",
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
        if (requestCode == RD_SERVICE_CAPTURE_REQUEST || requestCode == RD_SERVICE_IRIS_CAPTURE_REQUEST) {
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
                currentResult.error("CANCELLED", "Iris/Biometric capture cancelled or no data returned", null)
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

    private fun isAppInstalled(packageName: String): Boolean {
        return try {
            packageManager.getPackageInfo(packageName, 0)
            true
        } catch (e: PackageManager.NameNotFoundException) {
            false
        } catch (e: Exception) {
            false
        }
    }

    private fun isEpsonInstalled(): Boolean {
        return EPSON_PACKAGES.any { isAppInstalled(it) }
    }

    private fun launchEpsonAppOrPlayStore(): Boolean {
        for (pkg in EPSON_PACKAGES) {
            var launchIntent = packageManager.getLaunchIntentForPackage(pkg)
            if (launchIntent == null) {
                val intent = Intent(Intent.ACTION_MAIN).apply {
                    addCategory(Intent.CATEGORY_LAUNCHER)
                    setPackage(pkg)
                }
                val resolveInfos = packageManager.queryIntentActivities(intent, 0)
                if (resolveInfos.isNotEmpty()) {
                    val activityInfo = resolveInfos[0].activityInfo
                    launchIntent = Intent(Intent.ACTION_MAIN).apply {
                        addCategory(Intent.CATEGORY_LAUNCHER)
                        setClassName(activityInfo.packageName, activityInfo.name)
                    }
                }
            }
            if (launchIntent != null) {
                try {
                    launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    startActivity(launchIntent)
                    return true
                } catch (e: Exception) {
                    // Try next package if any
                }
            }
        }
        val targetPackage = "com.epson.documentscan"
        try {
            val marketIntent = Intent(Intent.ACTION_VIEW, Uri.parse("market://details?id=$targetPackage"))
            marketIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(marketIntent)
        } catch (e: ActivityNotFoundException) {
            val webIntent = Intent(Intent.ACTION_VIEW, Uri.parse("https://play.google.com/store/apps/details?id=$targetPackage"))
            webIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(webIntent)
        }
        return false
    }

    private fun bringAppToForeground() {
        try {
            val intent = Intent(this, MainActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_REORDER_TO_FRONT or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            }
            startActivity(intent)
        } catch (e: Exception) {
            // ignore
        }
    }

    private fun getRecentScannedFilePath(thresholdMs: Long): String? {
        val searchDirs = listOf(
            Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS),
            File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS), "EpsonDocumentScan"),
            Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOCUMENTS),
            File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOCUMENTS), "EpsonDocumentScan"),
            File("/storage/emulated/0/EpsonDocumentScan"),
            File("/storage/emulated/0/Epson"),
            File("/storage/emulated/0/Download"),
            File("/storage/emulated/0/Documents"),
            File(context.getExternalFilesDir(null), "EpsonDocumentScan")
        )

        var newestFile: File? = null
        var newestTime: Long = 0L

        for (dir in searchDirs) {
            if (dir != null && dir.exists() && dir.isDirectory) {
                val files = dir.listFiles()
                if (files != null) {
                    for (file in files) {
                        if (file.isFile) {
                            val nameLower = file.name.lowercase()
                            if (nameLower.endsWith(".pdf") || nameLower.endsWith(".jpg") || nameLower.endsWith(".jpeg") || nameLower.endsWith(".png")) {
                                val lastMod = file.lastModified()
                                if (lastMod >= thresholdMs) {
                                    if (lastMod > newestTime) {
                                        newestTime = lastMod
                                        newestFile = file
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        return newestFile?.absolutePath
    }

    private val NOTIF_CHANNEL_ID = "epson_overlay_channel"
    private val NOTIF_ID = 9988

    private fun showNotificationBanner() {
        try {
            val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val channel = NotificationChannel(
                    NOTIF_CHANNEL_ID,
                    "Epson Scanner Return Notification",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Notification banner to return to exam app after scanning"
                }
                notificationManager.createNotificationChannel(channel)
            }

            val intent = Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_REORDER_TO_FRONT or Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                this,
                0,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val notification = NotificationCompat.Builder(this, NOTIF_CHANNEL_ID)
                .setSmallIcon(android.R.drawable.ic_menu_camera)
                .setContentTitle("📄 Epson Paper Scanning Active")
                .setContentText("Tap here to Return to Online Exam App & Auto-Submit ➔")
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setCategory(NotificationCompat.CATEGORY_CALL)
                .setOngoing(true)
                .setAutoCancel(false)
                .setContentIntent(pendingIntent)
                .setFullScreenIntent(pendingIntent, true)
                .build()

            notificationManager.notify(NOTIF_ID, notification)
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun hideNotificationBanner() {
        try {
            val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            notificationManager.cancel(NOTIF_ID)
        } catch (_: Exception) {}
    }

    private fun showFloatingOverlay() {
        runOnUiThread {
            showNotificationBanner()
            if (overlayView != null) return@runOnUiThread

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(this)) {
                try {
                    val intent = Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:$packageName"))
                    intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    startActivity(intent)
                } catch (_: Exception) {}
                return@runOnUiThread
            }

            try {
                val windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
                val layoutType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
                } else {
                    @Suppress("DEPRECATION")
                    WindowManager.LayoutParams.TYPE_PHONE
                }

                val params = WindowManager.LayoutParams(
                    WindowManager.LayoutParams.WRAP_CONTENT,
                    WindowManager.LayoutParams.WRAP_CONTENT,
                    layoutType,
                    WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
                    PixelFormat.TRANSLUCENT
                ).apply {
                    gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL
                    y = 120
                }

                val container = LinearLayout(this).apply {
                    orientation = LinearLayout.HORIZONTAL
                    setPadding(36, 20, 36, 20)
                    setBackgroundColor(Color.parseColor("#10B981"))
                    elevation = 16f
                }

                val textView = TextView(this).apply {
                    text = "📄 Scan Done? Tap to Return to Exam App ➔"
                    setTextColor(Color.WHITE)
                    textSize = 16f
                    setPadding(16, 8, 16, 8)
                }

                container.addView(textView)
                container.setOnClickListener {
                    bringAppToForeground()
                    hideFloatingOverlay()
                }

                overlayView = container
                windowManager.addView(container, params)
            } catch (e: Exception) {
                e.printStackTrace()
            }
        }
    }

    private fun hideFloatingOverlay() {
        runOnUiThread {
            hideNotificationBanner()
            try {
                if (overlayView != null) {
                    val windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
                    windowManager.removeView(overlayView)
                    overlayView = null
                }
            } catch (e: Exception) {
                overlayView = null
            }
        }
    }
}

