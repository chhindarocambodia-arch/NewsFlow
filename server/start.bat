@echo off
REM Extract SERVICE_ACCOUNT_JSON from the Flutter .env file and start the push server
setlocal enabledelayedexpansion

set ENV_FILE=..\.env
if not exist "%ENV_FILE%" (
    echo Error: .env not found at %ENV_FILE%
    exit /b 1
)

REM Read the base64-encoded service account from .env
set "B64="
for /f "tokens=1,* delims==" %%a in ('type "%ENV_FILE%" ^| findstr /b "FIREBASE_SERVICE_ACCOUNT_B64="') do set "B64=%%b"

if "%B64%"=="" (
    echo Error: FIREBASE_SERVICE_ACCOUNT_B64 not found in .env
    exit /b 1
)

REM Decode base64 to a temp file (PowerShell one-liner)
powershell -Command "$b64='%B64%'; $bytes=[System.Convert]::FromBase64String($b64); [System.IO.File]::WriteAllBytes('service-account.json', $bytes)"

echo Starting NewsFlow push server...
set SERVICE_ACCOUNT_JSON=
npm start
