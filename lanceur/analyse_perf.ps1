<#
=================================================================
  LCC SENTINEL 4 - Analyse de performance du PC serveur
  Mesure pendant N secondes (60 par defaut) :
    - le systeme (processeur, memoire libre),
    - Google Chrome / Edge (application Sentinel 4) par type de processus,
    - le serveur Python (sentinel_server.py) : processeur, memoire et compteurs internes
      (/api/perf : messages recus, volume envoye, etats complets avec / sans listes, retard),
    - les autres programmes les plus gourmands,
  puis donne un verdict. Rapport : PERF_LCC_SENTINEL_<date>.txt sur le Bureau.
  Ne modifie rien ; aucun code PIN dans le rapport.
  Usage : ANALYSE_PERFORMANCE.bat  [-Secondes 120]
  A lancer avec Sentinel 4 ouvert, dans les conditions habituelles (postes et tablettes connectes).
=================================================================
#>
param([int]$Secondes = 60)
$ErrorActionPreference = 'Continue'
if ($Secondes -lt 20) { $Secondes = 20 }
$rapport = Join-Path ([Environment]::GetFolderPath('Desktop')) ('PERF_LCC_SENTINEL_{0:yyyy-MM-dd_HHmm}.txt' -f (Get-Date))
$L = New-Object System.Collections.Generic.List[string]
function W([string]$t) { $L.Add($t) }
function Titre([string]$t) { W ''; W ('=' * 74); W "  $t"; W ('=' * 74) }
$alertes = New-Object System.Collections.Generic.List[string]
function Alerte([string]$t) { $alertes.Add($t) }

function Get-Perf {
    try { return Invoke-RestMethod -Uri 'http://127.0.0.1:8081/api/perf' -TimeoutSec 3 } catch { return $null }
}
function Get-Echantillon {
    # Temps processeur cumule (s) et memoire de chaque processus, avec sa ligne de commande.
    $cim = @{}
    Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | ForEach-Object { $cim[[int]$_.ProcessId] = $_ }
    $res = @{}
    foreach ($p in Get-Process -ErrorAction SilentlyContinue) {
        $cpu = $null; try { $cpu = $p.TotalProcessorTime.TotalSeconds } catch {}
        $c = $cim[[int]$p.Id]
        $res[[int]$p.Id] = [pscustomobject]@{ Id = $p.Id; Nom = $p.ProcessName; Cpu = $cpu; MemMo = [math]::Round($p.WorkingSet64 / 1MB, 0);
            Cmd = $(if ($c) { [string]$c.CommandLine } else { '' }) }
    }
    return $res
}
function Get-TypeChrome([string]$cmd) {
    if ($cmd -match '--type=renderer') { if ($cmd -match '--extension-process') { return 'extension' } return 'onglets/pages (renderer)' }
    if ($cmd -match '--type=gpu-process') { return 'carte graphique (gpu)' }
    if ($cmd -match '--type=utility') { return 'services (utility)' }
    if ($cmd -match '--type=crashpad') { return 'crashpad' }
    if ($cmd -match '--type=') { return 'autre' }
    return 'navigateur (principal)'
}

$coeurs = [Environment]::ProcessorCount
Write-Host ''
Write-Host "  Analyse de performance LCC SENTINEL 4 : mesure pendant $Secondes s, ne pas fermer cette fenetre..."

Titre 'PC SERVEUR'
W "Date : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')   PC : $env:COMPUTERNAME   Utilisateur : $env:USERNAME"
try {
    $os = Get-CimInstance Win32_OperatingSystem; $cpuInfo = Get-CimInstance Win32_Processor | Select-Object -First 1
    W "Windows : $($os.Caption) $($os.Version)"
    W "Processeur : $($cpuInfo.Name.Trim()) - $coeurs coeurs logiques"
    $totMo = [math]::Round($os.TotalVisibleMemorySize / 1024); $libreMo = [math]::Round($os.FreePhysicalMemory / 1024)
    W ("Memoire : {0:N0} Mo au total, {1:N0} Mo libres au debut ({2:N0} %)" -f $totMo, $libreMo, (100 * $libreMo / $totMo))
    W ("Allume depuis : {0:N1} h" -f ((Get-Date) - $os.LastBootUpTime).TotalHours)
} catch { W "(informations systeme indisponibles : $($_.Exception.Message))" }

