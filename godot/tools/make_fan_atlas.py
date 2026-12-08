"""Fantastik taraftar atlasi: fans.jpg'den cikarilan 28 bust -> crowd_atlas.png + crowd_tint.png
(eski atlasla ayni duzen: 12 sutun, 96x144 hucre, 40 anahtar x 3 poz). Beyaz atkilar G kanalinda -> takim rengine boyanir."""
import sys, glob
import numpy as np
from PIL import Image
src, out = sys.argv[1], sys.argv[2]
busts = [Image.open(f).convert("RGBA") for f in sorted(glob.glob(f"{src}/[0-9][0-9].png"))]
PW, PH, IW, IH, COLS = 96, 144, 88, 136, 12
A = Image.new("RGBA", (COLS * PW, 10 * PH), (0, 0, 0, 0))
M = Image.new("RGB", A.size, (0, 0, 0))
for key in range(40):
    b = busts[(key * 11) % len(busts)]
    bb = b.crop(b.getbbox())
    s = (IW - 2) / bb.width
    bi = bb.resize((IW - 2, int(bb.height * s)), Image.LANCZOS)
    a = np.array(bi).astype(np.float32)
    r, g, bl, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    mx, mn = np.maximum(np.maximum(r, g), bl), np.minimum(np.minimum(r, g), bl)
    yy = np.arange(bi.height)[:, None] / bi.height
    white = np.clip((mn - 175) / 50, 0, 1) * np.clip(1 - (mx - mn - 18) / 25, 0, 1) * (yy > 0.42) * (al > 128)
    a[..., :3] = np.where(white[..., None] > 0, a[..., :3] * (1 - white[..., None]) + 255 * white[..., None], a[..., :3])
    bi = Image.fromarray(a.clip(0, 255).astype(np.uint8))
    tm = Image.fromarray((np.dstack([np.zeros_like(white), white, np.zeros_like(white)]) * 255).astype(np.uint8))
    for pose in range(3):
        cell = key * 3 + pose
        cx, cy = (cell % COLS) * PW + (PW - IW) // 2, (cell // COLS) * PH + (PH - IH) // 2
        ox, oy = cx + 1, cy + IH - bi.height
        A.paste(bi, (ox, oy)); M.paste(tm, (ox, oy))
A.save(f"{out}/crowd_atlas.png", optimize=True)
M.save(f"{out}/crowd_tint.png", optimize=True)
print(A.size, len(busts))
