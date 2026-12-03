@echo off
REM Pembungkus supaya tidak kena blokir Execution Policy.
REM Pemakaian: kit.cmd status
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0kit.ps1" %*
