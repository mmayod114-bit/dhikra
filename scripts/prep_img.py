import sys, glob, os
import numpy as np
from PIL import Image
src, dst = sys.argv[1], sys.argv[2]
os.makedirs(dst, exist_ok=True)
for f in sorted(glob.glob(src + "/*.png")):
    im = Image.open(f).convert("RGBA")
    a = np.array(im).astype(np.float32)
    r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    # magenta glass -> warm amber glow
    m = (r > 140) & (b > 120) & (g < 0.75 * np.minimum(r, b))
    a[..., 0][m] = 255
    a[..., 1][m] = 185
    a[..., 2][m] = 90
    box = Image.fromarray(a.astype(np.uint8))
    bb = box.getchannel("A").point(lambda v: 255 if v > 20 else 0).getbbox()
    if bb is None:
        continue
    box = box.crop(bb)
    s = 0.82 * 512 / max(box.size)
    box = box.resize((max(1, int(box.width * s)), max(1, int(box.height * s))), Image.LANCZOS)
    bg = Image.new("RGBA", (512, 512), (128, 128, 128, 255))
    bg.alpha_composite(box, ((512 - box.width) // 2, (512 - box.height) // 2))
    name = os.path.basename(f)
    bg.convert("RGB").save(os.path.join(dst, name))
    print("prep", name)
