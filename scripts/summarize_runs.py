"""Résumé des runs d'un dossier FINAL_RUNS/<date> : SUMMARY.md + S11_tous_les_cas.png (depuis les CSV HFSS)."""
import csv, math, os, sys
import matplotlib; matplotlib.use("Agg"); import matplotlib.pyplot as plt
root = sys.argv[1]
BAND = lambda n: (2.2, 2.7) if "replica" in n else (1.71, 1.88)
rows = []; fig, ax = plt.subplots(figsize=(8, 5))
for c in sorted(d for d in os.listdir(root) if os.path.exists(os.path.join(root, d, "results", "s11.csv"))):
    f = []; s = []
    for r in csv.DictReader(open(os.path.join(root, c, "results", "s11.csv"))):
        g = complex(float(r["re"]), float(r["im"])); f.append(float(r["f_GHz"])); s.append(20 * math.log10(max(abs(g), 1e-9)))
    i = min(range(len(s)), key=s.__getitem__); band = "aucune"
    if s[i] <= -10:
        a = i
        while a > 0 and s[a - 1] <= -10: a -= 1
        b = i
        while b < len(f) - 1 and s[b + 1] <= -10: b += 1
        band = "%.3f-%.3f" % (f[a], f[b])
    lo, hi = BAND(c); worst = max(s[k] for k in range(len(f)) if lo <= f[k] <= hi)
    gp = os.path.join(root, c, "results", "gain.csv")
    g = "/".join("%.1f" % float(r["peak_gain_dBi"]) for r in csv.DictReader(open(gp))) if os.path.exists(gp) else "-"
    nat = "oui" if os.path.exists(os.path.join(root, c, "native", "antenna.aedt")) else "non"
    rows.append((c, "%.1f" % s[i], "%.3f" % f[i], band, "%.1f" % worst, g, nat)); ax.plot(f, s, label=c)
ax.axhline(-10, color="k", ls="--", lw=.8); ax.set_xlabel("GHz"); ax.set_ylabel("S11 dB"); ax.grid(alpha=.3); ax.legend(fontsize=7)
fig.savefig(os.path.join(root, "S11_tous_les_cas.png"), dpi=150, bbox_inches="tight")
with open(os.path.join(root, "SUMMARY.md"), "w") as o:
    o.write("# Résultats HFSS (recalculés depuis les CSV)\n\n| Cas | S11 min dB | f@min GHz | Bande < -10 dB | Pire S11 bande visée | Gain dBi | .aedt |\n|---|---|---|---|---|---|---|\n")
    for r in rows: o.write("| " + " | ".join(r) + " |\n")
print(open(os.path.join(root, "SUMMARY.md")).read())
