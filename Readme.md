# Unified Android Security Bypass Script (FRIDA) 

An advanced dynamic instrumentation suite designed to intercept and neutralize runtime integrity controls on Android applications. This toolkit dynamically hooks core Java and native system frameworks to defeat Root Detection, Emulator Detection, Anti-Debugging, and Environment Spoofing mechanisms in real-time.

---

## ⚡ Technical Capabilities

The engine intercepts execution paths across multiple layers of the Android Runtime (ART) environment:

*   **Runtime Environment Cloaking:** Patches the `android.os.Build` framework at runtime. Dynamically overwrites properties (`BOARD`, `BRAND`, `DEVICE`, `FINGERPRINT`, `HARDWARE`, `MODEL`, `PRODUCT`) to mimic a retail production **Samsung Galaxy S9 (SM-G960F)**.
*   **Anti-Debugging & ADB Concealment:** Hooks `android.provider.Settings$Secure` and `android.provider.Settings$Global`. When target binaries request status parameters for `adb_enabled` or `development_settings_enabled`, the instrumentation layer overrides the return code to `0` (Disabled), maintaining an active Frida session without triggering debug traps.
*   **File System Virtualization:** Intercepts path resolution routines inside `java.io.File`. If the application scans the sandbox for known indicators of compromise (`su`, `busybox`, `magisk`, `qemu_pipe`, `frida-server`), the script returns a simulated `false` (File Not Found) response.
*   **Cellular Framework Simulation:** Hooks `android.telephony.TelephonyManager` to mock hardware-level identities, supplying structured responses for device IDs, randomized valid IMEIs, and simulated production SIM carrier network operators.
*   **Process Execution Redirection:** Intercepts shell sub-process fork requests inside `java.lang.Runtime.exec` and `java.lang.ProcessBuilder`. Neutralizes command strings attempting low-level inspection routines (such as `getprop`, `mount`, `which su`, or `/system/bin/ps`).

---

## 🛠 Prerequisites & Implementation Architecture

Production deployments require a coordinated setup across the host machine and the target virtualized device. Follow this sequence to establish the pipeline.

### Component Dependency Matrix

