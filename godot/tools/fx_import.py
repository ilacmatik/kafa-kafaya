"""key_extract.py ile /tmp/fx altina ayrilan parcalardan oyun ici guc/arayuz gorsellerini uretir (fx_import.py)."""
from PIL import Image
import numpy as np, cv2, os
A='assets/'
def load(p): 
    im=Image.open(p).convert('RGBA'); return im
def save(im,name,mx):
    im=im.crop(im.getbbox()); k=min(1.0,mx/max(im.size))
    im.resize((round(im.width*k),round(im.height*k)),Image.LANCZOS).save(A+name)
F='/tmp/fx/'
for src,name,mx in [('fx_area/00','x_bolt',512),('fx_area/01','x_tornado',420),('fx_area/02','x_smoke',420),('fx_area/03','x_quake',640),
    ('fx_arrow/00','x_arrow',640),('fx_bursts/02','x_blast',420),('fx_ice_block/01','x_iceblock',420),('fx_ice_block/02','x_birds',320),
    ('fx_slashes/00','x_slash_fire',420),('fx_slashes/01','x_slash_wind',420),('fx_slashes/02','x_ice',560),('ui_kit/02','ui_parch',900)]:
    save(load(F+src+'.png'),name+'.png',mx)
# yildiz patlamasi ve halka ayni parcada: ikiye bol
b=load(F+'fx_bursts/00.png'); w=b.width
save(b.crop((0,0,int(w*.535),b.height)),'x_star.png',420); save(b.crop((int(w*.545),0,w,b.height)),'x_ringburst.png',420)
# ruh kapisi: iki yandaki koyu direkleri at, sadece isikli kisim
g=load(F+'fx_shield_stars/00.png'); W,H=g.size
a=np.array(g); rgb=a[...,:3].astype(int)
print('portal',g.size)
g2=g.crop((int(W*.17),int(H*.02),int(W*.80),int(H*.98))); save(g2,'x_spirit.png',512)
# simgeler: ust/alt ikiye bol
for i,(u,d) in enumerate([('fire','spirit'),('ice','shadow'),('bolt','wind'),('quake',None)]):
    p=load(F+f'power_icons/{i:02d}.png'); h=p.height
    save(p.crop((0,0,p.width,h//2)),f'pw_{u}.png',256)
    if d: save(p.crop((0,h//2,p.width,h)),f'pw_{d}.png',256)
save(load(F+'power_icon_spirit/00.png'),'pw_arrow.png',256)
# ruh oku topu: golge topunun mor tonu yesile cevrilir (kaynak top yesil zeminde bozuluyordu)
s=np.array(Image.open(A+'ball_shadow.png').convert('RGBA'))
hsv=cv2.cvtColor(s[...,:3],cv2.COLOR_RGB2HSV); hsv[...,0]=62; hsv[...,2]=np.clip(hsv[...,2].astype(int)*3//2+12,0,255)
s[...,:3]=cv2.cvtColor(hsv,cv2.COLOR_HSV2RGB); Image.fromarray(s).save(A+'ball_arrow.png')
for s,d in [('pen_bg','pen_bg'),('bg_market','bg_market'),('bg_village','bg_village')]:
    Image.open(f'art_src/{s}.jpg').convert('RGB').resize((1920,1072),Image.LANCZOS).save(A+d+'.jpg',quality=88)
