@echo off
SETLOCAL Enabledelayedexpansion
TITLE Frida Environment Automator

:: ==========================================
:: CONFIGURATION: Adjust these variables if needed
:: ==========================================
SET "SCRIPT_NAME=bypass.js"
SET "PACKAGE_NAME=com.act.example.app"
SET "FRIDA_SERVER_PATH=/data/local/tmp/frida-server"
:: ==========================================

echo ========================================================
echo          FRIDA AUTOMATED ENVIRONMENT LAUNCHER
echo ========================================================
echo.

:: 1. Check if ADB is available and device is connected
echo [*] Checking for connected ADB devices...
adb devices > temp_devices.txt
findstr /V "List" temp_devices.txt | findstr "device" > nul
if %errorlevel% neq 0 (
    echo [ERROR] No Android device or emulator detected via ADB.
    echo         Please start your emulator and ensure USB debugging is on.
    del temp_devices.txt
    pause
    exit /b
)
del temp_devices.txt
echo [+] Android device detected successfully.
echo.

:: 2. Check if frida-server is already running on the device
echo [*] Checking if frida-server is running on the device...
adb shell "ps | grep frida-server" > temp_ps.txt
findstr "frida-server" temp_ps.txt > nul
if %errorlevel% eq 0 (
    echo [+] frida-server is already running. Skipping startup step.
    del temp_ps.txt
    goto launch_frida
)
del temp_ps.txt

:: 3. Try to start frida-server if it wasn't running
echo [*] frida-server not detected active. Attempting root launch...
echo [*] Requesting root permissions to start server in background...
adb shell "su -c 'chmod 755 %FRIDA_SERVER_PATH% && %FRIDA_SERVER_PATH% > /dev/null 2>&1 &'"

:: Give the server 2 seconds to initialize safely
timeout /t 2 /nobreak > nul

:: 4. Verify the server successfully bound to the terminal
echo [*] Verifying host-to-device Frida link...
frida-ps -U > nul 2>&1
if %errorlevel% neq 0 (
    echo [ERROR] Failed to establish connection with frida-server.
    echo         Make sure the binary exists at %FRIDA_SERVER_PATH% on your device 
    echo         and matches your PC's Frida version.
    pause
    exit /b
)
echo [+] Frida server connection verified.
echo.

:launch_frida
:: 5. Launch the actual instrumentation script
echo ========================================================
echo [+] Launching Frida Script: %SCRIPT_NAME%
echo [+] Spawning Target Package: %PACKAGE_NAME%
echo ========================================================
echo.

frida -U -l %SCRIPT_NAME% -f %PACKAGE_NAME%

echo.
echo [*] Frida session terminated.
pause
