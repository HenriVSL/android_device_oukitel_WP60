@echo off
rem Install or update LineageOS + Infinity X (unofficial) on the Oukitel WP60. NOT TESTED on Windows by us.
rem   install.bat           first install: ERASES everything on the phone
rem   install.bat update    update of the same version (gapps or vanilla), keeps data
setlocal enabledelayedexpansion
cd /d "%~dp0"
set MODE=%~1
if "%MODE%"=="" set MODE=install
if /i not "%MODE%"=="install" if /i not "%MODE%"=="update" call :stop "Use: install.bat [update]" & exit /b 1
where fastboot >nul 2>nul || (call :stop "fastboot not found. Copy fastboot.exe and its DLL files from Android platform tools into this folder." & exit /b 1)

echo Checking the files (takes a moment)...
for /f "tokens=1,2" %%a in (SHA256SUMS) do (
    if not exist "%%b" (call :stop "%%b is missing. Unpack again." & exit /b 1)
    certutil -hashfile "%%b" SHA256 | findstr /i /c:"%%a" >nul || (call :stop "%%b is damaged. Unpack or download again." & exit /b 1)
    echo %%b: OK
)

set N=0
for /f "tokens=1" %%a in ('fastboot devices') do set /a N+=1
if "%N%"=="0" (call :stop "No phone in the bootloader. Run: adb reboot bootloader" & exit /b 1)
if not "%N%"=="1" (call :stop "More than one phone connected. Leave only the WP60 connected." & exit /b 1)
call :need product g3355vmq_v1_gj_yj_s168_qd_v "This is not an Oukitel WP60." || exit /b 1
call :need is-userspace no "Wrong mode. Run: fastboot reboot bootloader" || exit /b 1
call :need unlocked yes "The bootloader is locked. See INSTALL.md, step 1." || exit /b 1
call :need current-slot a "The phone runs from slot B. Only slot A has been tried." || exit /b 1
echo Phone OK.

if /i "%MODE%"=="install" (
    echo.
    echo This ERASES EVERYTHING on the phone.
    set /p ANSWER=Type ERASE to go on: 
    if not "!ANSWER!"=="ERASE" (call :stop "Nothing was changed." & exit /b 1)
)
call :run flash vbmeta_a vbmeta.img || exit /b 1
call :run flash vbmeta_system_a vbmeta_system.img || exit /b 1
call :run flash vbmeta_vendor_a vbmeta_vendor.img || exit /b 1
call :run flash super super.img || exit /b 1
if /i "%MODE%"=="install" (
    call :run erase userdata || exit /b 1
    call :run erase metadata || exit /b 1
)
call :run reboot || exit /b 1
echo.
echo Done. The first start takes longer than usual.
pause
exit /b 0

:need
fastboot getvar %1 2>&1 | findstr /r /c:"^%1: *%2 *$" >nul && exit /b 0
call :stop %3
exit /b 1

:run
echo + fastboot %*
fastboot %*
if errorlevel 1 (call :stop "That step failed. Don't restart the phone; run this script again." & exit /b 1)
exit /b 0

:stop
echo.
echo STOP: %~1
pause
exit /b 1
