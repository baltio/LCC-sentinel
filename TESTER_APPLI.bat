@echo off
:: Test rapide de l'appli AVANT une version (SAVE_VERSION / PREPARER_MAJ) : ouvre les 3 applis dans
:: Chrome ou Edge sans fenetre, passe sur chaque page, signale les erreurs JavaScript, fait des captures.
:: Besoin : Python + module websockets (pip install websockets). Aucune donnee reelle touchee.
cd /d "%~dp0"
python lanceur\smoke_test.py
echo.
pause
