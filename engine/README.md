# ذِكْرَى engine (config-driven builder)
One spec JSON per video instead of a 260 KB build script.
    python3 engine/make.py engine/spec_<name>.json [--dry]
- spec: name, workdir (needs c/ ; fx/ is auto-filled from fx_all + sfx_cc0 as kn_*), audio, out, icons (python files with dict S), cards [start,end,[[text,key,size]],icon,[extras]], end, AN anchors ("a0"/"a1" = voice start/end), sound_var, sound_trn ("a|b|c" rotates per transition), design_py (defines H), assets_py (makes bg/dust/ring/vig), assets names, design params (wipe_color/start/step/hh, ambience, cam, dust1_xy, dust2_xy, ring_xy).
- --dry builds layers and the filter graph without rendering (checks everything, costs ~20 s).
- Sound: fxmix.render gain 4.0 (tanh), pools in fxmix.ENTER/KEY include 84 own effects + CC0 Kenney (casino pack removed on request).
- New design = new design_*.py + assets_*.py + design params; new icons = new icons_*.py (run banscan.py and LOOK at the board first).
Example: spec_kalima.json (neon design).
