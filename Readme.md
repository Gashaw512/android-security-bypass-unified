# Unified Android Security Bypass Script

A comprehensive, all-in-one Frida instrumentation script designed to dynamically bypass Root Detection, Emulator Detection, and USB Debugging protections on Android applications.

---

## 📖 What It Does

This script hooks into the core Android runtime environment (`Java.perform`) to intercept and alter system API responses in real-time. Instead of modifying the target app's APK, it fools applications into believing they are running on a pristine, physical device.

* **Hardware & Brand Spoofing:** Overrides `android.os.Build` properties to make your emulator report itself as a real retail **Samsung Galaxy S9 (SM-G960F)**.
* **USB Debugging Cloaking:** Intercepts system settings queries (`Settings.Secure` and `Settings.Global`). When an app checks if `adb_enabled` or `development_settings_enabled` is active, the script dynamically returns `0` (Disabled). This allows Frida to stay connected while keeping the app happy.
* **File System Integrity Layer:** Intercepts file lookups (`java.io.File.exists`). If an app looks for root binaries (`su`, `magisk`), emulator drivers (`qemu_pipe`), or instrumentation files (`frida-server`), the script forces a `false` (File Not Found) response.
* **Carrier & Telephony Simulation:** Spoofs `TelephonyManager` APIs to return mock IMEI values, device IDs, and legitimate cellular network operators so the app believes it has a valid SIM card connection.
* **Runtime Command Interception:** Intercepts shell execution attempts (`Runtime.exec`) looking for terminal-level checking tools (like `getprop`, `mount`, or `su`) and nullifies them seamlessly.

---

## 🛠 Prerequisites & Installation Manual

Follow this step-by-step manual to prepare your environment.

### Step 1: Install the Android Environment
* **Android Studio:** Download and install the official IDE to set up your Android Virtual Device (AVD).
  * 🔗 [Download Android Studio](https://developer.android.com/studio)

### Step 2: Root Your Emulator
* **rootAVD:** Use this tool to easily root your Android Studio Virtual Device with Magisk.
  * 🔗 [Download rootAVD](https://gitlab.com/newbit/rootAVD)

### Step 3: Install SSL/TLS Certificate Tools
* **MagiskTrustUserCerts:** Download and flash this Magisk module to automatically move user-installed certificates (like Burp Suite or OWASP ZAP) to the system trust store, allowing you to intercept HTTPS traffic.
  * 🔗 [Download MagiskTrustUserCerts](https://github.com)

### Step 4: Set Up Frida
* **Frida Server & Tools:** Install the `frida-tools` CLI on your host PC via Python (`pip install frida-tools`). Then, download the matching `frida-server` binary for your emulator's CPU architecture and run it on your rooted device.
  * 🔗 [Download Frida Server](https://github.com/frida/frida)

---

## 🚀 How to Run It

1. Connect your emulator or device via ADB and verify the connection:
   ```bash
   adb devices
   ```

2. Verify that your `frida-server` is actively running on the device:
   ```bash
   frida-ps -U
   ```

3. Navigate to the folder containing your script (e.g., `bypass.js`) and execute the following command to spawn your target application:
   ```cmd
   frida -U -l bypass.js -f <YOUR_TARGET_PACKAGE_NAME>
   ```
   *(Replace `<YOUR_TARGET_PACKAGE_NAME>` with the actual package ID, such as `com.example.app`).*

---

## ⚠️ Disclaimer

*This script is developed strictly for authorized security research, reverse engineering, and educational analysis purposes. Ensure you have explicit authorization before assessing target production binaries.*
