
@echo off
title SIAKAD Mobile Development

cd /d "%~dp0"

echo ========================================
echo       SIAKAD MOBILE DEVELOPMENT
echo ========================================
echo.

echo [1/3] Checking Flutter...
where flutter >nul 2>&1
if errorlevel 1 (
    echo ERROR: Flutter tidak ditemukan!
    pause
    exit /b 1
)

echo.
echo [2/3] Checking dependencies...
call flutter pub get
if errorlevel 1 (
    echo ERROR: Gagal mengambil dependencies!
    pause
    exit /b 1
)

echo.
echo [3/3] Starting SIAKAD on Microsoft Edge...
echo.
echo API: http://127.0.0.1:8000/api/v1
echo.

call flutter run -d web-server --web-hostname localhost --web-port 8080 --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1

echo.
echo Flutter stopped.
pause
