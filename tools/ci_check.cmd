@echo off
setlocal
cd /d "%~dp0.."
call tools\env_signalis.cmd
if errorlevel 1 exit /b 1

flutter pub get --offline || exit /b 1
dart format --output=none --set-exit-if-changed lib test || exit /b 1
flutter analyze || exit /b 1
flutter test || exit /b 1

echo CI checks passed