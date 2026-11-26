"""Exporte les DESSINS natifs HFSS d'un projet déjà simulé (antenna.aedt) : vues du modèle 3D (PNG) + géométrie (STEP/SAT).
N'altère ni le projet ni les résultats. Réutilise l'attache HFSS validée (emit_hfss.HEADER) : mêmes variables d'environnement.
Usage (PowerShell, depuis la racine du dépôt, HFSS fermé, session Windows fraîche) :
  $env:PYTHONPATH=(Get-Location).Path
  py -3.12 scripts\export_hfss_drawings.py FINAL_RUNS\2026-11-26\06_B3_FR4_matched\native
Le dossier donné doit contenir antenna.aedt. Sortie : <dossier>\..\drawings\  (view_*.png, antenna.step)."""
import os, subprocess, sys, tempfile
from pathlib import Path
from antenna_agent.emit_hfss import HEADER, _BOOT

if len(sys.argv) < 2:
    sys.exit(__doc__)
proj = Path(sys.argv[1]).resolve()
if not (proj / "antenna.aedt").exists():
    sys.exit("antenna.aedt introuvable dans %s" % proj)
out = proj.parent / "drawings"; out.mkdir(exist_ok=True)

BODY = '''
    import traceback
    D = Path(r"%s"); log = []
    hfss.modeler.model_units = "mm"
    for orient in ("isometric", "top", "bottom", "front", "right", "back"):
        p = D / ("view_%%s.png" %% orient)
        try:
            hfss.post.export_model_picture(full_path=str(p), width=1920, height=1080, orientation=orient,
                                           show_axis=True, show_grid=False, show_ruler=True)
            log.append("ok  " + p.name)
        except Exception as e:
            log.append("ERR %%s: %%r" %% (p.name, e))
    for ext in (".step", ".sat"):
        try:
            try:
                hfss.export_3d_model(file_name="antenna", file_path=str(D), file_format=ext)
            except TypeError:
                hfss.modeler.oeditor.Export(["NAME:ExportParameters", "AllowRegionDependentPartSelectionForPMLCreation:=", True,
                    "AllowRegionSelectionForPMLCreation:=", True, "Selections:=", ",".join(hfss.modeler.object_names),
                    "File Name:=", str(D / ("antenna" + ext)), "Major Version:=", -1, "Minor Version:=", -1])
            log.append("ok  antenna" + ext)
        except Exception as e:
            log.append("ERR antenna%%s: %%r" %% (ext, e))
    (D / "drawings_log.txt").write_text("\\n".join(log)); print("\\n".join(log))
finally:
    try:
        hfss.release_desktop(close_projects=True, close_desktop=True)
    except Exception:
        pass
''' % str(out)

script = HEADER.replace("@@BOOT@@\n", _BOOT) + BODY
tmp = Path(tempfile.mkdtemp()) / "hfss_drawings.py"; tmp.write_text(script, encoding="utf-8")
sys.exit(subprocess.call([sys.executable, "-u", str(tmp), str(proj)]))
