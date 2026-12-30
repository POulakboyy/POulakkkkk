"""Prepare le dossier enceinte-source livre avec le jeu (GPL : le code va avec le programme). python paquet.py DOSSIER_DE_SORTIE"""
import json, os, shutil, subprocess, sys
ICI = os.path.dirname(os.path.abspath(__file__)); D = sys.argv[1]; shutil.rmtree(D, ignore_errors=True); os.makedirs(D)
for n in ("Cargo.toml", "Cargo.lock"): shutil.copy(f"{ICI}/{n}", D)
shutil.copytree(f"{ICI}/src", f"{D}/src"); shutil.copy("/usr/share/common-licenses/GPL-3", f"{D}/LICENSE-GPL-3.txt")
m = json.loads(subprocess.run(["cargo", "metadata", "--offline", "--format-version", "1", "--filter-platform", "x86_64-pc-windows-gnu"], cwd=ICI, capture_output=True, check=True).stdout)
ids = {n["id"] for n in m["resolve"]["nodes"]}; vus = {}; liste = []
for p in sorted((p for p in m["packages"] if p["id"] in ids and p["name"] != "enceinte"), key=lambda p: p["name"]):
    r = os.path.dirname(p["manifest_path"]); liste.append(f"{p['name']} {p['version']} : {p.get('license')} ({p.get('repository') or ''})")
    if p["name"] == "shairplay": shutil.copytree(r, f"{D}/shairplay-{p['version']}", ignore=shutil.ignore_patterns(".cargo*", "target", "docs", "tests", "examples"))
    for b, ds, fs in os.walk(r):
        if b.count(os.sep)-r.count(os.sep) > 2: ds[:] = []
        for f in fs:
            if f.upper().startswith(("LICENSE", "LICENCE", "COPYING", "NOTICE", "UNLICENSE")): vus.setdefault(open(f"{b}/{f}", errors="replace").read().strip(), []).append(f"{p['name']} {p['version']}")
with open(f"{D}/LICENCES.txt", "w") as o: o.write("Bibliotheques liees a enceinte.exe\n\n"+"\n".join(liste)+"\n"+"".join(f"\n{'='*78}\n{', '.join(sorted(set(q)))}\n{'='*78}\n\n{t}\n" for t, q in vus.items()))
print(len(liste), "bibliotheques,", len(vus), "textes")
