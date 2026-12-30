cd "$ATELIER"; P=python
for e in ours chat lapin cochon canard; do (timeout 100 $P persos.py $e perso 2>&1 | grep -E "Error|line [0-9]| s$" | cut -c1-60) & done; wait
