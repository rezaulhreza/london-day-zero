"""Procedural textures: noise, blood, particles, signs, posters. usage: textures.py OUT"""
import sys,os,random,numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter
O=sys.argv[1]; os.makedirs(O,exist_ok=True); rng=np.random.default_rng(7); random.seed(7)
def fbm(n,f0,oc,seed=0,ridge=False):
    r=np.random.default_rng(seed); out=np.zeros((n,n)); amp=1;tot=0
    for o in range(oc):
        f=f0*2**o; g=r.random((f,f,2))*2*np.pi; gv=np.stack([np.cos(g[...,0]),np.sin(g[...,0])],-1); y,x=np.mgrid[0:n,0:n]*f/n; xi,yi=x.astype(int),y.astype(int); xf,yf=x-xi,y-yi; u,v=[t*t*t*(t*(t*6-15)+10) for t in(xf,yf)]
        d=lambda a,b:(gv[(yi+b)%f,(xi+a)%f]*np.stack([xf-a,yf-b],-1)).sum(-1); q=(d(0,0)*(1-u)+d(1,0)*u)*(1-v)+(d(0,1)*(1-u)+d(1,1)*u)*v
        out+=amp*((1-np.abs(q)*3) if ridge else q*1.4); tot+=amp; amp*=.5
    out/=tot; return out if ridge else out*.5+.5
def sv(a,n): Image.fromarray((np.clip(a,0,1)*255).astype('u1')).save(f'{O}/{n}.png')
N=512; a=fbm(N,4,6,1);b=fbm(N,8,5,2);c=fbm(N,32,3,3);d=np.clip((fbm(N,6,3,4,True)-.72)*5,0,1); st=lambda x:(x-x.min())/(x.max()-x.min()); sv(np.stack([st(a),st(b),st(c),d],-1),'noise')
h=fbm(256,8,4,9); gy,gx=np.gradient(h*18); nrm=np.stack([-gx,-gy,np.ones_like(gx)],-1); nrm/=np.linalg.norm(nrm,axis=-1,keepdims=True); sv(nrm*.5+.5,'water_n')
# blood
for k in range(4):
    n=512; im=Image.new('L',(n*2,n*2)); D=ImageDraw.Draw(im); R=random.Random(k+3); c0=n
    for i in range(70):
        ang=R.uniform(0,6.28) if k<2 else R.gauss(.8,.5); r=abs(R.gauss(0,.24))*n*1.5; s=max(3,R.uniform(.03,.22)*n*max(.08,1-r/n)); x,y=c0+np.cos(ang)*r,c0+np.sin(ang)*r; D.ellipse([x-s,y-s*R.uniform(.6,1),x+s,y+s],fill=255)
    for i in range(190):
        ang=R.uniform(0,6.28) if k<2 else R.gauss(.8,.6); r=R.uniform(.25,.93)*n; s=R.uniform(1,9); x,y=c0+np.cos(ang)*r,c0+np.sin(ang)*r; D.ellipse([x-s,y-s,x+s,y+s],fill=255)
    m=np.asarray(im.filter(ImageFilter.GaussianBlur(9)).resize((n,n),Image.LANCZOS)).astype(float)/255; m=np.clip((m+(fbm(n,8,4,20+k)-.5)*.5-.38)*9,0,1); t=.35+.65*fbm(n,6,4,30+k); sv(np.stack([.23*t,.012*t,.010*t,m*.96],-1),f'blood_{k}')
y,x=np.mgrid[0:128,0:128]/63.5-1; r=np.hypot(x,y); soft=np.clip(1-r,0,1)**1.6; one=np.ones_like(soft); sv(np.stack([one,one,one,soft],-1),'soft')
y,x=np.mgrid[0:256,0:256]/127.5-1; r=np.hypot(x,y); sm=np.clip(1.05-r,0,1)**1.2*np.clip(fbm(256,4,5,11)*2.4-.65,0,1); o=np.ones_like(sm); g=.6+.4*fbm(256,5,4,12); sv(np.stack([g,g,g,sm],-1),'smoke')
s=np.zeros((64,64,4));s[...,:3]=1; yy,xx=np.mgrid[0:64,0:64]; s[...,3]=np.clip(1-abs(xx-31.5)/2.2,0,1)*np.clip(1-abs(yy-31.5)/31,0,1); sv(s,'streak')
# grime / leaks decal
g=np.clip(fbm(512,3,5,41)*1.6-.55,0,1)*np.clip(1.1-np.hypot(*(np.mgrid[0:512,0:512]/255.5-1)),0,1); sv(np.stack([g*0+.05,g*0+.045,g*0+.035,g*.85],-1),'grime')
# handprint
im=Image.new('L',(256,256));D=ImageDraw.Draw(im);D.ellipse([84,120,176,222],fill=255)
for x0,y0,x1,y1,w in((92,140,66,52,20),(114,126,104,24,21),(138,124,142,20,21),(160,132,178,40,19),(168,176,222,122,22)): D.line([x0,y0,x1,y1],fill=255,width=w);D.ellipse([x1-w/2,y1-w/2,x1+w/2,y1+w/2],fill=255)
D.rectangle([100,200,122,256],fill=170);D.rectangle([140,205,156,250],fill=150)
m=np.asarray(im.filter(ImageFilter.GaussianBlur(2))).astype(float)/255; m*=np.clip(fbm(256,16,3,51)*2.4-.5,0,1); sv(np.stack([m*0+.2,m*0+.01,m*0+.01,m],-1),'handprint')
F='/System/Library/Fonts/'; 
def font(n,s,i=0):
    for p in(F+n,F+'Supplemental/'+n,F+'Supplemental/Arial Bold.ttf'):
        try: return ImageFont.truetype(p,s,index=i)
        except Exception: pass
