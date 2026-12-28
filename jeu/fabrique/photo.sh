# photo.sh scene args... : lance une scene du jeu sans ecran
S=/tmp/claude-0/s/588300115382/scratchpad; cd /home/user/POulakkkkk/jeu; sc=$1; shift
timeout ${T:-100} xvfb-run -a -s "-screen 0 ${R:-1280x720}x24" $S/tools/g/Godot_v4.7.2-stable_linux.x86_64 --path . --rendering-driver opengl3 --audio-driver Dummy ${F} --resolution ${R:-1280x720} $sc -- "$@" 2>&1 | grep -vE "^$|interpolation|multimesh_instance_set|backtrace|\[0\] _process|V-Sync|set_use_vsync|^OpenGL|^Godot Engine" | head -${N:-24}
