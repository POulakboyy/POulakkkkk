# affs.sh L H spp scene... : l'une apres l'autre
cd "$ATELIER"; export OUT=$PWD/out   # ATELIER : dossier de travail (villa.blend dans out/, textures dans src/); L=$1; H=$2; N=$3; shift 3
for q in "$@"; do python affiche.py out/scene_$q.bin out/a_$q.jpg $L $H $N $X > out/aff_$q.log 2>&1; grep -hE "Error|line [0-9]|Saved" out/aff_$q.log; done
