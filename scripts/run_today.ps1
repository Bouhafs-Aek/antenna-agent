# Reproduit UN cas méandre dans HFSS Student puis range tout dans un dossier structuré datés.
# Appelle les scripts de simulation VALIDÉS tels quels (rien n'est modifié). Depuis la racine du dépôt.
#   .\scripts\run_today.ps1 -Next            -> lance le prochain cas non fait aujourd'hui
#   .\scripts\run_today.ps1 -Case 06_B3_FR4_matched
#   .\scripts\run_today.ps1 -List
# UN cas par session Windows : après chaque cas, FERMEZ LA SESSION Windows, puis relancez -Next.
param([string]$Case, [switch]$Next, [switch]$List)
$root = (Get-Location).Path
if (-not (Test-Path "examples")) { Write-Host "Lancer depuis la racine du dépôt."; exit 1 }
$date = Get-Date -Format "yyyy-MM-dd"
$dest = Join-Path $root "FINAL_RUNS\$date"
# id ; commande de simulation ; dossier de sortie produit ; dossier du cas (spec/design/preview) ; bande analyse
$cases = @(
 @{id="01_replica_RO3003";        run={ & .\examples\gad_meander_replica\run.ps1 };                                      out="out\gad_meander_replica";   src="examples\gad_meander_replica";                          band="2.2 2.7"},
 @{id="02_B3_RO3003_s100";        run={ & .\examples\gad_meander_b3_ro3003\run_all.ps1 -Only s100 -Force };              out="out_b3\s100";               src="examples\gad_meander_b3_ro3003\s100";                   band="1.71 1.88"},
 @{id="03_replica_FR4";           run={ & .\examples\gad_meander_fr4\run_fr4.ps1 -Case replica -Only v100 -Force };       out="out_fr4\replica_v100";         src="examples\gad_meander_fr4\replica\v100";         band="2.2 2.7"},
 @{id="04_replica_FR4_matched";   run={ & .\examples\gad_meander_fr4\run_fr4.ps1 -Case replica_matched -Force };         out="out_fr4\replica_matched_v100"; src="examples\gad_meander_fr4\replica_matched\v100"; band="2.2 2.7"},
 @{id="05_B3_FR4_unmatched";      run={ & .\examples\gad_meander_fr4\run_fr4.ps1 -Case b3 -Only v100 -Force };            out="out_fr4\b3_v100";              src="examples\gad_meander_fr4\b3\v100";              band="1.71 1.88"},
 @{id="06_B3_FR4_matched";        run={ & .\examples\gad_meander_fr4\run_fr4.ps1 -Case b3_matched -Force };               out="out_fr4\b3_matched_v100";      src="examples\gad_meander_fr4\b3_matched\v100";      band="1.71 1.88"},
 @{id="07_B3_FR4_final";          run={ & .\examples\gad_meander_fr4\run_fr4.ps1 -Case b3_final -Force };                 out="out_fr4\b3_final_v100";        src="examples\gad_meander_fr4\b3_final\v100";        band="1.71 1.88"}
)
if ($List) { $cases | ForEach-Object { $d = Test-Path "$dest\$($_.id)\DONE.txt"; "{0}  {1}" -f $(if($d){"[fait]"}else{"[ ]  "}), $_.id }; exit 0 }
if ($Next) { $c = $cases | Where-Object { -not (Test-Path "$dest\$($_.id)\DONE.txt") } | Select-Object -First 1
             if (-not $c) { Write-Host "Tous les cas sont faits aujourd'hui."; exit 0 } }
else { $c = $cases | Where-Object { $_.id -eq $Case }; if (-not $c) { Write-Host "Cas inconnu. Utiliser -List."; exit 1 } }
$cd = Join-Path $dest $c.id
foreach ($sub in "native","results","logs","design") { New-Item -ItemType Directory -Force -Path "$cd\$sub" | Out-Null }
Write-Host "=== $($c.id) ==="
Remove-Item $c.out -Recurse -Force -ErrorAction SilentlyContinue
& $c.run
if (-not (Test-Path "$($c.out)\s11.csv")) { Write-Host "ECHEC : pas de s11.csv. Si HANG/COM : fermez la session Windows et relancez la même commande."; exit 2 }
# rapport (analyse) si absent
if (-not (Test-Path "$($c.out)\report\report.html")) { $b = $c.band -split " "; py -3.12 scripts\analyse.py $c.out --band $b[0] $b[1] }
# résultats HFSS (csv + rapport)
foreach ($f in "s11.csv","gain.csv","patterns.csv") { if (Test-Path "$($c.out)\$f") { Copy-Item "$($c.out)\$f" "$cd\results\" -Force } }
if (Test-Path "$($c.out)\report") { Copy-Item "$($c.out)\report" "$cd\results\report" -Recurse -Force }
# natifs HFSS
foreach ($n in "antenna.aedt","antenna.aedtresults") { if (Test-Path "$($c.out)\$n") { Copy-Item "$($c.out)\$n" "$cd\native\" -Recurse -Force } }
# logs
foreach ($n in "run_log.txt","solver_messages.txt","validation.txt","solver_failed.txt","gain_error.txt") { if (Test-Path "$($c.out)\$n") { Copy-Item "$($c.out)\$n" "$cd\logs\" -Force } }
Get-ChildItem $c.out -Filter "solver_messages_try*.txt" -ErrorAction SilentlyContinue | Copy-Item -Destination "$cd\logs\" -Force
# définition du cas
foreach ($n in "spec.yaml","design.json","preview.png","RUN.md") { if (Test-Path "$($c.src)\$n") { Copy-Item "$($c.src)\$n" "$cd\design\" -Force } }
if (Test-Path "$($c.src)\initial\hfss_build.py") { Copy-Item "$($c.src)\initial\hfss_build.py" "$cd\design\" -Force }
elseif (Test-Path "$($c.src)\hfss\hfss_build.py") { Copy-Item "$($c.src)\hfss\hfss_build.py" "$cd\design\" -Force }
# environnement (une fois par jour)
if (-not (Test-Path "$dest\ENV.txt")) {
  "date: $date" | Out-File "$dest\ENV.txt"; (py -3.12 --version 2>&1) | Out-File "$dest\ENV.txt" -Append
  "HFSS: Student 2025 R2 (v252)" | Out-File "$dest\ENV.txt" -Append
  (py -3.12 -m pip freeze 2>&1) | Out-File "$dest\ENV.txt" -Append
  (Get-CimInstance Win32_OperatingSystem | Select-Object -ExpandProperty Caption) | Out-File "$dest\ENV.txt" -Append
}
"fait $(Get-Date -Format s)" | Out-File "$cd\DONE.txt"
py -3.12 scripts\summarize_runs.py $dest
Write-Host "`nCas $($c.id) rangé dans $cd"
Write-Host ">>> FERMEZ LA SESSION WINDOWS maintenant, puis relancez : .\scripts\run_today.ps1 -Next"
