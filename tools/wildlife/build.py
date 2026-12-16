"""python -B tools/wildlife/build.py mouse bear"""
from pathlib import Path
import sys
from mesh import Sculpt
from glb import pack
from beetle import carapace
from mammals import sculpt, BREEDS


ROOT = Path(__file__).resolve().parents[2]
for kind in sys.argv[1:] or [*BREEDS, 'beetle']:
    for detail in ('battle','gallery','raw'):
        model = Sculpt(kind,detail)
        carapace(model) if kind == 'beetle' else sculpt(model)
        target = ROOT / 'build/legacy-wildlife' / detail
        target.mkdir(parents=True, exist_ok=True)
        if detail == 'raw':
            target = ROOT / 'tools/wildlife/raw'
            model.parts.pop('cargo')
        pack(model, target / (kind+'.glb'), detail)
