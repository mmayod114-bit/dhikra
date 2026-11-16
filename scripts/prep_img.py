import sys, glob, os, re
import numpy as np
from PIL import Image
src, dst = sys.argv[1], sys.argv[2]
os.makedirs(dst, exist_ok=True)
for f in sorted(glob.glob(src + "/**/*.png", recursive=True)):
    im = Image.open(f).convert("RGBA")
    a = np.array(im).astype(np.float32)
    r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    # magenta glass -> warm amber glow
    m = (r > 140) & (b > 120) & (g < 0.75 * np.minimum(r, b))
    a[..., 0][m] = 255
    a[..., 1][m] = 185
    a[..., 2][m] = 90
    try:
        from scipy import ndimage
        msk = al > 20
        lab, nl = ndimage.label(ndimage.binary_dilation(msk, iterations=8))
        if nl > 1:
            sizes = ndimage.sum(msk, lab, range(1, nl + 1))
            keep = lab == (1 + int(np.argmax(sizes)))
            a[..., 3][~keep] = 0
    except Exception as e:
        print("no split", e)
    box = Image.fromarray(a.astype(np.uint8))
    bb = box.getchannel("A").point(lambda v: 255 if v > 20 else 0).getbbox()
    if bb is None:
        continue
    box = box.crop(bb)
    s = 0.82 * 512 / max(box.size)
    box = box.resize((max(1, int(box.width * s)), max(1, int(box.height * s))), Image.LANCZOS)
    bg = Image.new("RGBA", (512, 512), (128, 128, 128, 255))
    bg.alpha_composite(box, ((512 - box.width) // 2, (512 - box.height) // 2))
    mm = re.match(r"\d+", os.path.basename(f))
    if not mm:
        continue
    name = mm.group() + ".png"
    bg.convert("RGB").save(os.path.join(dst, name))
    print("prep", name)
