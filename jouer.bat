@echo off
rem Double-clique sur ce fichier pour lancer le jeu.
set "GODOT="
for %%F in ("%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v*_win64.exe") do set "GODOT=%%F"
if "%GODOT%"=="" (
  echo Godot est introuvable. Installe-le avec : winget install GodotEngine.GodotEngine
  pause
  exit /b 1
)
start "" "%GODOT%" --path "%~dp0."
