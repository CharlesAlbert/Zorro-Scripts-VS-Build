<#
  Close-ZorroIfRunning.ps1 - Appele en PRE-BUILD. Si Zorro tourne, DEMANDE confirmation (popup) avant de le fermer,
  car Zorro garde la DLL verrouillee apres un run. On ne coupe JAMAIS Zorro sans l'accord de l'utilisateur.
    exit 0 : Zorro absent, ou ferme sur accord -> la compilation continue.
    exit 1 : l'utilisateur refuse -> la compilation est ANNULEE (Zorro laisse tranquille).
  -OnlyIfBusy : ne poser la question QUE si Zorro semble occupe (Trade/Test/Train/Run). Sinon (idle) : ne rien faire
                (exit 0) ; la compilation peut alors echouer si la DLL est verrouillee - a toi de voir.
#>
param([switch]$OnlyIfBusy)
$ErrorActionPreference = 'SilentlyContinue'

$procs = @(Get-Process -Name 'Zorro','Zorro64' -ErrorAction SilentlyContinue)
if ($procs.Count -eq 0) { exit 0 }                       # Zorro absent : rien a faire.

# Heuristique "occupe" (best-effort) : titre de fenetre evoquant une tache en cours. Non fiable a 100%.
$busy = $false
foreach ($p in $procs) { if ($p.MainWindowTitle -match '(?i)\b(Trade|Test|Train|Run|Backtest)\b') { $busy = $true } }

if ($OnlyIfBusy -and -not $busy) { exit 0 }              # mode "seulement si occupe" et Zorro idle -> on n'interrompt pas.

Add-Type -AssemblyName System.Windows.Forms | Out-Null
$etat = if ($busy) { "Zorro semble OCCUPE (Trade/Test/Train/Run en cours)." } else { "Zorro est ouvert (etat inconnu)." }
$msg  = "$etat`n`nPour recompiler, la DLL doit etre liberee.`nFermer Zorro maintenant ?`n`n" +
        "  Oui = fermer Zorro, puis compiler`n  Non = ANNULER la compilation (Zorro reste ouvert)"
$res = [System.Windows.Forms.MessageBox]::Show(
          $msg, 'Zorro-Scripts-VS-Build',
          [System.Windows.Forms.MessageBoxButtons]::YesNo,
          [System.Windows.Forms.MessageBoxIcon]::Warning,
          [System.Windows.Forms.MessageBoxDefaultButton]::Button2)   # defaut = Non (prudence)

if ($res -eq [System.Windows.Forms.DialogResult]::Yes) {
    $procs | Stop-Process -Force
    Start-Sleep -Milliseconds 600
    Write-Host 'Zorro ferme sur accord de l''utilisateur.'
    exit 0
} else {
    Write-Host 'Compilation ANNULEE : Zorro laisse ouvert (choix de l''utilisateur).'
    exit 1
}
