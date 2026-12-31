"""Removes the brand graphics from the cricket bat texture and gives the wood the pale tone of willow."""
from PIL import Image,ImageFilter
import numpy as np
D='assets/weapons/cricket_bat/'
for n in (0,1,2):
    im=Image.open(f'{D}Image_{n}.png').convert('RGB'); a=np.asarray(im).astype(float).copy()
    x0,x1,y0,y1=104,408,335,830; src=a[104:334,x0:x1]; fill=np.concatenate([src[::-1],src,src[::-1]])[:y1-y0]
    m=np.zeros(a.shape[:2]); m[y0+8:y1-4,x0+8:x1-8]=1; m=np.asarray(Image.fromarray((m*255).astype('u1')).filter(ImageFilter.GaussianBlur(5))).astype(float)/255
    b=a.copy(); b[y0:y1,x0:x1]=fill; a=a*(1-m[...,None])+b*m[...,None]
    if n==0:
        w=(a[...,0]>a[...,2]*1.6)&(a[...,0]>90); l=a.mean(2,keepdims=True)/255
        g=np.random.default_rng(3).normal(0,1,(64,64)); g=np.asarray(Image.fromarray((np.clip(g*40+128,0,255)).astype('u1')).resize((1024,1024),3)).astype(float)/255
        t=np.array([222,190,142.])*(l*1.15+.38)*(.80+.34*g[...,None]); a[w]=np.clip(t,0,255)[w]
    Image.fromarray(np.clip(a,0,255).astype('u1')).save(f'{D}Image_{n}.png')
