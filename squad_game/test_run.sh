#!/bin/bash
cd "$(dirname "$0")"
[ -d .godot ] || /home/claude/gd/redot.linuxbsd.editor.x86_64 --headless --import --path . >/dev/null 2>&1
timeout 60 xvfb-run -a -s "-screen 0 1280x576x24" /home/claude/gd/redot.linuxbsd.editor.x86_64 --path . --rendering-driver opengl3 --resolution 1280x576 --fixed-fps 60 -- --test 2>&1 | grep -v "^$" | tail -30
