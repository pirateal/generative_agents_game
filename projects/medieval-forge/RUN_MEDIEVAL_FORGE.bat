@echo off
setlocal

set "PROJECT_DIR=%~dp0"
if not defined GODOT_EXE set "GODOT_EXE=godot.exe"

if not exist "%GODOT_EXE%" (
    where "%GODOT_EXE%" >nul 2>nul
    if errorlevel 1 (
        echo Godot executable was not found.
        echo Install Godot 4.8 or set GODOT_EXE to the full path of Godot_v4.8-stable_win64.exe.
        exit /b 1
    )
)

if /i "%~1"=="play" (
    "%GODOT_EXE%" --path "%PROJECT_DIR%"
) else (
    "%GODOT_EXE%" --editor --path "%PROJECT_DIR%"
)

endlocal
