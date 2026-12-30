@echo off
setlocal
cd /d "%~dp0..\.."
if not exist "work\android-recovery\lib\shared\tablet_progress.dart" goto missing
findstr /L /C:"com.example.ppdk_learning.arifqa" "work\android-recovery\android\app\build.gradle.kts" >nul || goto missing
node server\tablet.js
if errorlevel 1 exit /b 1
cd work\android-recovery
call flutter pub get
if errorlevel 1 exit /b 1
cd ..\..
node server\qa\recovery.js
exit /b %errorlevel%
:missing
echo Prepare the isolated Android test client as described in server\proof\verification-notes.txt.
exit /b 1
