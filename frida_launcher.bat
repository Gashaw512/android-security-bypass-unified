@echo off
SETLOCAL Enabledelayedexpansion
TITLE Frida Engine Workspace Automator

:: ============================================================================
:: CONFIGURATION MATRIX
:: ============================================================================
SET "SCRIPT_NAME=bypass.js"
SET "PACKAGE_NAME=com.act.wegagen"
SET "FRIDA_SERVER_DIR=/data/local/tmp"
SET "FRIDA_SERVER_NAME=frida-server"
:: ============================================================================

echo ============================================================================
echo                  FRIDA RUNTIME ENVIRONMENT INSTRUMENTATION
echo ============================================================================
echo.

:: 1. Validate Local Workspace Dependencies (Fixed Flat Logic)
echo [*] Validating local workspace dependencies...

if not exist "%SCRIPT_NAME%" goto err_script
goto check_adb

:err_script
echo [ERROR] Target instrumentation script missing: %SCRIPT_NAME%
echo         Ensure this script runs from the directory containing your JS hook.
goto exit_fail

:check_adb
where adb >nul 2>&1
if errorlevel 1 goto err_adb
goto check_frida

:err_adb
echo [ERROR] Android Debug Bridge (ADB) CLI executable not found in system PATH.
goto exit_fail

:check_frida
where frida >nul 2>&1
if errorlevel 1 goto err_frida
goto preflight_ok

:err_frida
echo [ERROR] Frida core CLI toolkit not found. Run: pip install frida-tools
goto exit_fail

:preflight_ok
echo [+] Local workspace dependencies verified.

:: 2. Verify Target Connection Architecture
echo [*] Polling upstream ADB interface for active endpoints...
SET "DEVICE_FOUND=0"
for /f "tokens=1,2" %%A in ('adb devices') do (
    if "%%B"=="device" (
        SET "DEVICE_FOUND=1"
    )
)

if "%DEVICE_FOUND%"=="0" (
    echo [ERROR] Zero active Android endpoints or emulators detected via ADB transport layer.
    echo         Verify USB Debugging status or start your designated AVD instance.
    goto exit_fail
)
echo [+] Target hardware communication link: OK.

:: 3. Process Check via Native PID Mapping
echo [*] Analyzing remote process tree for active instrumentation server...
SET "FRIDA_PID="
for /f "tokens=1" %%A in ('adb shell "su -c 'pidof %FRIDA_SERVER_NAME%'" 2^>nul') do (
    SET "FRIDA_PID=%%A"
)

if not "%FRIDA_PID%"=="" (
    echo [+] Active server instance found operating on PID: %FRIDA_PID%. Skipping execution payload.
    goto verify_link
)

:: 4. Execution Payload Injection (Persistent Background Execution)
echo [*] Active frida-server not found. Initializing binary boot sequence...
echo [*] Elevating permissions and invoking daemon...

:: Check if binary exists before running
adb shell "su -c 'ls %FRIDA_SERVER_DIR%/%FRIDA_SERVER_NAME%'" >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERROR] Target binary missing at destination route: %FRIDA_SERVER_DIR%/%FRIDA_SERVER_NAME%
    goto exit_fail
)

:: Use setsid / nohup / bg loop alternatives to prevent subshell crash closure
adb shell "su -c 'chmod 755 %FRIDA_SERVER_DIR%/%FRIDA_SERVER_NAME%'"
adb shell "su -c 'nohup %FRIDA_SERVER_DIR%/%FRIDA_SERVER_NAME% > /dev/null 2>&1 &'"

:: Sync delay to ensure interface binding completeness
timeout /t 3 /nobreak >nul

:: 5. Host-to-Device Verification Bridge
:verify_link
echo [*] Verification test: Synching workspace versions...
frida-ps -U >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERROR] Handshake failed between Host PC and Remote Daemon.
    echo         Possible cause: Version mismatch or faulty architecture compilation.
    goto exit_fail
)
echo [+] Bridge operational. Version parity verified.
echo.

:: 6. Deployment Strategies (Dynamic Interactive Menu)
echo ============================================================================
echo SELECT INSTRUMENTATION STRATEGY FOR: %PACKAGE_NAME%
echo ============================================================================
echo 1. Cold Spawn Mode   (-f) : Boots app fresh from execution block.
echo 2. Warm Attach Mode  (-n) : Injects runtime hooks directly into live app window.
echo ============================================================================
echo.
SET /p STRATEGY_CHOICE="Enter execution target index [1-2]: "

echo.
echo Launching instrumentation session...
echo.

if "%STRATEGY_CHOICE%"=="2" (
    echo [+] Executing Warm Attach sequence against: %PACKAGE_NAME%
    frida -U -l %SCRIPT_NAME% -n %PACKAGE_NAME%
) else (
    echo [+] Executing Cold Spawn sequence against: %PACKAGE_NAME%
    frida -U -l %SCRIPT_NAME% -f %PACKAGE_NAME%
)

echo.
echo [*] Instrumentation loop torn down cleanly.
pause
exit /b 0

:exit_fail
echo.
echo [FATAL] Deployment pipeline terminated abnormally due to unresolved errors.
pause
exit /b 1
