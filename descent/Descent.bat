@echo off
rem Descent: runs next to uzdoom.exe, with its own settings and saves. The first start copies your settings from classic Doom.
setlocal
cd /d "%~dp0"
set "D=%LOCALAPPDATA%\Descent"
if not exist "%D%\saves" mkdir "%D%\saves"
if exist "%D%\settings.ini" goto run
powershell -NoProfile -ExecutionPolicy Bypass -Command "$f = Get-ChildItem -Path (Join-Path $env:USERPROFILE 'Saved Games\id Software'),([Environment]::GetFolderPath('MyDocuments') + '\My Games') -Filter classic.ini -Recurse -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1; if ($f) { Copy-Item $f.FullName ($env:LOCALAPPDATA + '\Descent\settings.ini') }"
:run
start "" "%~dp0uzdoom.exe" -iwad "%~dp0..\base\wads\DOOM2.WAD" -file "%~dp0descent.pk3" -config "%D%\settings.ini" -savedir "%D%\saves" +set glean_slidehop 0 +set cl_run 1 +unbind DPadUp +unbind DPadDown +unbind F6 +unbind F9 +map HELL
