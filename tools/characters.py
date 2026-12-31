"""Builds rigged characters from MakeHuman CC0 data. usage: characters.py RAW OUT"""
import sys,os,json,glob,re,numpy as np
from PIL import Image,ImageFilter
from concurrent.futures import ProcessPoolExecutor
sys.path.insert(0,os.path.dirname(__file__)); from rig import *
RAW,OUT=sys.argv[1:3]; D=RAW+'/mh/makehuman/makehuman/data'; SYS=RAW+'/mh/sys'
def obj(p):
    v=[];vt=[];f=[];g='';fg=[]
    for l in open(p,errors='ignore'):
        t=l.split()
        if not t: continue
        if t[0]=='v': v.append([float(x) for x in t[1:4]])
        elif t[0]=='vt': vt.append([float(x) for x in t[1:3]])
        elif t[0]=='g': g=t[1] if len(t)>1 else ''
        elif t[0]=='f': f.append([[int(x) if x else 1 for x in (a.split('/')+['1'])[:2]] for a in t[1:]]); fg.append(g)
    return np.array(v),np.array(vt) if vt else np.zeros((1,2)),f,fg
def target(p):
    a=np.array([[float(x) for x in l.split()] for l in open(p) if l.strip() and l[0]!='#']).reshape(-1,4); return a[:,0].astype(int),a[:,1:4]
BV,BT,BF,BG=obj(D+'/3dobjs/base.obj'); SK=json.load(open(D+'/rigs/default.mhskel')); MW=json.load(open(D+'/rigs/default_weights.mhw'))['weights']
def mapbone(b):
    s='l' if b.endswith('.L') else 'r'; n=b.split('.')[0]
    if n in('root','pelvis'): return 'pelvis'
    if n in('spine05','spine04'): return 'spine_01'
    if n=='spine03': return 'spine_02'
    if n in('spine02','spine01','breast'): return 'spine_03'
    if n.startswith('neck'): return 'neck_01'
    if n in('clavicle','shoulder01'): return 'clavicle_'+s
    if n.startswith('upperarm'): return 'upperarm_'+s
    if n.startswith('lowerarm'): return 'lowerarm_'+s
    if n=='wrist' or n.startswith('metacarpal'): return 'hand_'+s
    m=re.match(r'finger(\d)-(\d)',n)
    if m:
        f={'1':'thumb','2':'index'}.get(m[1],'fingers'); k=int(m[2]); 
        if f=='thumb': return f'thumb_{"01" if k<=2 else "02"}_{s}'
        return f'{f}_{"01" if k==1 else "02"}_{s}'
    if n.startswith('upperleg'): return 'thigh_'+s
    if n.startswith('lowerleg'): return 'calf_'+s
    if n=='foot': return 'foot_'+s
    if n.startswith('toe'): return 'ball_'+s
    p=b
    while p:
        if p=='jaw': return 'jaw'
        if p=='head': return 'head'
        p=SK['bones'][p]['parent']
    return 'head'
W=np.zeros((len(BV),len(NAMES)))
for b,l in MW.items():
    a=np.array(l); W[a[:,0].astype(int),IDX[mapbone(b)]]+=a[:,1]
