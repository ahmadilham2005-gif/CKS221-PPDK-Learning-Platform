@echo off
setlocal
cd /d "%~dp0"
if exist "C:\workspace\node-v26.15.1-win-x64\node.exe" set "PATH=C:\workspace\node-v26.15.1-win-x64;%PATH%"
if exist "C:\workspace\FlutterSDK\flutter\bin\flutter.bat" set "PATH=C:\workspace\FlutterSDK\flutter\bin;%PATH%"
set "CLIENT=%~dp0..\client"
if not exist "%CLIENT%\pubspec.yaml" set "CLIENT=%~dp0..\work\client"
if not exist "%CLIENT%\pubspec.yaml" goto missing
if not exist "node_modules\express\package.json" (
 call npm.cmd ci --ignore-scripts --no-fund --no-audit
 if errorlevel 1 goto failed
)
node tablet.js %1
if errorlevel 1 goto failed
start "PPDK local API" cmd /k node demo.js
echo In the API window, enter your private demo passphrase and a four-digit Sun PIN.
echo Wait for "child1 ready". Target: PPDK 10.1-inch WXGA tablet, emulator-5574.
pause
curl.exe -fsS http://127.0.0.1:3000/api/health || goto failed
cd /d "%CLIENT%"
call flutter pub get || goto failed
call flutter run -d emulator-5574 --dart-define=API_BASE=http://10.0.2.2:3000/api
if errorlevel 1 goto failed
exit /b 0
:missing
echo Place this server beside the integration branch client.
:failed
echo Check the output above. Stop the API with Ctrl+C when finished.
pause
exit /b 1
