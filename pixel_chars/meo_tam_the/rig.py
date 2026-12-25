"""Read cat_chibi joint positions from the local NB3 rig without writing its library."""
import json
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / '.agents/skills/nb3-pixel-character-craft/tools'))
import build_quad_mannequins as rig

class Pose:
    def __init__(self, *_):
        self.parts = {}

    def draw_ellipsoid(self, center, rx, ry, rz, yaw, part, color, **kwargs):
        self.parts[part] = center

    def draw_capsule(self, start, end, ra, rb, yaw, part, color, **kwargs):
        self.parts.setdefault(part, [start]).append(end)

    def finalize_pixel_art(self, *_):
        return {k[4:]:self.parts[v] for k,v in vars(rig).items()
                if k.startswith('PID_') and v in self.parts}

rig.QuadPixelZCanvas = Pose
cat = rig.SPECIES_PRESETS['cat_chibi']
print(json.dumps({kind:{direction:[rig.build_quad_frame(cat, kind, i, code, yaw)
                                   for i in range(8)]
                        for code,direction,yaw in rig.DIRS_8}
                  for kind in sys.argv[1:]}))
