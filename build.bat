@echo off
echo ===================================
echo IRRISYS Main Board Build Script
echo PIC18F26K22 @ 32MHz (Ver_B_Rev_1)
echo XC8 v3.00 - Full System with Buffered LCD
echo ===================================
echo.

set XC8_PATH=C:\Program Files\Microchip\xc8\v3.00\bin\xc8-cc.exe
REM Warning flags. -Wconversion is the important one here: an implicit
REM narrowing is a silent wrong reading on an 8-bit part, not a style nit.
REM Add -Werror once the outstanding warnings are cleared ([P7] in CLAUDE.md).
set WARN=-Wall -Wextra -Wconversion -Wshadow -Wundef
set MEPROG_PATH=C:\Program Files (x86)\MELabs Programmer\meProg.exe

echo Compiling main board firmware...
echo.

"%XC8_PATH%" -mcpu=18F26K22 ^
    %WARN% ^
    src\main.c ^
    src\encoder.c ^
    src\menu.c ^
    src\eeprom.c ^
    src\lcd.c ^
    src\i2c.c ^
    src\rtc.c ^
    -o src\main.hex ^
    -I include

if %ERRORLEVEL% NEQ 0 (
    echo.
    echo *** Compilation FAILED! ***
    pause
    exit /b 1
)

echo.
echo ===================================
echo Compilation successful!
echo Output: src\main.hex
echo ===================================
echo.
echo Launching MELabs programmer...
echo.
"%MEPROG_PATH%" /DPIC"18F26K22" "src\main.hex"

pause
