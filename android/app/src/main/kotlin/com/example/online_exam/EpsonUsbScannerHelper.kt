package com.example.online_exam

import android.content.Context
import android.util.Log
import com.epson.epsonscansdk.EpsonPDFCreator
import com.epson.epsonscansdk.EpsonScanner
import com.epson.epsonscansdk.EpsonScannerEventListner
import com.epson.epsonscansdk.ErrorCode
import com.epson.epsonscansdk.usb.UsbFinder
import com.epson.epsonscansdk.usb.UsbProfile
import java.io.File
import java.util.Dictionary
import java.util.concurrent.Executors

class EpsonUsbScannerHelper(private val context: Context) {
    private val TAG = "EpsonUsbScannerHelper"
    private val executor = Executors.newSingleThreadExecutor()

    /**
     * Checks if any Epson USB scanner is physically connected via USB OTG.
     */
    fun checkUsbScanner(): Map<String, Any?> {
        return try {
            val devices = UsbFinder.getDeviceProfileList(context)
            if (devices != null && devices.isNotEmpty()) {
                val profile: UsbProfile = devices[0]
                Log.d(TAG, "Found Epson USB scanner: ${profile.productName} at ${profile.devicePath}")
                mapOf(
                    "connected" to true,
                    "productName" to (profile.productName ?: "Epson Scanner"),
                    "devicePath" to profile.devicePath,
                    "count" to devices.size
                )
            } else {
                mapOf("connected" to false, "productName" to null, "devicePath" to null, "count" to 0)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error checking USB scanner: ${e.message}", e)
            mapOf("connected" to false, "error" to e.localizedMessage, "count" to 0)
        }
    }

    /**
     * Scans paper sheet from connected Epson scanner and creates a single PDF file.
     * @param dpi Scan resolution (typically 200 or 300)
     * @param isColor True for color RGB24, false for Mono8 grayscale
     * @param onComplete Callback with (success, filePath, errorMessage)
     */
    fun scanViaUsb(
        dpi: Int = 200,
        isColor: Boolean = true,
        candidateName: String? = null,
        rollNo: String? = null,
        onComplete: (success: Boolean, filePath: String?, errorMessage: String?) -> Unit
    ) {
        executor.execute {
            var scanner: EpsonScanner? = null
            var pdfCreator: EpsonPDFCreator? = null

            try {
                Log.d(TAG, "Starting scanViaUsb process (dpi: $dpi, isColor: $isColor)...")

                val devices = UsbFinder.getDeviceProfileList(context)
                if (devices == null || devices.isEmpty()) {
                    onComplete(
                        false,
                        null,
                        "Epson scanner not detected on USB. Please ensure the OTG cable is securely plugged in and scanner power is ON."
                    )
                    return@execute
                }

                val usbProfile = devices[0]
                Log.d(TAG, "Connecting to ${usbProfile.productName} (${usbProfile.devicePath})...")

                scanner = EpsonScanner()
                scanner.devicePath = usbProfile.devicePath

                val initialized = scanner.init(true, context)
                if (!initialized) {
                    onComplete(
                        false,
                        null,
                        "Failed to initialize Epson Scan SDK for ${usbProfile.productName}."
                    )
                    return@execute
                }

                val openErr = scanner.open()
                if (openErr != ErrorCode.kEPSErrorNoError) {
                    val msg = formatErrorCode(openErr, "Scanner open failed")
                    scanner.close()
                    scanner.destory()
                    onComplete(false, null, msg)
                    return@execute
                }

                // Configure scan parameters
                scanner.setValueInt(
                    EpsonScanner.kEPSFunctionalUnitType,
                    EpsonScanner.kEPSFunctionalUnitDocumentFeeder
                )
                scanner.setValueBool(EpsonScanner.kEPSDuplex, false)
                scanner.setValueBool(EpsonScanner.kEPSAutoCropping, true)
                scanner.setValueInt(
                    EpsonScanner.kEPSColorFormat,
                    if (isColor) EpsonScanner.kEPSColorFormatRGB24 else EpsonScanner.kEPSColorFormatMono8
                )
                scanner.setValueInt(EpsonScanner.kEPSXResolution, dpi)
                scanner.setValueInt(EpsonScanner.kEPSYResolution, dpi)
                scanner.setValueInt(EpsonScanner.kEPSImageFormat, EpsonScanner.kEPSImageFormatJPEG)
                scanner.setValueInt(EpsonScanner.kEPSJPEGQuality, 85)

                // Output temp folder for raw images
                val tempDir = File(context.cacheDir, "epson_temp_scans")
                if (!tempDir.exists()) tempDir.mkdirs()

                val scannedFiles = mutableListOf<String>()

                scanner.registerEventListner(object : EpsonScannerEventListner {
                    override fun onSaveToPath(
                        path: String?,
                        isBackSide: Boolean,
                        pageNumber: Int,
                        pageInfo: Dictionary<String, Int>?
                    ) {
                        Log.d(TAG, "onSaveToPath: page=$pageNumber, path=$path")
                        if (!path.isNullOrEmpty()) {
                            scannedFiles.add(path)
                        }
                    }

                    override fun onPressScannerButton() {
                        Log.d(TAG, "onPressScannerButton triggered on physical scanner")
                    }

                    override fun onCancelScanning() {
                        Log.d(TAG, "onCancelScanning triggered")
                    }
                })

                Log.d(TAG, "Invoking scanner.scan()...")
                val scanResult = scanner.scan(tempDir.absolutePath)
                Log.d(TAG, "scanner.scan() returned: $scanResult, scanned images count: ${scannedFiles.size}")

                scanner.close()
                scanner.destory()
                scanner = null

                if (scanResult != ErrorCode.kEPSErrorNoError) {
                    val errorDesc = formatErrorCode(scanResult, "Scan interrupted or failed")
                    onComplete(false, null, errorDesc)
                    return@execute
                }

                if (scannedFiles.isEmpty()) {
                    onComplete(false, null, "No pages scanned. Please insert paper into the scanner feeder.")
                    return@execute
                }

                // Create PDF from scanned JPEG images using EpsonPDFCreator
                val outputDir = File(context.cacheDir, "epson_scanned_docs")
                if (!outputDir.exists()) outputDir.mkdirs()

                val cleanName = candidateName?.replace(Regex("[^a-zA-Z0-9_-]"), "_")?.trim('_') ?: ""
                val cleanRoll = rollNo?.replace(Regex("[^a-zA-Z0-9_-]"), "") ?: ""
                val filePrefix = if (cleanName.isNotEmpty() && cleanRoll.isNotEmpty()) {
                    "${cleanName}_${cleanRoll}"
                } else if (cleanRoll.isNotEmpty()) {
                    cleanRoll
                } else if (cleanName.isNotEmpty()) {
                    cleanName
                } else {
                    "ES60W_Scan"
                }

                val pdfFile = File(outputDir, "${filePrefix}_${System.currentTimeMillis()}.pdf")
                pdfCreator = EpsonPDFCreator()

                if (!pdfCreator.initFilePath(pdfFile.absolutePath)) {
                    pdfCreator.destory()
                    onComplete(false, null, "Failed to initialize PDF generator.")
                    return@execute
                }

                for (imgPath in scannedFiles) {
                    val addOk = pdfCreator.addJpegFile(imgPath, dpi, dpi)
                    Log.d(TAG, "Added $imgPath to PDF: $addOk")
                }

                pdfCreator.finish()
                val finalPdfPath = pdfCreator.filePath ?: pdfFile.absolutePath
                pdfCreator.destory()
                pdfCreator = null

                Log.d(TAG, "Successfully generated PDF: $finalPdfPath (${File(finalPdfPath).length()} bytes)")
                onComplete(true, finalPdfPath, null)

            } catch (e: Exception) {
                Log.e(TAG, "Exception during scanViaUsb: ${e.message}", e)
                try {
                    scanner?.close()
                    scanner?.destory()
                } catch (_: Exception) {}
                try {
                    pdfCreator?.destory()
                } catch (_: Exception) {}
                onComplete(false, null, "Scan error: ${e.localizedMessage}")
            }
        }
    }

    private fun formatErrorCode(code: ErrorCode, defaultPrefix: String): String {
        return when (code) {
            ErrorCode.kEPSErrorPaperEmpty -> "Scanner paper tray is empty. Please insert the exam sheet into the scanner feed slot."
            ErrorCode.kEPSErrorPaperJam -> "Paper jam detected in scanner. Please clear the paper path."
            ErrorCode.kEPSErrorPaperDoubleFeed,
            ErrorCode.kEPSErrorPaperDoubleFeed2 -> "Multiple sheets fed together. Please load a single sheet and retry."
            ErrorCode.kEPSErrorCoverOpen -> "Scanner cover is open. Please close the cover."
            ErrorCode.kEPSErrorTrayClose -> "Scanner output tray is closed. Please open the tray."
            ErrorCode.kEPSErrorLowBattery -> "Scanner battery is low. Please connect scanner charger."
            ErrorCode.kEPSErrorDeviceOpenError,
            ErrorCode.kEPSErrorDataSendFailure,
            ErrorCode.kEPSErrorDataReceiveFailure -> "Communication error with scanner over USB. Please reconnect the OTG cable."
            ErrorCode.kEPSErrorDeviceInUse,
            ErrorCode.kEPSErrorDeviceInBusy -> "Scanner is currently busy. Please wait a moment and try again."
            else -> "$defaultPrefix: ${code.name} (Code: ${code.code})"
        }
    }
}
