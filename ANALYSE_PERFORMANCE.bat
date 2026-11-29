@echo off
:: Analyse de performance du PC serveur (Sentinel 4 dans Chrome + serveur Python) pendant 60 s.
:: Rapport PERF_LCC_SENTINEL_<date>.txt sur le Bureau. Ne modifie rien. Laisser Sentinel 4 ouvert.
:: Duree differente : ANALYSE_PERFORMANCE.bat -Secondes 120
if exist "%~dp0lanceur\analyse_perf.ps1" (
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0lanceur\analyse_perf.ps1" %*
) else (
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0analyse_perf.ps1" %*
)
echo.
pause
