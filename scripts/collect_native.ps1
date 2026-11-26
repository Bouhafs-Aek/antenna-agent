# Copie les fichiers NATIFS HFSS (antenna.aedt + antenna.aedtresults + logs) de chaque sortie de simulation
# vers le dossier du cas, sous <cas>\native\. N'altère ni hfss_build.py ni les .ps1 de simulation.
# Lancer depuis la racine du dépôt, HFSS FERMÉ :   .\scripts\collect_native.ps1
$map = @(
 @("out\gad_meander_replica",  "examples\gad_meander_replica\native"),
 @("out_b3\s100",              "examples\gad_meander_b3_ro3003\s100\native"),
 @("out_fr4\replica_v100",         "examples\gad_meander_fr4\replica\v100\native"),
 @("out_fr4\replica_matched_v100", "examples\gad_meander_fr4\replica_matched\v100\native"),
 @("out_fr4\b3_v100",              "examples\gad_meander_fr4\b3\v100\native"),
 @("out_fr4\b3_matched_v100",      "examples\gad_meander_fr4\b3_matched\v100\native"),
 @("out_fr4\b3_final_v100",        "examples\gad_meander_fr4\b3_final\v100\native")
)
foreach ($m in $map) {
  $src = $m[0]; $dst = $m[1]
  if (-not (Test-Path $src)) { Write-Host "absent : $src"; continue }
  New-Item -ItemType Directory -Force -Path $dst | Out-Null
  foreach ($n in "antenna.aedt","antenna.aedtresults","run_log.txt","solver_messages.txt","validation.txt") {
    $p = Join-Path $src $n
    if (Test-Path $p) { Copy-Item $p $dst -Recurse -Force }
  }
  Get-ChildItem $src -Filter "*.lock" -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
  Remove-Item (Join-Path $dst "*.lock") -Force -ErrorAction SilentlyContinue
  Write-Host "ok     : $src -> $dst"
}
