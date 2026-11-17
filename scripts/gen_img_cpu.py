import os, sys
import numpy as np
import torch
from PIL import Image
from scipy import ndimage
from diffusers import AutoPipelineForText2Image

SUFFIX = ", single object, centered, isolated on a plain light grey background, product photo, photorealistic game asset, detailed materials, soft studio lighting, no people, no animals, no text"
os.makedirs("gen", exist_ok=True)
os.makedirs("prep2", exist_ok=True)
pipe = AutoPipelineForText2Image.from_pretrained("stabilityai/sd-turbo", torch_dtype=torch.float32)
pipe.set_progress_bar_config(disable=True)
lines = [l.strip() for l in open("scripts/items.txt", encoding="utf-8") if "|" in l]
for ln in lines:
    name, prompt = ln.split("|", 1)
    dst = "prep2/%s.png" % name
    if os.path.exists("godot_game/models_custom/g_%s.glb" % name) or os.path.exists(dst):
        continue
    try:
        img = pipe(prompt + SUFFIX, num_inference_steps=4, guidance_scale=0.0, height=512, width=512,
                   generator=torch.Generator().manual_seed(7)).images[0]
        img.save("gen/%s.png" % name)
        a = np.array(img.convert("RGB")).astype(np.float32)
        border = np.concatenate([a[0], a[-1], a[:, 0], a[:, -1]])
        bg = np.median(border, axis=0)
        dist = np.sqrt(((a - bg) ** 2).sum(-1))
        msk = dist > 32
        msk = ndimage.binary_opening(msk, iterations=2)
        msk = ndimage.binary_fill_holes(msk)
        lab, nl = ndimage.label(msk)
        if nl == 0:
            print("empty", name)
            continue
        sizes = ndimage.sum(msk, lab, range(1, nl + 1))
        keep = lab == (1 + int(np.argmax(sizes)))
        ys, xs = np.where(keep)
        crop = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1].copy()
        km = keep[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        crop[~km] = 128
        im = Image.fromarray(crop.astype(np.uint8))
        s = 0.82 * 512 / max(im.size)
        im = im.resize((max(1, int(im.width * s)), max(1, int(im.height * s))), Image.LANCZOS)
        canvas = Image.new("RGB", (512, 512), (128, 128, 128))
        canvas.paste(im, ((512 - im.width) // 2, (512 - im.height) // 2))
        canvas.save(dst)
        print("img ok", name)
    except Exception as e:
        print("img fail", name, str(e)[:150])
