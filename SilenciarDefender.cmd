@echo off
:: Copyright (C) 2026 Giuseppe Trevizan - SPDX-License-Identifier: GPL-3.0-only
setlocal EnableExtensions
title Silenciar notificacoes do Windows Defender / Seguranca do Windows

:: ============================================================
::  Silencia as notificacoes da Seguranca do Windows (Defender)
::  e do "Seguranca e Manutencao". Nao altera o antivirus em si,
::  apenas os avisos. Tudo pode ser desfeito pela opcao 2.
:: ============================================================

:: --- Auto-elevacao (HKLM exige administrador) ---
set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%PS%" (
    echo PowerShell nao encontrado em %PS%
    pause
    exit /b 1
)

fltmc >nul 2>&1
if errorlevel 1 (
    echo Solicitando permissao de administrador...
    "%PS%" -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath \"%~f0\" -Verb RunAs"
    exit /b
)

set "POL=HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center"
set "WDSC=HKLM\SOFTWARE\Microsoft\Windows Defender Security Center"
set "TOAST=HKCU\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings"

:menu
cls
echo ============================================================
echo   Notificacoes da Seguranca do Windows / Defender
echo ============================================================
echo.
echo   [1] Silenciar todas as notificacoes
echo   [2] Restaurar notificacoes (desfazer)
echo   [3] Ver status atual
echo   [0] Sair
echo.
set "OP="
set /p "OP=Escolha uma opcao: "
if "%OP%"=="1" goto silenciar
if "%OP%"=="2" goto restaurar
if "%OP%"=="3" goto status
if "%OP%"=="0" exit /b
goto menu

:: ------------------------------------------------------------
:silenciar
cls
echo Aplicando configuracoes...
echo.
:: Politicas (equivalente ao gpedit: Componentes do Windows >
:: Seguranca do Windows > Notificacoes)
call :setdw "%POL%\Notifications" DisableNotifications 1
call :setdw "%POL%\Notifications" DisableEnhancedNotifications 1
:: Esconde o icone (com o "X"/alerta amarelo) da bandeja
call :setdw "%POL%\Systray" HideSystray 1

:: Preferencias da propria Seguranca do Windows
call :setdw "%WDSC%\Notifications" DisableNotifications 1
call :setdw "%WDSC%\Notifications" DisableEnhancedNotifications 1
call :setdw "%WDSC%\Virus and threat protection" SummaryNotificationDisabled 1
call :setdw "%WDSC%\Virus and threat protection" NoActionNotificationDisabled 1
call :setdw "%WDSC%\Virus and threat protection" FilesBlockedNotificationDisabled 1
call :setdw "%WDSC%\Account protection" DisableNotifications 1
call :setdw "%WDSC%\Account protection" DisableWindowsHelloNotifications 1
call :setdw "%WDSC%\Account protection" DisableDynamiclockNotifications 1

:: Toasts (central de notificacoes) do usuario atual
call :setdw "%TOAST%\Windows.SystemToast.SecurityAndMaintenance" Enabled 0
call :setdw "%TOAST%\Windows.Defender.SecurityCenter" Enabled 0
call :setdw "%TOAST%\Microsoft.Windows.SecHealthUI_cw5n1h2txyewy!SecHealthUI" Enabled 0

echo.
echo Reiniciando o icone da Seguranca do Windows na bandeja...
taskkill /f /im SecurityHealthSystray.exe >nul 2>&1

echo.
echo Pronto. Reinicie o computador para garantir que tudo seja aplicado.
echo.
pause
goto menu

:: ------------------------------------------------------------
:restaurar
cls
echo Removendo configuracoes...
echo.
call :del "%POL%\Notifications" DisableNotifications
call :del "%POL%\Notifications" DisableEnhancedNotifications
call :del "%POL%\Systray" HideSystray

call :del "%WDSC%\Notifications" DisableNotifications
call :del "%WDSC%\Notifications" DisableEnhancedNotifications
call :del "%WDSC%\Virus and threat protection" SummaryNotificationDisabled
call :del "%WDSC%\Virus and threat protection" NoActionNotificationDisabled
call :del "%WDSC%\Virus and threat protection" FilesBlockedNotificationDisabled
call :del "%WDSC%\Account protection" DisableNotifications
call :del "%WDSC%\Account protection" DisableWindowsHelloNotifications
call :del "%WDSC%\Account protection" DisableDynamiclockNotifications

call :del "%TOAST%\Windows.SystemToast.SecurityAndMaintenance" Enabled
call :del "%TOAST%\Windows.Defender.SecurityCenter" Enabled
call :del "%TOAST%\Microsoft.Windows.SecHealthUI_cw5n1h2txyewy!SecHealthUI" Enabled

echo.
echo Iniciando novamente o icone da Seguranca do Windows...
start "" "%SystemRoot%\System32\SecurityHealthSystray.exe" >nul 2>&1

echo.
echo Pronto. Reinicie o computador para garantir que tudo seja aplicado.
echo.
pause
goto menu

:: ------------------------------------------------------------
:status
cls
echo Valores atuais (vazio/"nao definido" = padrao do Windows):
echo.
call :show "%POL%\Notifications" DisableNotifications
call :show "%POL%\Notifications" DisableEnhancedNotifications
call :show "%POL%\Systray" HideSystray
call :show "%WDSC%\Notifications" DisableNotifications
call :show "%WDSC%\Virus and threat protection" SummaryNotificationDisabled
call :show "%WDSC%\Virus and threat protection" NoActionNotificationDisabled
call :show "%WDSC%\Virus and threat protection" FilesBlockedNotificationDisabled
call :show "%WDSC%\Account protection" DisableNotifications
call :show "%TOAST%\Windows.SystemToast.SecurityAndMaintenance" Enabled
call :show "%TOAST%\Windows.Defender.SecurityCenter" Enabled
call :show "%TOAST%\Microsoft.Windows.SecHealthUI_cw5n1h2txyewy!SecHealthUI" Enabled
echo.
pause
goto menu

:: ============================================================
::  Sub-rotinas
:: ============================================================
:setdw
reg add "%~1" /v "%~2" /t REG_DWORD /d %~3 /f >nul 2>&1
if errorlevel 1 (
    echo   [FALHOU] %~1 \ %~2
) else (
    echo   [OK]     %~2 = %~3   ^(%~1^)
)
exit /b

:del
reg delete "%~1" /v "%~2" /f >nul 2>&1
if errorlevel 1 (
    echo   [--]     %~2 ja estava no padrao   ^(%~1^)
) else (
    echo   [OK]     %~2 removido   ^(%~1^)
)
exit /b

:show
set "VAL=nao definido"
for /f "tokens=3" %%A in ('reg query "%~1" /v "%~2" 2^>nul ^| findstr /i /c:"%~2"') do set "VAL=%%A"
echo   %~2 = %VAL%
echo       ^(%~1^)
exit /b
