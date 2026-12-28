cd /home/user/POulakkkkk/jeu; G=/tmp/claude-0/s/588300115382/scratchpad/tools/g/Godot_v4.7.2-stable_linux.x86_64
timeout 30 $G --headless --path . --import 2>&1 | grep -E "rror" -A2 | head -5
for f in $(ls perso/*.gd joueur/*.gd objets/*.gd eau/*.gd menu/*.gd sons/*.gd *.gd outils/essai.gd 2>/dev/null); do echo $f; done | xargs -P4 -I{} sh -c "timeout 25 $G --headless --path . --check-only -s {} 2>&1 | grep -E 'rror' -A1 | sed 's|^|{} : |' | head -6" | sort -u | head -${N:-24}
