"""Writes CREDITS.md from the Sketchfab licence records of the models that the game really uses.
usage: credits.py"""
import json,sys,re,os,glob
D=json.load(open('tools/licences.json')); L=D['cc_by_4.0']; src=open('tools/process_assets.py').read()+open('tools/weapons.py').read()
have={f[:-6] for f in os.listdir('blender') if f.endswith('.blend')}|{f[:-6] for f in os.listdir('blender/weapons') if f.endswith('.blend')}
used=[k for k in L if k in have or re.search(r"['\"/]%s['\"./]"%re.escape(k),src)]
ph=D['polyhaven_cc0']
tx=sorted({re.sub(r'_[dnr]\..*','',f) for f in os.listdir('assets/tex')})
o=['# Credits and licences','','The code in this repository is under the MIT licence (see `LICENSE`). The assets keep their own licences, listed here.','','## 3D models: CC BY 4.0','','Source: Sketchfab. Each model was changed for this game: scaled, cleaned, split, re-textured or reduced.','','| Model | Author | Source |','|---|---|---|']
for k in used: o.append(f"| {L[k]['title'].replace('|','/')} | {L[k]['author'].replace('|','/')} | {L[k]['url']} |")
o+=['','## 3D models: CC0','','Source: [Poly Haven](https://polyhaven.com). Models: '+', '.join(f'`{m}`' for m in ph if m not in used)+'.','','## Surface textures: CC0','','Source: [Poly Haven](https://polyhaven.com). Textures: '+', '.join(f'`{m}`' for m in tx)+'.','',
'## Characters and animation','','- Bodies, clothes, hair and skins: [MakeHuman](http://www.makehumancommunity.org) core assets, CC0.','- Animation clips: Quaternius, [Universal Animation Library 1 and 2](https://quaternius.com), CC0.','- Infected walk and run motion: [100STYLE](https://zenodo.org/records/8127870) by Ian Mason, Sebastian Starke and Taku Komura, CC BY 4.0. Retargeted and edited.','',
'## Sound','','- Recorded effects and ambience: packs from [OpenGameArt](https://opengameart.org), CC0 (zombie voices, creature voices, impacts, footsteps, doors, glass, guns, rain, wind, wood and metal).','- Siren, helicopter, bells, heartbeat, thunder, crowd, radio noise and the full score: made for this game by `tools/sounds.py`.','- Voices: made with [Kokoro TTS](https://huggingface.co/hexgrad/Kokoro-82M), Apache 2.0. The script is in `tools/voices.py`.','',
'## Fonts','','- Barlow Condensed by The Barlow Project Authors, SIL Open Font License 1.1 (`assets/fonts/OFL.txt`).','',
'## Engine and tools','','- [Godot Engine](https://godotengine.org), MIT.','- [Blender](https://www.blender.org) as the `bpy` module, for asset processing.','',
'London place names are used for the setting only. This game has no connection with any real organisation, company or public body.','']
open('CREDITS.md','w').write('\n'.join(o)); print(len(used),'of',len(L),'cc-by;',len(ph),'ph models;',[k for k in L if k not in used]); print({L[k]['license'] for k in used}); print([m for m in ph if not re.search(r'_\d\d$',m)])
