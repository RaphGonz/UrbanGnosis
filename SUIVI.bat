@echo off
rem Fiche de suivi : double-clic pour l'ouvrir dans le navigateur. Ferme cette fenetre pour arreter.
cd /d "%~dp0"
python outils\suivi\serveur.py
if errorlevel 1 pause