GS=lambda s:font('GillSans.ttc',s,1); AR=lambda s:font('Arial.ttf',s); AB=lambda s:font('Arial Bold.ttf',s); GE=lambda s:font('Georgia Bold.ttf',s); RW=lambda s:font('Rockwell.ttc',s,2); HW=lambda s:font('Bradley Hand Bold.ttf',s); MK=lambda s:font('MarkerFelt.ttc',s,0); TY=lambda s:font('AmericanTypewriter.ttc',s,0)
def age(im,seed,amt=.5,tint=(.92,.88,.78)):
    a=np.asarray(im.convert('RGB')).astype(float)/255; h,w=a.shape[:2]; n=max(h,w); q=fbm(256,4,5,seed); q=np.asarray(Image.fromarray((q*255).astype('u1')).resize((w,h),Image.BICUBIC)).astype(float)/255; k=1-amt*np.clip(q*1.7-.55,0,1); y,x=np.mgrid[0:h,0:w]; e=np.minimum.reduce([x,y,w-1-x,h-1-y])/n; k*=np.clip(.62+e*9,0,1)
    return Image.fromarray((np.clip(a*np.array(tint)*k[...,None],0,1)*255).astype('u1'))
def arrow(D,x,y,s,fill,left=False):
    P=[(0,.42),(.62,.42),(.62,.2),(1,.5),(.62,.8),(.62,.58),(0,.58)]; D.polygon([(x+(1-a if left else a)*s,y+b*s) for a,b in P],fill=fill)
def ctext(D,cx,y,t,f,fill,sp=0):
    for ch in '→←':
        if ch in t:
            u=t.replace(ch,'').strip(); w=D.textlength(u,font=f); s=f.size; ctext(D,cx-s*.65,y,u,f,fill); b=D.textbbox((0,0),u,font=f); arrow(D,cx+w/2-s*.25,y+(b[1]+b[3])/2-s*.5,s,fill,ch=='←'); return y
    b=D.textbbox((0,0),t,font=f); D.text((cx-(b[2]-b[0])/2-b[0],y),t,font=f,fill=fill); return y+(b[3]-b[1])
def sign(n,w,h,bg,items,am=.35,border=None):
    im=Image.new('RGB',(w,h),bg);D=ImageDraw.Draw(im)
    if border: D.rectangle([6,6,w-7,h-7],outline=border,width=5)
    for t,f,y,c in items:
        while D.textlength(t,font=f)>w*.88: f=f.font_variant(size=f.size-2)
        if len(items)==1: b=D.textbbox((0,0),t,font=f); y=(h-(b[3]-b[1]))/2-b[1]
        ctext(D,w/2,y,t,f,c)
    age(im,hash(n)%999 if False else sum(map(ord,n)),am,(1,.98,.95)).save(f'{O}/{n}.jpg',quality=88)
