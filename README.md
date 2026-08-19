# online_exam

A Flutter application for online exam verification, hardware integration (Epson ES-60W Document Scanner, Thermal Receipt Printer, USB HID Scanner, RD Biometrics), and paper submission.

---

## 📄 Epson Document Scanner Integration & Workflow

### 1. Paper Submission Workflow (3 Steps)

1. **STEP 1 — Launch Epson DocumentScan App & Show Floating Overlay**
   - When paper submission opens, Epson DocumentScan (`com.epson.documentscan`) auto-launches.
   - A **Floating System Overlay Pill Banner** (`"📄 Scan Done? Tap to Return to Exam App ➔"`) appears at the top of the tablet screen over the Epson scanner app.

2. **STEP 2 — 1-Tap Return & Auto-Detection**
   - **Instant Return:** Operator scans the paper on the **Epson ES-60W physical scanner** and taps the **Floating Banner** on screen.
   - **Native Storage Scanner:** `online_exam` instantly brings itself to the foreground, auto-detects the newly saved PDF (`20260813-*.pdf`), and auto-attaches the file without opening any file dialog!

3. **STEP 3 — Automated Submission & Thermal Receipt Print**
   - Upon auto-attachment, the app automatically triggers Step 3 progress bar.
   - Uploads the scanned exam paper to the server and auto-prints the candidate's thermal receipt!

---

## ⚙️ Android 11+ Package Visibility (`<queries>`) Requirement

Starting from **Android 11 (API Level 30)**, Android enforces **Package Visibility** security rules. External app packages must be explicitly registered in `AndroidManifest.xml` under `<queries>`:

```xml
<queries>
    <package android:name="com.epson.documentscan" />
    <package android:name="com.epson.epsonsmart" />
    <package android:name="com.epson.smartpanel" />
    <package android:name="com.epson.iprint" />
    <intent>
        <action android:name="android.intent.action.MAIN" />
        <category android:name="android.intent.category.LAUNCHER" />
    </intent>
</queries>
```

> **Important Note:** Modifications to `AndroidManifest.xml` or native Kotlin code (`MainActivity.kt`) require a **Full App Rebuild** (`flutter run` or rebuilding the APK). Hot Reload / Hot Restart will not apply changes to Android native manifests.

---

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