# -- Mesure ----------------------------------------------------------------------
$perf0 = Get-Perf
$e0 = Get-Echantillon; $t0 = Get-Date
$charges = New-Object System.Collections.Generic.List[double]
$memLibre = New-Object System.Collections.Generic.List[double]
$fin = $t0.AddSeconds($Secondes)
while ((Get-Date) -lt $fin) {
    Start-Sleep -Seconds 5
    try { $charges.Add([double](Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average) } catch {}
    try { $memLibre.Add([double](Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1024) } catch {}
    Write-Host -NoNewline '.'
}
Write-Host ''
$e1 = Get-Echantillon; $dt = ((Get-Date) - $t0).TotalSeconds
$perf1 = Get-Perf

# CPU % de chaque processus sur la periode (100 % = tout le PC)
$lignes = foreach ($id in $e1.Keys) {
    $b = $e1[$id]; $a = $e0[$id]
    $cpuPct = $null
    if ($b.Cpu -ne $null -and $a -and $a.Cpu -ne $null) { $cpuPct = [math]::Round(100 * ($b.Cpu - $a.Cpu) / ($dt * $coeurs), 1) }
    [pscustomobject]@{ Id = $id; Nom = $b.Nom; CpuPct = $cpuPct; MemMo = $b.MemMo; Cmd = $b.Cmd }
}

Titre "SYSTEME PENDANT LA MESURE ($([math]::Round($dt)) s)"
if ($charges.Count) {
    $moy = [math]::Round(($charges | Measure-Object -Average).Average, 0); $max = ($charges | Measure-Object -Maximum).Maximum
    W "Processeur total : moyenne $moy %, maximum $max %"
    if ($moy -ge 50) { Alerte "Processeur du PC tres charge en moyenne ($moy %)." }
}
if ($memLibre.Count) {
    $minLibre = [math]::Round(($memLibre | Measure-Object -Minimum).Minimum)
    W "Memoire libre minimum : $minLibre Mo"
    if ($minLibre -lt 800) { Alerte "Memoire libre basse ($minLibre Mo) : Windows utilise le disque, tout ralentit." }
}

# -- Navigateur (Sentinel 4) -----------------------------------------------------
foreach ($nav in @('chrome', 'msedge')) {
    $p = @($lignes | Where-Object { $_.Nom -eq $nav })
    if (-not $p.Count) { continue }
    $libelle = if ($nav -eq 'chrome') { 'GOOGLE CHROME' } else { 'MICROSOFT EDGE' }
    Titre "$libelle (application Sentinel 4 + autres onglets eventuels)"
    $cpuNav = [math]::Round(($p | Where-Object { $_.CpuPct -ne $null } | Measure-Object -Property CpuPct -Sum).Sum, 1)
    $memNav = ($p | Measure-Object -Property MemMo -Sum).Sum
    W ("TOTAL : {0} processus, processeur {1} %, memoire {2:N0} Mo" -f $p.Count, $cpuNav, $memNav)
    $p | Group-Object { Get-TypeChrome $_.Cmd } | ForEach-Object {
        $c = [math]::Round(($_.Group | Where-Object { $_.CpuPct -ne $null } | Measure-Object -Property CpuPct -Sum).Sum, 1)
        $m = ($_.Group | Measure-Object -Property MemMo -Sum).Sum
        W ("  {0,-28} {1,3} proc.  processeur {2,5} %  memoire {3,6:N0} Mo" -f $_.Name, $_.Count, $c, $m)
    }
    $apps = @($p | Where-Object { $_.Cmd -match '--app=' } | ForEach-Object { if ($_.Cmd -match '--app=(\S+)') { $Matches[1] } })
    W "Fenetres application ouvertes : $(if ($apps.Count) { ($apps | Select-Object -Unique) -join ' | ' } else { 'aucune en mode --app (onglet normal ?)' })"
    if ((@($p | Where-Object { $_.Cmd -match '--disable-gpu' })).Count) { W 'Acceleration graphique : DESACTIVEE (--disable-gpu) -> animations et plans dessines par le processeur' }
    elseif (-not (@($p | Where-Object { $_.Cmd -match '--type=gpu-process' })).Count) { W 'Acceleration graphique : pas de processus GPU visible' }
    else { W 'Acceleration graphique : processus GPU present' }
    $big = $p | Sort-Object MemMo -Descending | Select-Object -First 5
    W 'Les 5 plus gros processus :'
    foreach ($x in $big) { W ("  PID {0,-6} {1,-28} processeur {2,5} %  memoire {3,6:N0} Mo" -f $x.Id, (Get-TypeChrome $x.Cmd), $x.CpuPct, $x.MemMo) }
    if ($cpuNav -ge 15) { Alerte "$libelle consomme $cpuNav % du processeur (attendu en v2.0.49 : < 5 % au repos). Verifier : neige activee dans CONFIG > AFFICHAGE ? autres onglets / videos ouverts ?" }
    if ($memNav -ge 1500) { Alerte ("$libelle utilise {0:N0} Mo. Fermer les autres onglets ; la page PLANS charge un tres grand plan (~500 Mo)." -f $memNav) }
}

# -- Serveur Python --------------------------------------------------------------
Titre 'SERVEUR (sentinel_server.py)'
$srv = @($lignes | Where-Object { $_.Cmd -match 'sentinel_server\.py' -and $_.Nom -match '^python' })
if (-not $srv.Count) {
    W 'Processus du serveur INTROUVABLE.'
    Alerte 'Le serveur ne tourne pas (voir DIAGNOSTIC_SERVEUR.bat).'
} else {
    foreach ($x in $srv) { W ("PID {0} : processeur {1} %  memoire {2:N0} Mo" -f $x.Id, $x.CpuPct, $x.MemMo) }
    $cpuSrv = ($srv | Measure-Object -Property CpuPct -Sum).Sum
    if ($cpuSrv -ge 10) { Alerte "Le serveur Python consomme $cpuSrv % du processeur (attendu : < 2 %)." }
}
if ($perf0 -and $perf1) {
    $min = [math]::Max(0.1, $dt / 60)
    W ("Version du serveur : v{0}   en service depuis : {1}" -f $perf1.version, $perf1.startedAt)
    W ("Memoire du serveur (interne) : {0} Mo" -f $perf1.memoryMb)
    W ("Etat partage : {0:N0} Ko dont listes CREW/PAX {1:N0} Ko   (fichier d'etat {2:N0} Ko)" -f ($perf1.snapshotBytes / 1KB), ($perf1.listsBytes / 1KB), ($perf1.stateFileBytes / 1KB))
    W ("Retard de traitement : moyen {0} ms, maximum {1} ms (depuis le demarrage)" -f $perf1.loopLagAvgMs, $perf1.loopLagMaxMs)
    if ($perf1.loopLagMaxMs -ge 500) { Alerte "Le serveur a eu jusqu'a $($perf1.loopLagMaxMs) ms de retard : messages traites en retard pour tous les postes." }
    $clients = @($perf1.clients)
    W "Appareils connectes : $($clients.Count)"
    foreach ($c in $clients) { W ("  - {0} ({1}) {2}" -f $c.name, $c.role, $c.ip) }
    W ''
    W ("Sur la periode (par minute) :")
    $out = ($perf1.bytesOut - $perf0.bytesOut) / 1KB / $min
    $in = ($perf1.bytesIn - $perf0.bytesIn) / 1KB / $min
    W ("  Recu par le serveur  : {0,8:N0} Ko/min" -f $in)
    W ("  Envoye par le serveur: {0,8:N0} Ko/min  ({1:N0} messages/min)" -f $out, (($perf1.msgOut - $perf0.msgOut) / $min))
    W ("  Etats complets envoyes AVEC listes : {0:N1}/min   SANS listes : {1:N1}/min" -f (($perf1.fullStateWithLists - $perf0.fullStateWithLists) / $min), (($perf1.fullStateLight - $perf0.fullStateLight) / $min))
    W '  Messages recus par type :'
    $types = @{}
    foreach ($pr in $perf1.msgIn.PSObject.Properties) { $types[$pr.Name] = [double]$pr.Value - $(if ($perf0.msgIn.PSObject.Properties[$pr.Name]) { [double]$perf0.msgIn.($pr.Name) } else { 0 }) }
    $types.GetEnumerator() | Sort-Object Value -Descending | Where-Object { $_.Value -gt 0 } | ForEach-Object { W ("    {0,-22} {1,7:N1}/min" -f $_.Key, ($_.Value / $min)) }
    if ($out -ge 5000) { Alerte ("Le serveur envoie {0:N0} Ko/min : beaucoup de synchronisations (trop de postes ? listes renvoyees en boucle ?)." -f $out) }
} elseif ($perf1) {
    W 'Compteurs du serveur : une seule mesure obtenue.'
} else {
    W 'Compteurs du serveur indisponibles (/api/perf) : serveur arrete, ou version anterieure a v2.0.49.'
}

# -- Autres programmes ----------------------------------------------------------
Titre 'AUTRES PROGRAMMES LES PLUS GOURMANDS'
$autres = $lignes | Where-Object { $_.Nom -notin @('chrome', 'msedge', 'Idle', 'System') -and -not ($_.Cmd -match 'sentinel_server\.py') -and $_.CpuPct -ne $null }
W 'Processeur :'
$autres | Sort-Object CpuPct -Descending | Select-Object -First 6 | ForEach-Object { W ("  {0,-28} processeur {1,5} %  memoire {2,6:N0} Mo" -f $_.Nom, $_.CpuPct, $_.MemMo) }
W 'Memoire :'
$lignes | Where-Object { $_.Nom -notin @('chrome', 'msedge') } | Group-Object Nom | ForEach-Object {
    [pscustomobject]@{ Nom = $_.Name; Mem = ($_.Group | Measure-Object -Property MemMo -Sum).Sum; N = $_.Count } } |
    Sort-Object Mem -Descending | Select-Object -First 6 | ForEach-Object { W ("  {0,-28} {1,3} proc.  memoire {2,6:N0} Mo" -f $_.Nom, $_.N, $_.Mem) }

# -- Verdict ---------------------------------------------------------------------
Titre 'VERDICT'
if (-not $alertes.Count) { W 'Rien d''anormal detecte.' } else { foreach ($a in $alertes) { W "  [!] $a" } }
W ''
W 'Reperes (v2.0.49, mesures en test) : Sentinel 4 au repos ~1 % de processeur par page ;'
W 'Chrome 300 a 600 Mo hors page PLANS ; serveur Python < 2 % et < 100 Mo.'

$L | Set-Content -LiteralPath $rapport -Encoding UTF8
Write-Host ''
Write-Host "  Rapport cree : $rapport" -ForegroundColor Green
Start-Process notepad.exe -ArgumentList "`"$rapport`""