CR=(232,222,196);GO=(203,164,84);WH=(240,240,236)
sign('sign_fairway',1024,160,(18,82,52),[('FAIRWAY',RW(112),18,WH)]); sign('sign_pub',1024,160,(24,34,30),[('THE LAMPLIGHTER',GE(88),34,GO)],border=GO)
for i,(n,t,f,b,c) in enumerate([('sign_s0',"DOYLE & SONS  BUTCHERS",GE,(92,22,24),CR),('sign_s1','MARSH LANE CAFE',RW,(40,62,58),CR),('sign_s2','KEBAB  ·  FRIED CHICKEN',AB,(150,24,20),(250,214,60)),('sign_s3','WATERLOO DRY CLEANERS',GS,(26,54,96),WH),('sign_s4','BETTER BET',AB,(14,70,52),WH),('sign_s5','HARGREAVES  OPTICIANS',GE,(28,28,34),WH),('sign_s6','THAMES NEWS & OFF LICENCE',GS,(196,150,30),(24,24,24)),('sign_s7','RIVERSIDE PHARMACY',GS,(236,238,236),(18,120,70)),('sign_s8','ELLIS TAILORING',GE,(44,30,24),GO),('sign_s9','PHONE REPAIR · UNLOCK',AB,(24,24,28),(90,200,230))]): sign(n,1024,150,b,[(t,f(70),36,c)])
sign('sign_station',1024,170,(20,36,92),[('MARSH GATE STATION',GS(96),32,WH)]); sign('sign_platform',1024,150,WH,[('MARSH GATE',GS(92),26,(20,36,92))],.25); sign('sign_wayout',768,140,(24,24,28),[('Way out  →',GS(84),24,(250,210,60))],.2); sign('sign_albany',768,140,(30,30,32),[('ALBANY MANSIONS',GE(66),36,GO)],border=GO); sign('sign_flat',256,256,(40,30,26),[('9',GE(170),24,GO)],.2)
sign('sign_exit',512,170,(10,110,60),[('EXIT',AB(110),24,WH)],.1); sign('sign_quarantine',1024,512,(206,172,30),[('QUARANTINE ZONE',AB(98),40,(20,20,20)),('NO ENTRY BEYOND THIS POINT',AB(54),180,(20,20,20)),('Lethal force is authorised under the',AR(44),290,(20,20,20)),('Civil Contingencies Act',AR(44),344,(20,20,20))]); sign('sign_evac',1024,512,(24,92,54),[('EVACUATION POINT',AB(94),50,WH),('WESTMINSTER BRIDGE   ←',AB(64),200,WH),('Keep left. Stay with your group.',AR(46),330,WH)])
for n,t in(('st_marsh','MARSH LANE  SE1'),('st_bridge','BRIDGE ROAD  SE1'),('st_baylis','BAYLIS STREET  SE1'),('st_york','YORK ROW  SE1')): sign(n,768,160,WH,[(t.split('  ')[0],GS(80),20,(16,16,16)),(t.split('  ')[1],GS(44),104,(170,20,24))],.4,(16,16,16))
def paper(n,w,h,fn,bg=(236,232,220),am=.5): im=Image.new('RGB',(w,h),bg);D=ImageDraw.Draw(im);fn(im,D,w,h);age(im,sum(map(ord,n)),am).save(f'{O}/{n}.jpg',quality=86)
FACES=['inf_f2','inf_m4','inf_f1','inf_m2']
def face(im,x,y,w,h,seed):
    """photocopied portrait rendered from the game's own characters (tests/faces.gd)"""
    p=Image.open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'faces',FACES[seed-1]+'.jpg')).convert('L').resize((w,h)); a=np.asarray(p.filter(ImageFilter.GaussianBlur(.8))).astype(float); a=(a-110)*1.35+118+np.random.default_rng(seed).normal(0,11,(h,w)); im.paste(Image.fromarray(np.clip(a,8,235).astype('u1')).convert('RGB'),(x,y))
for i,(nm,l1,l2) in enumerate([('AISHA RAHMAN, 34','Last seen Waterloo Station, 14th.','Green coat. Diabetic.'),('GEORGE PELL, 58','Went to find his wife at','St Thomas\' Hospital.'),('MAYA OKORO, 29','Separated at the bridge.','Her boys are with us.'),('DANIEL FROST, 26','Paramedic. Never came home.','Dan, Mum is at Aunt Jo\'s.')]):
    def f(im,D,w,h,nm=nm,l1=l1,l2=l2,i=i): ctext(D,w/2,24,'MISSING',AB(92),(170,20,20)); face(im,96,140,320,330,i+1); ctext(D,w/2,496,nm,AB(40),(20,20,20)); ctext(D,w/2,556,l1,AR(28),(20,20,20)); ctext(D,w/2,594,l2,AR(28),(20,20,20)); ctext(D,w/2,652,'PLEASE. ANYTHING.',HW(40),(30,40,110))
    paper(f'poster_missing_{i}',512,720,f)