W[W.sum(1)==0,IDX['head']]=1; W/=W.sum(1,keepdims=True)
def J(v,b,e): return v[SK['joints'][SK['bones'][b][e]]].mean(0)
def heads_tails(v):
    H={};T={}
    H['pelvis']=J(v,'spine05','head');H['spine_01']=J(v,'spine05','head')*.4+J(v,'spine04','head')*.6;H['spine_02']=J(v,'spine03','head');H['spine_03']=J(v,'spine02','head');H['neck_01']=J(v,'neck01','head');H['head']=J(v,'head','head');T['head']=J(v,'head','tail');H['jaw']=J(v,'jaw','head');T['jaw']=J(v,'jaw','tail')
    H['pelvis']=(J(v,'upperleg01.L','head')+J(v,'upperleg01.R','head'))/2*np.array([1,.5,.5])+H['pelvis']*np.array([0,.5,.5])
    for s,S in SIDES:
        H['clavicle_'+s]=J(v,'clavicle.'+S,'head');H['upperarm_'+s]=J(v,'upperarm01.'+S,'head');H['lowerarm_'+s]=J(v,'lowerarm01.'+S,'head');H['hand_'+s]=J(v,'wrist.'+S,'head')
        for f,n in(('thumb','finger1'),('index','finger2'),('fingers','finger4')):
            H[f'{f}_01_{s}']=J(v,f'{n}-1.{S}','head');k='3' if f=='thumb' else '2';H[f'{f}_02_{s}']=J(v,f'{n}-{k}.{S}','head');T[f'{f}_02_{s}']=J(v,f'{n}-3.{S}','tail')
        H['thigh_'+s]=J(v,'upperleg01.'+S,'head');H['calf_'+s]=J(v,'lowerleg01.'+S,'head');H['foot_'+s]=J(v,'foot.'+S,'head');H['ball_'+s]=J(v,'toe3-1.'+S,'head');T['ball_'+s]=H['ball_'+s]+np.array([0,0,.5])
    c={'pelvis':'spine_01','spine_01':'spine_02','spine_02':'spine_03','spine_03':'neck_01','neck_01':'head'}
    for s,_ in SIDES:
        c.update({'clavicle_'+s:'upperarm_'+s,'upperarm_'+s:'lowerarm_'+s,'lowerarm_'+s:'hand_'+s,'hand_'+s:'fingers_01_'+s,'thigh_'+s:'calf_'+s,'calf_'+s:'foot_'+s,'foot_'+s:'ball_'+s})
        for f in('thumb','index','fingers'): c[f'{f}_01_{s}']=f'{f}_02_{s}'
    for a,b in c.items(): T[a]=H[b]
    return np.array([H[n] for n in NAMES]),np.array([T[n] for n in NAMES])
def rest(h,t):
    R=[]
    for i,n in enumerate(NAMES):
        z=[0,0,1]
        if n[:4] in('foot','ball'): z=[0,1,0]
        R.append(basis(t[i]-h[i],z))
    return np.array(R)
def morph(race,gender,age,muscle='average',weight='average',height=None,extra=()):
    v=BV.copy(); M=D+'/targets/macrodetails'
    def ad(p,w):
        if w and os.path.exists(p): i,d=target(p); v[i]+=d*w
        elif w: print('missing',p)
    for ag,aw in age.items():
        for r,rw in race.items(): ad(f'{M}/{r}-{gender}-{ag}.target',aw*rw)
        ad(f'{M}/universal-{gender}-{ag}-{muscle}muscle-{weight}weight.target',aw)
        if height: ad(f'{M}/height/{gender}-{ag}-{muscle}muscle-{weight}weight-{height[0]}height.target',aw*height[1])
    for p,w in extra: ad(f'{D}/targets/{p}.target',w)
    return v
def mhclo(p):
    refs=[];w=[];o=[];sc={};dele=set();mode=''
    for l in open(p,errors='ignore'):
        t=l.split()
        if not t or t[0][0]=='#': continue
        if t[0] in('x_scale','y_scale','z_scale'): sc[t[0][0]]=(int(t[1]),int(t[2]),float(t[3])); continue
        if t[0]=='verts': mode='v'; continue
        if t[0]=='delete_verts': mode='d'; continue
        if t[0]=='obj_file': of=t[1]; continue
        if mode=='v' and re.match(r'^\d',t[0]):
            if len(t)==1: refs.append([int(t[0])]*3);w.append([1,0,0]);o.append([0,0,0])
            else: refs.append([int(x) for x in t[:3]]);w.append([float(x) for x in t[3:6]]);o.append([float(x) for x in t[6:9]] if len(t)>=9 else [0,0,0])
        elif mode=='d' and re.match(r'^\d',t[0]):
            k=0
            while k<len(t):
                if k+2<len(t) and t[k+1]=='-': dele.update(range(int(t[k]),int(t[k+2])+1));k+=3
                else: dele.add(int(t[k]));k+=1
    return np.array(refs),np.array(w),np.array(o),sc,dele,os.path.join(os.path.dirname(p),of)
def fit(p,v):
    r,w,o,sc,dele,of=mhclo(p); s=np.array([abs(v[sc[a][0]][k]-v[sc[a][1]][k])/sc[a][2] if a in sc else 1 for k,a in enumerate('xyz')])
    pos=(v[r]*w[:,:,None]).sum(1)+o*s; sw=(W[r]*np.abs(w)[:,:,None]).sum(1); sw/=sw.sum(1,keepdims=True)
    _,vt,f,_=obj(of); return pos,sw,vt,f,dele
