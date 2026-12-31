"""Draws the printed labels of the medicine and ammunition packs into assets/ui."""
from PIL import Image,ImageDraw,ImageFont,ImageFilter
import numpy as np
F=lambda s,w='SemiBold': ImageFont.truetype(f'assets/fonts/BarlowCondensed-{w}.ttf',s)
def out(im,n,seed=1):
    a=np.asarray(im.convert('RGB')).astype(float); h,w=a.shape[:2]; r=np.random.default_rng(seed)
    g=np.asarray(Image.fromarray((r.random((h//32+1,w//32+1))*255).astype('u1')).resize((w,h),3)).astype(float)/255
    a=a*(.80+.22*g[...,None])+r.normal(0,3,(h,w,1)); s=(r.random((h//3+1,w//3+1))>.996).astype('u1')*255
    s=np.asarray(Image.fromarray(s).resize((w,h)).filter(ImageFilter.GaussianBlur(1))).astype(float)/255; a=a*(1-.5*s[...,None])
    Image.fromarray(np.clip(a,0,255).astype('u1')).save(f'assets/ui/lbl_{n}.jpg',quality=90)
def lab(n,bg,rows,band=None,size=(512,256)):
    im=Image.new('RGB',size,bg); d=ImageDraw.Draw(im)
    if band: d.rectangle([0,int(size[1]*band[0]),size[0],int(size[1]*band[1])],fill=band[2])
    for t,s,x,y,c in rows: d.text((x,y),t,font=F(s),fill=c)
    out(im,n,len(n))
W=(238,238,232); K=(24,26,30)
lab('painkillers',W,[('Co-codamol',84,24,14,K),('30 mg / 500 mg tablets',36,26,108,K),('100 tablets. Take with water.',26,26,206,W)],(.72,1,(24,78,140)))
lab('antibiotics',W,[('Doxycycline',74,24,54,K),('100 mg capsules',40,26,136,K),('Finish the course.',28,26,206,W),('PRESCRIPTION ONLY',28,26,10,W)],(.0,.19,(150,30,28)))
lab('ammo_pistol',(150,118,72),[('9 x 19 mm',92,24,20,K),('BALL  45 ROUNDS',46,26,124,K),('LOT 11-24',30,26,206,K)])
lab('ammo_shotgun',(120,26,22),[('12 GAUGE',96,24,16,W),('70 mm BUCKSHOT',46,26,124,W),('10 CARTRIDGES',30,26,206,W)],(.74,.78,(220,190,120)))
lab('battery',(20,20,22),[('LR20',84,220,60,W),('D  1.5 V',52,222,150,W)],None)
im=Image.open('assets/ui/lbl_battery.jpg'); d=ImageDraw.Draw(im); d.rectangle([0,0,150,256],fill=(190,120,50)); im.save('assets/ui/lbl_battery.jpg',quality=90)
