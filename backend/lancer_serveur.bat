@echo off
rem Lance le serveur de demonstration. Usage : lancer_serveur.bat
cd /d "%~dp0"

rem La demonstration doit TOUJOURS verifier les jetons.
set PRESENTIA_SANS_AUTH=

if not exist venv (
  echo Creez le venv : python -m venv venv ^&^& venv\Scripts\activate ^&^& pip install -r requirements_visage.txt
  exit /b 1
)
call venv\Scripts\activate

if not exist cle-firebase.json (
  if "%FIREBASE_CLE%"=="" (
    echo cle-firebase.json introuvable ^(demandez-la a P1^).
    exit /b 1
  )
)
if not exist models\face_detection_yunet_2023mar.onnx python scripts\telecharger_modeles.py

for /f "tokens=2 delims=:" %%a in ('ipconfig ^| findstr /c:"IPv4"') do (
  set IP=%%a
  goto :ip_trouvee
)
:ip_trouvee
echo Serveur sur http://%IP: =%:8000  (saisir cette adresse dans l'app : appui long sur le logo)
uvicorn main:app --host 0.0.0.0 --port 8000