def gov(im,D,w,h):
    D.rectangle([0,0,w,120],fill=(20,20,22)); D.text((30,34),'HM Emergency Notice',font=AB(44),fill=WH); y=150
    for t,f in(('STAY INDOORS',AB(76)),('',AR(16)),('Infection spreads by bite and by blood.',AR(27)),('Symptoms begin within 6 to 20 hours:',AR(27)),('   fever, tremor, loss of speech.',AR(27)),('',AR(14)),('Do NOT approach the infected.',AB(29)),('Do NOT make noise. They hunt by sound.',AB(29)),('Do NOT travel to hospitals.',AB(29)),('',AR(14)),('Tune to 91.3 FM for evacuation news.',AR(27))): 
        while D.textlength(t,font=f)>w-52: f=f.font_variant(size=f.size-1)
        D.text((30,y),t,font=f,fill=(18,18,18)); y+=int(f.size*1.42)
paper('poster_gov',512,720,gov)
def note(n,lines,col=(28,34,84),f=HW,s=44,w=640,h=512,bg=(238,234,214)):
    def fn(im,D,w,h):
        for y in range(70,h,int(s*1.25)): D.line([20,y+s*.9,w-20,y+s*.9],fill=(190,200,214),width=1)
        for i,l in enumerate(lines):
            q=f(s)
            while D.textlength(l,font=q)>w-64: q=q.font_variant(size=q.size-1)
            D.text((36,60+i*s*1.25),l,font=q,fill=col)
    paper(n,w,h,fn,bg)
note('note_flat',['Sam,','took the car keys and Mum.','Bridge on the 14th. Westminster.','They said LAST ONE.','Wait for the radio. Then RUN.','- E x']); note('note_fridge',['Day 6. No water now.','Mr Pell upstairs won\'t stop','knocking. It is not him','knocking.']); note('note_pub',['HOUSE RULES','1. Lights off after 6','2. No one opens the cellar','3. Check everyone for bites','4. Even me.   Frank'],(20,20,20),MK,46)
note('note_tube',['We are 43 people.','They sealed the gates behind us.','Power went at 02:10.','Something is walking in the','tunnel and it is not staff.'],(40,20,20))
note('note_log',['Night shift, day 11.','Traction fuse pulled 03:40.','It is in the staff room.','Fit it on the platform, west end.','The tunnel gate opens on power.','The noise will wake them.'],(24,30,60)); note('note_roof',['All units on the rooftops:','cover the approach until 05:40.','After that the bridge is the','only way out. The aircraft','will not come back.'],(20,20,20),TY,38)
def scrawl(n,lines,w=1024,h=512,col=(150,12,10),s=130):
    im=Image.new('RGBA',(w,h),(0,0,0,0));D=ImageDraw.Draw(im)
    for i,l in enumerate(lines): 
        x=40+random.randint(-8,20); u=l.replace('→','').strip(); D.text((x,30+i*s*1.1),u,font=MK(s),fill=col+(235,))
        if '→' in l: arrow(D,x+D.textlength(u,font=MK(s))+40,30+i*s*1.1+20,s,col+(235,))
    a=np.asarray(im).astype(float); q=np.asarray(Image.fromarray((fbm(256,12,4,sum(map(ord,n)))*255).astype('u1')).resize((w,h))).astype(float)/255; a[...,3]*=np.clip(q*2.6-.6,0,1); Image.fromarray(a.astype('u1')).save(f'{O}/{n}.png')
scrawl('graf_quiet',['THEY HEAR','EVERYTHING']); scrawl('graf_dead',['DEAD INSIDE','DO NOT OPEN']); scrawl('graf_bridge',['BRIDGE  →','GO AT DAWN'],col=(220,220,214)); scrawl('graf_sorry',['sorry mum'],h=256,col=(30,30,34)); scrawl('graf_god',['GOD SAVE','WHO?'],col=(24,24,28))
# London-style map for the inventory screen, clock dial, station diamond
im=Image.new('RGBA',(512,512),(0,0,0,0));D=ImageDraw.Draw(im);D.polygon([(256,20),(492,256),(256,492),(20,256)],fill=(196,30,34,255));D.polygon([(256,110),(402,256),(256,402),(110,256)],fill=(240,240,236,255));D.rectangle([0,206,512,306],fill=(24,40,104,255));ctext(D,256,222,'UNDERGROUND',GS(66),(240,240,236,255));im.save(f'{O}/emblem.png')
im=Image.new('RGB',(256,256),(6,8,10));D=ImageDraw.Draw(im);
for r,cn in((120,(120,14,16)),(84,(200,200,196)),(52,(120,14,16))): D.ellipse([128-r,128-r,128+r,128+r],fill=cn)
D.rectangle([118,20,138,236],fill=(230,230,226));D.rectangle([20,118,236,138],fill=(230,230,226)); im.save('icon.png')
