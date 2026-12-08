"""Tum animasyonlara yuz alani (face_a, atlas pikseli, ortanca) yazar.
Oyun her animasyonu bununla olcekler: farkli cekimlerde (yakin/uzak kamera) karakter hep ayni boyda gorunur."""
import json, glob, os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from face import face
for p in sorted(glob.glob("assets/anim/*/*/anim.json")):
    m = json.load(open(p))
    at = np.array(Image.open(os.path.join(os.path.dirname(p), "atlas.png")))
    fr = m["frames"]
    areas = []
    for k in range(0, len(fr), max(1, len(fr) // 10)):
        f = fr[k]
        fa = face(at[f[1]:f[1] + f[3], f[0]:f[0] + f[2]])
        if fa:
            areas.append(fa[2])
    if areas:
        m["face_a"] = float(np.median(areas))
        json.dump(m, open(p, "w"))
    print(p, m.get("face_a"))