| Component | Purpose | Resource |
| :--- | :--- | :--- |
| **Android Studio AVD** | Virtual Testing Environment | [Developer SDK Tools](https://developer.android.com/studio) |
| **rootAVD** | Magisk Root Injection for AVD | [rootAVD Source Git](https://gitlab.com/newbit/rootAVD) |
| **MagiskTrustUserCerts** | System Trust Store Automation | [MagiskTrustUserCerts Git](https://github.com) |
| **Frida Server** | Target Dynamic Instrumentation Core | [Frida Framework Releases](https://github.com) |

---

## ⚙️ Environment Setup Manual

### 1. Provisioning Target Environment
1. Deploy an Android Virtual Device (AVD) using an **x86_64 Google APIs** system image. *(Avoid Google Play production builds to preserve adb root privileges).*
2. Execute the `rootAVD` script against your running emulator path to inject Magisk and establish a rooted runtime context.

### 2. Upgrading the Network Trust Architecture
1. Install the `MagiskTrustUserCerts` module inside the Magisk manager app.
2. Push your intercepting proxy CA certificate (e.g., Burp Suite's `cacert.der`) to the device storage via:
   ```bash
   adb push cacert.der /sdcard/Download/cacert.crt
   ```
3. Install the certificate under **Settings ➡️ Security ➡️ Credentials**. The Magisk module automatically shifts it from the User Store to the System Trust Store (`/system/etc/security/cacert/`), bypassing network security config limits.

### 3. Deploying Frida Instrumentation Server
1. Identify your emulator's target architecture:
   ```bash
   adb shell getprop ro.product.cpu.abi
   ```
2. Download the matching `frida-server` binary release. Push and execute the binary inside the writable `/data/local/tmp` partitioning layer:
   ```bash
   adb push frida-server /data/local/tmp/
   adb shell "chmod 755 /data/local/tmp/frida-server"
   adb shell "su -c /data/local/tmp/frida-server &"
   ```

---

## 🚀 Execution & Automation Pipeline

### 1. Establish Communication Loopback
Verify host machine parity with the target Frida listener:
```bash
frida-ps -U
```

### 2. Spawn and Inject Runtime Hook
To trace early boot-up security checks, force a raw process spawning operation followed immediately by runtime script execution:
```bash
frida -U -l bypass.js -f <TARGET_APPLICATION_PACKAGE_ID>
```
*Example:*
```bash
frida -U -l bypass.js -f com.act.bankapp
```

### 3. Execution Alternative: Warm Process Attaching
If process spawning errors out due to memory mapping restrictions (`setArgV0`), launch the target application interface manually on the device first, then execute a live attach request against the running process ID:
```bash
frida -U -l bypass.js -n com.act.bankapp
```

---

## 🌐 Burp Suite Interception & Traffic Routing Best Practices

Follow this comprehensive workflow to reliably capture and analyze all application traffic (HTTP/S) through Burp Suite, preventing traffic leaks or SSL handshake failures.

### 1. Host Machine Configuration (Burp Suite Setup)
1. Launch **Burp Suite** and navigate to **Proxy ➡️ Proxy settings**.
2. Click **Add** under the **Proxy listeners** section.
3. Set the **Bind to port** value (e.g., `8080`).
4. Set **Bind to address** to **All interfaces** or select your specific local network IP address (e.g., `192.168.1.X`). 
5. Save the configuration and ensure the checkbox next to the new listener is active.

### 2. Exporting the CA Certificate
1. On your host machine, open a web browser and navigate to `http://localhost:8080` (or your configured proxy address).
2. Click the **CA Certificate** button in the top right corner to download `cacert.der`.
3. Rename the file extension from `.der` to `.crt` to ensure Android recognizes it natively during handling:
   ```bash
   mv cacert.der cacert.crt
   ```

### 3. Device Proxy Provisioning
To routing system-wide traffic through Burp Suite on an Android Virtual Device (AVD), inject the global proxy properties directly via `adb`:
```bash
# Route all HTTP and HTTPS traffic to your host machine's Burp listener
adb shell settings put global http_proxy <YOUR_HOST_IP>:8080
```
*Verification:* To confirm the proxy active parameters, execute:
```bash
adb shell settings get global http_proxy
```
*(To remove the proxy routing loop later, simply execute: `adb shell settings delete global http_proxy`)*

### 4. Advanced Operational Workflow (Universal Interception Checklist)
To maximize success rates across standard enterprise, banking, or Cordova/Flutter-based applications, execute your inspection pipeline using this specific structural sequence:

*   **Step A: Boot the Proxy Engine First** — Ensure Burp Suite is running with intercepts disabled (`Intercept is off`) before routing device traffic to avoid dropping initial discovery packets.
*   **Step B: Align System Clocks** — Ensure your host machine and the target AVD are synchronized to the exact same timezone and time. Android rejects SSL certificates instantly if the system clock drifts by more than a few minutes.
*   **Step C: Execute the Frida Hook Layer** — Run your Frida script using the *Spawn execution mode* (`-f`) rather than an active attach. This guarantees that your dynamic root hiding, environment cloaking, and internal SSL Pinning bypass hooks initiate **before** the application establishes its initial TLS socket connections.
*   **Step D: Monitor Non-Standard Ports** — If the target application uses unusual ports for web-socket or back-end API transport, update Burp Suite via **Proxy settings ➡️ Support non-standard ports** to prevent transmission drops.
---

## 🔮 Future Updates & Roadmap

The following architectural enhancements and features are scheduled for development:

*   **Native Hooking Integration:** Extension of hooks into the native layer (`libart.so` and `libc.so`) to bypass low-level `open`, `read`, and `stat` checks.
*   **Dynamic Device Profile Switching:** Implementation of a CLI flag system to dynamically swap between multiple device identity profiles (e.g., Pixel, OnePlus, Xiaomi) beyond the default hardware configuration.
*   **SafetyNet / Play Integrity Attestation Mocking:** Integration of mock responses for standard hardware attestation checks to improve application stability during deep analysis.
*   **Automated Script Bundling:** Migration to a Webpack or Rollup compilation pipeline to split the monolithic `bypass.js` file into maintainable, modular sub-components.

---

## 📝 Compliance & Legal Disclaimer

This framework is built exclusively for authorized software engineering testing, defensive reverse engineering, and formal security audits. Intercepting enterprise banking or commercial applications without explicit, written operational clearance from the data controller is illegal.