def tri(pos,sw,vt,faces,off=0):
    key={};P=[];I=[];T=[]
    for f in faces:
        ids=[]
        for a,b in f:
            k=(a-1,b-1)
            if k not in key: key[k]=len(P);P.append(a-1);T.append(b-1)
            ids.append(key[k])
        for k in range(1,len(ids)-1): I.append([ids[0],ids[k],ids[k+1]])
    I=np.array(I);P=np.array(P);T=np.array(T); fn=np.cross(pos[P[I[:,1]]]-pos[P[I[:,0]]],pos[P[I[:,2]]]-pos[P[I[:,0]]])
    n=np.zeros_like(pos); 
    for k in range(3): np.add.at(n,P[I[:,k]],fn)
    uv=vt[T].copy();uv[:,1]=1-uv[:,1]; return pos[P]+norm(n)[P]*off,norm(n)[P],uv,sw[P],I
S=0.1
def tex(p,out,size,fn=None):
    if not os.path.exists(out):
        im=Image.open(p); im=im.convert('RGBA' if out.endswith('png') else 'RGB').resize((size,size),Image.LANCZOS)
        if fn: im=fn(im)
        im.save(out,quality=90)
    return out
def nologo(im):
    """remove the printed logo from the stock shirts: fill a disc around the densest orange cluster"""
    a=np.asarray(im).astype(float).copy(); r,g,b=a[...,0],a[...,1],a[...,2]; W_=a.shape[0]; org=(r>b+40)&(r>120)&(g<r-30); blue=(b>r+40)&(b>90)
    if blue.mean()<.05 or not .0005<org.mean()<.03: return im
    c=np.median(a[blue],0); dens=np.asarray(Image.fromarray((org*255).astype('u1')).filter(ImageFilter.BoxBlur(W_//24))).astype(float); y,x=np.unravel_index(dens.argmax(),dens.shape); yy,xx=np.mgrid[0:W_,0:W_]; rad=np.hypot(yy-y,xx-x)
    pale=(np.abs(r-b)<60)&(r>110)&(g>110)&(rad<W_*.17); R=np.percentile(rad[pale],97)+8 if pale.sum()>50 else W_*.1
    k=np.clip((R-rad)/6,0,1)[...,None]; lum=np.random.default_rng(1).normal(1,.03,(W_,W_,1)); a=a*(1-k)+c*lum*k
    m=(org&(rad>R)); a[m]=c*.55; return Image.fromarray(np.clip(a,0,255).astype('u1'))
def build(c):
    name=c['name']; v=morph(c['race'],c['gender'],c['age'],c.get('muscle','average'),c.get('weight','average'),c.get('height'),c.get('extra',()))
    h,t=heads_tails(v); R=rest(*heads_tails(REFV)); g=GLB(); gy=v[SK['joints']['joint-ground'] if 'joint-ground' in SK['joints'] else [0]].mean(0)[1]; 
    bodyv=sorted({a-1 for f,gg in zip(BF,BG) if gg=='body' for a,_ in f}); gy=v[bodyv][:,1].min()-.12
    hs=(h-[0,gy,0])*S; base=g.skeleton(hs,R); g.j['scenes'][0]['nodes']=[base]
    parts=[];dele=set(); cd=f'{OUT}/tex'; os.makedirs(cd,exist_ok=True)
    def add(kind,pc,dif,nrm=None,alpha=False,size=1024,off=0,cut=False):
        pos,sw,vt,f,dl=fit(pc,v)
        if cut: dele.update(dl)
        b=os.path.basename(dif)[:-4]; d=tex(dif,f'{cd}/{b}.{"png" if alpha else "jpg"}',size,nologo if kind=='cloth' else None); n=tex(nrm,f'{cd}/{os.path.basename(nrm)[:-4]}.jpg',size) if nrm and os.path.exists(nrm) else None
        parts.append((kind,)+tri(pos,sw,vt,f,off)+(d,n,alpha))
    for cl in c['clothes']:
        q=f'{SYS}/clothes/{cl}/{cl}'; add('cloth',q+'.mhclo',glob.glob(f'{SYS}/clothes/{cl}/*diffuse.png')[0],(glob.glob(f'{SYS}/clothes/{cl}/*normal.png')+[None])[0],cut=True)
    sh=c['shoes'];sd=glob.glob(f'{SYS}/clothes/{sh}/*diffuse.png');add('shoes',f'{SYS}/clothes/{sh}/{sh}.mhclo',sd[0],(glob.glob(f'{SYS}/clothes/{sh}/*normal.png')+[None])[0],size=512,cut=True)
    if c.get('hair'): q=c['hair'];add('hair',f'{SYS}/hair/{q}/{q}.mhclo',glob.glob(f'{SYS}/hair/{q}/*.png')[0],alpha=True)
    if not c.get('fp'):
        e=c.get('brow','eyebrow001');add('brow',f'{SYS}/eyebrows/{e}/{e}.mhclo',(glob.glob(f'{SYS}/eyebrows/{e}/*.png')+glob.glob(f'{SYS}/eyebrows/*/*.png'))[0],alpha=True,size=256,off=.01)
        add('eyes',f'{SYS}/eyes/low-poly/low-poly.mhclo',f'{SYS}/eyes/materials/brown_eye.png',size=512)
        add('teeth',f'{SYS}/teeth/teeth_base/teeth_base.mhclo',glob.glob(f'{SYS}/teeth/teeth_base/*.png')[0],size=256)
    keep=[f for f,gg in zip(BF,BG) if gg=='body' and not all((a-1) in dele for a,_ in f)]
    sk=glob.glob(f'{SYS}/skins/{c["skin"]}/*.png')[0]
    parts.insert(0,('skin',)+tri(v,W,BT,keep)+(tex(sk,f'{cd}/{os.path.basename(sk)[:-4]}.jpg',2048),None,False))
    mouth=(hs[IDX['jaw']]*.25+(t[IDX['jaw']]-[0,gy,0])*S*.75); eyes=[(J(v,'eye.'+s,'head')-[0,gy,0])*S for s in 'LR']; hands=[hs[IDX['fingers_01_'+s]] for s in 'lr']
    prims=[];hd=hs[IDX['head']]
    for kind,pos,nr,uv,sw,I,dif,nrm,al in parts:
        pos=(pos-[0,gy,0])*S
        if c.get('fp'):
            # split into arms and body, drop head
            dom=sw.argmax(1); arm=np.isin(dom,[i for i,n in enumerate(NAMES) if re.match('upperarm|lowerarm|hand|thumb|index|finger',n)]); head=np.isin(dom,[IDX['head'],IDX['jaw'],IDX['neck_01']])
            fa=arm[I].all(1); fh=head[I].any(1); sets=[('arms',I[fa]),('body',I[~fa&~fh])]
        else: sets=[('',I)]
        for tag,II in sets:
            if len(II)==0: continue
            u,inv=np.unique(II,return_inverse=True); ii=inv.reshape(-1,3); p=pos[u]
            top=np.argsort(-sw[u],1)[:,:4]; ww=np.take_along_axis(sw[u],top,1); ww[ww<.02]=0; ww/=ww.sum(1,keepdims=True)
            down=p-mouth; dm=np.sqrt(down[:,0]**2*1.4+np.where(down[:,1]<0,down[:,1]*.38,down[:,1]*1.5)**2+(down[:,2]*.7)**2)
            cr=np.clip(1.15-dm/.12,0,1)*(p[:,2]>hd[2]-.02); ce=np.clip(1.25-np.min([np.linalg.norm((p-e)*[1,1.25,.6],axis=1) for e in eyes],0)/.034,0,1); ch=np.clip(1.2-np.min([np.linalg.norm(p-e,axis=1) for e in hands],0)/.2,0,1)
            col=np.stack([cr,ce,ch,np.ones(len(p))],1)
            ti=g.image(dif); m=dict(name=f'{kind}_{tag}' if tag else kind,pbrMetallicRoughness=dict(baseColorTexture=dict(index=ti),metallicFactor=0,roughnessFactor=.75))
            if nrm: m['normalTexture']=dict(index=g.image(nrm))
            if al: m.update(alphaMode='MASK',alphaCutoff=.35,doubleSided=True)
            g.j['materials'].append(m)
            pr=dict(attributes=dict(POSITION=g.acc(p,'VEC3',target=34962,mm=True),NORMAL=g.acc(nr[u],'VEC3',target=34962),TEXCOORD_0=g.acc(uv[u],'VEC2',target=34962),COLOR_0=g.acc((col*255).astype('u1'),'VEC4',5121,34962,normalized=True),JOINTS_0=g.acc(top,'VEC4',5121,34962),WEIGHTS_0=g.acc(ww,'VEC4',target=34962)),indices=g.acc(ii.reshape(-1),'SCALAR',5125,34963),material=len(g.j['materials'])-1)
            prims.append((tag,pr))
    for tag in sorted({x[0] for x in prims}):
        g.j['meshes'].append(dict(name=tag or 'mesh',primitives=[p for tg,p in prims if tg==tag])); g.j['nodes'].append(dict(name=tag or 'mesh',mesh=len(g.j['meshes'])-1,skin=0)); g.j['scenes'][0]['nodes'].append(len(g.j['nodes'])-1)
    g.save(f'{OUT}/{name}.glb'); return name,sum(g.j['accessors'][p['indices']]['count']//3 for _,p in prims),round(float((v[bodyv][:,1].max()-gy)*S),2),float(hs[0][1])
Y={'young':1};MA={'young':.5,'old':.5};OL={'old':1};C={'caucasian':1};A={'african':1};AS={'asian':1};SA={'caucasian':.55,'african':.25,'asian':.2}
GAUNT=[]
CAST=[
 dict(name='inf_m1',race=C,gender='male',age=MA,clothes=['male_casualsuit03'],shoes='shoes01',hair='short02',skin='middleage_caucasian_male',weight='min'),
 dict(name='inf_m2',race=A,gender='male',age=Y,clothes=['male_casualsuit02'],shoes='shoes05',hair=None,skin='young_african_male',height=('max',.12)),
 dict(name='inf_m3',race=AS,gender='male',age=Y,clothes=['male_elegantsuit01'],shoes='shoes03',hair='short04',skin='young_asian_male',weight='min'),
 dict(name='inf_m4',race=C,gender='male',age=OL,clothes=['male_worksuit01'],shoes='shoes04',hair=None,skin='old_caucasian_male',weight='min'),
 dict(name='inf_m5',race=C,gender='male',age=Y,clothes=['male_casualsuit06'],shoes='shoes06',hair='short03',skin='young_caucasian_male2',weight='max',height=('max',.1)),
 dict(name='inf_f1',race=C,gender='female',age=Y,clothes=['female_casualsuit01'],shoes='shoes06',hair='long01',skin='young_caucasian_female',weight='min'),
 dict(name='inf_f2',race=A,gender='female',age=MA,clothes=['female_elegantsuit01'],shoes='shoes04',hair='afro01',skin='middleage_african_female'),
 dict(name='inf_f3',race=AS,gender='female',age=Y,clothes=['female_casualsuit01'],shoes='shoes05',hair='bob01',skin='young_asian_female',weight='min',height=('min',.1)),
 dict(name='inf_f4',race=C,gender='female',age=OL,clothes=['female_elegantsuit01'],shoes='shoes01',hair='bob02',skin='old_caucasian_female'),
 dict(name='nia',race=A,gender='female',age=Y,clothes=['male_casualsuit05'],shoes='shoes02',hair='braid01',skin='young_african_female'),
 dict(name='frank',race=C,gender='male',age={'young':.3,'old':.7},clothes=['male_casualsuit01'],shoes='shoes01',hair='short01',skin='old_caucasian_male',weight='max'),
 dict(name='priya',race=SA,gender='female',age=Y,clothes=['female_casualsuit01'],shoes='shoes05',hair='ponytail01',skin='middleage_asian_female'),
 dict(name='tom',race=C,gender='male',age=Y,clothes=['male_casualsuit05'],shoes='shoes06',hair='short03',skin='young_caucasian_male',weight='min',height=('min',.08)),
 dict(name='soldier',race=C,gender='male',age=Y,clothes=['male_casualsuit01'],shoes='shoes03',hair='short04',skin='young_caucasian_male2',muscle='max'),
 dict(name='player',race=C,gender='male',age=Y,clothes=['male_casualsuit05'],shoes='shoes04',skin='young_caucasian_male',fp=True),
]
REFV=morph(C,'male',Y)
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True); h,t=heads_tails(REFV); gy=REFV[[a-1 for f,gg in zip(BF,BG) if gg=='body' for a,_ in f]][:,1].min()-.12
    np.savez(OUT+'/../../tools/ref_rig.npz',h=(h-[0,gy,0])*S,t=(t-[0,gy,0])*S,R=rest(h,t))
    import multiprocessing as mp
    with ProcessPoolExecutor(5,mp_context=mp.get_context('fork')) as ex:
        for r in ex.map(build,CAST): print(*r)
