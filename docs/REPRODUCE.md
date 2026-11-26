# Reproduire tout le travail méandre (PC Windows, HFSS Student)

## 0. Prérequis
Windows 10/11, ANSYS Electronics Desktop Student 2025 R2 (v252), Python 3.12, Git.

## 1. Installation (une fois)
```powershell
git clone https://github.com/Bouhafs-Aek/antenna-agent.git
cd antenna-agent
py -3.12 -m pip install -e .
py -3.12 -m pip install pyaedt==1.8.0 pywin32 ansys-pythonnet numpy matplotlib
```
Copier dans `scripts\` : run_today.ps1, summarize_runs.py, export_hfss_drawings.py, collect_native.ps1 (si non présents après `git pull`).

## 2. Simuler les 7 cas (un par session Windows)
```powershell
.\scripts\run_today.ps1 -List
.\scripts\run_today.ps1 -Next
```
Après CHAQUE cas : fermer la session Windows, rouvrir, relancer `-Next`. Résultats rangés dans `FINAL_RUNS\<date>\<cas>\` (native, results, logs, design) + SUMMARY.md + S11_tous_les_cas.png.
Ordre : 01 réplique RO3003, 02 B3 RO3003 s100, 03 réplique FR4, 04 réplique FR4 adaptée, 05 B3 FR4 non adaptée, 06 B3 FR4 adaptée (à fabriquer), 07 B3 FR4 finale.

## 3. Dessins HFSS (optionnel, session fraîche, un cas à la fois)
```powershell
$env:PYTHONPATH=(Get-Location).Path
$env:ANSYSEMSV_ROOT252="C:\Program Files\ANSYS Inc\ANSYS Student\v252\AnsysEM"
$env:AEDT_VERSION="2025.2"; $env:AEDT_STUDENT="1"; $env:AEDT_GUI="1"; $env:AEDT_COM="1"
py -3.12 scripts\export_hfss_drawings.py FINAL_RUNS\<date>\06_B3_FR4_matched\native
```

## 4. Comparer aux valeurs de référence
RO3003 réplique −27,4 dB @2,455 ; B3 RO3003 s100 bande 1,650–1,878 ; B3 FR4 adaptée −24,0 dB @1,755, bande 1,668–2,004 ; B3 FR4 finale −21,0 dB @1,806.
Un écart de 1 à 3 % en fréquence est normal (maillage, FR4).

## 5. Refaire l'adaptation B3 FR4 (si on change la carte)
```powershell
py -3.12 -m antenna_agent match --s11 <s11.csv du cas b3 non adapté> --spec <spec b3> --band 1.71 1.88 --maxlen 30 -o <sortie>
```
Puis simuler la sortie dans HFSS (cas séparé, ne jamais écraser le cas validé).

## 6. Fabrication (b3_matched)
`examples\gad_meander_fr4\b3_matched\fabrication\` : Gerber GTL/GBL/GKO, DXF, fab_sheet.txt, kicad\ (.kicad_pcb/.kicad_sch/.kicad_pro). Vérifier les Gerber dans un visualiseur avant commande ; mesurer au NanoVNA.

## 7. Si HANG / "COM table not readable"
Fermer la session Windows, relancer le même cas. Ne pas toucher à aedt_boot_snippet.
