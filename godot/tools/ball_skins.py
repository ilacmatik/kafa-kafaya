"""ball.png'nin beyaz panellerini renklendirip carsi toplarini uretir (cizgi ve koyu paneller korunur)."""
import cv2, numpy as np
b = cv2.imread('assets/ball.png', -1)
c = b[..., :3].astype(np.float32); mx, mn = c.max(2), c.min(2)
w = np.clip((mn - 90) / 90, 0, 1)[..., None]                      # acik panel maskesi
SK = {'red': ((60, 60, 235), (30, 25, 60)), 'blue': ((245, 150, 50), (80, 35, 20)), 'green': ((95, 205, 70), (40, 60, 20)),
      'gold': ((90, 235, 275), (10, 95, 185)), 'night': ((150, 70, 95), (255, 225, 140))}
lum = (c.mean(2) / 255)[..., None]
for k, (light, dark) in SK.items():
    a = np.float32(light) * lum * 1.08
    d = np.clip(c * 0.35 + np.float32(dark) * (0.45 + lum), 0, 255)
    o = b.copy(); o[..., :3] = np.clip(a * w + d * (1 - w), 0, 255); cv2.imwrite(f'assets/skin_{k}.png', o)
