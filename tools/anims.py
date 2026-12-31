"""Retargets mocap + library clips onto the shared rig and authors crawl/attack clips. usage: anims.py RAW OUT"""
import sys,os,json,glob,struct,numpy as np
sys.path.insert(0,os.path.dirname(__file__)); from rig import *
RAW,OUT=sys.argv[1:3]; Z=np.load(os.path.dirname(__file__)+'/ref_rig.npz'); H0,T0,R0=Z['h'],Z['t'],Z['R']; DIR0=norm(T0-H0); FPS=30; HIP=H0[0]
CL={}; SPEED={}
ALIGN=[n for n in NAMES if n.split('_')[0] in('upperarm','lowerarm','hand','thigh','calf','thumb','index','fingers')]
def blur(a,s):
    r=int(s*4)+1; k=np.exp(-.5*(np.arange(-r,r+1)/s)**2); k/=k.sum(); p=np.pad(a,((r,r),(0,0)),mode='edge'); return np.stack([np.convolve(p[:,i],k,'valid') for i in range(a.shape[1])],1)
def fk(G,pel):
    """G: T,J,3,3 world rotations; returns world joint heads"""
    T=len(G); P=np.zeros((T,len(NAMES),3)); P[:,0]=pel
    for i,p in enumerate(PAR):
        if p>=0: P[:,i]=P[:,p]+np.einsum('tij,j->ti',G[:,p],R0[p].T@(H0[i]-H0[p]))
    return P
def store(name,G,pel,loop=True,speed=None,ground=True):
    if ground:
        P=fk(G,pel); low=np.minimum(P[:,IDX['ball_l'],1],P[:,IDX['ball_r'],1]); pel=pel.copy(); pel[:,1]+=H0[IDX['ball_l'],1]-np.percentile(low,20 if loop else 50)
    CL[name]=(G,pel,loop); SPEED[name]=[round(float(x),3) for x in (speed if speed is not None else [0])]
def retarget(Gs,G0,dirs0,smap):
    """Gs: T,Js,3,3 source world; G0 source rest world; dirs0 rest dir per src joint"""
    G=np.zeros((len(Gs),len(NAMES),3,3)); last={}
    for i,n in enumerate(NAMES):
        s=smap.get(n)
        if s is None: # inherit parent's delta
            G[:,i]=np.einsum('tij,jk->tik',G[:,PAR[i]],R0[PAR[i]].T@R0[i]); continue
        A=arc(DIR0[i],dirs0[s]) if n in ALIGN else np.eye(3)
        G[:,i]=np.einsum('tij,jk->tik',Gs[:,s],G0[s].T@A@R0[i])
    return G
def loopfix(G,pel,n):
    """crossfade: clip has L+n frames, blend tail into head so it loops"""
    L=len(G)-n; q=m2q(G); a=np.linspace(0,1,n+1)[1:-1] if n>1 else [.5]; out=q[:L].copy(); po=pel[:L].copy()
    for k in range(n):
        w=(k+.5)/n; b=q[L+k]; c=q[k]; s=np.sign((b*c).sum(-1,keepdims=True)); m=b*(1-w)+c*s*w; out[k]=m/np.linalg.norm(m,axis=-1,keepdims=True); po[k]=pel[L+k]*(1-w)+pel[k]*w
    return q2m(out),po
# ---------- 100STYLE ----------
def bvh(p):
    L=open(p).read().split('\n'); nm=[];par=[];off=[];st=[];cur=-1;end=False;i=0
    while not L[i].startswith('MOTION'):
        t=L[i].split()
        if t and t[0] in('ROOT','JOINT'): nm.append(t[1]);par.append(cur);off.append(None);cur=len(nm)-1;st.append(cur)
        elif t and t[0]=='End': end=True;st.append(-2)
        elif t and t[0]=='OFFSET' and off[cur] is None: off[cur]=[float(x) for x in t[1:]]
        elif t and t[0]=='}':
            x=st.pop(); 
            if x!=-2: cur=par[x]
        i+=1
    M=np.array([l.split() for l in L[i+3:] if l.strip()],float)[::2]; off=np.array(off); T=len(M); a=np.radians(M[:,3:].reshape(T,-1,3)); 
    def R(ax,t):
        c,s=np.cos(t),np.sin(t);o=np.zeros(t.shape+(3,3)); j,k=[(1,2),(2,0),(0,1)][ax]; o[...,ax,ax]=1;o[...,j,j]=c;o[...,k,k]=c;o[...,j,k]=-s;o[...,k,j]=s; return o
    lr=R(1,a[...,0])@R(0,a[...,1])@R(2,a[...,2]); G=np.zeros_like(lr); P=np.zeros((T,len(nm),3))
    for j,p_ in enumerate(par):
        G[:,j]=lr[:,j] if p_<0 else G[:,p_]@lr[:,j]; P[:,j]=M[:,:3] if p_<0 else P[:,p_]+np.einsum('tij,j->ti',G[:,p_],off[j])
    return nm,par,off,G,P/100
SM={'pelvis':'Hips','spine_01':'Chest','spine_02':'Chest2','spine_03':'Chest4','neck_01':'Neck','head':'Head'}
for s,S in(('l','Left'),('r','Right')): SM.update({'clavicle_'+s:S+'Collar','upperarm_'+s:S+'Shoulder','lowerarm_'+s:S+'Elbow','hand_'+s:S+'Wrist','thigh_'+s:S+'Hip','calf_'+s:S+'Knee','foot_'+s:S+'Ankle','ball_'+s:S+'Toe'})
def style(file,names,sec,moving=True,lo=2.5,hi=6.5):
    nm,par,off,G,P=bvh(f'{RAW}/style/{file}.bvh'); T=len(G); ch={}
    for j,p in enumerate(par): ch.setdefault(p,j)
    d=np.array([off[ch[j]] if j in ch else [0,-.2,1] if 'Toe' in nm[j] else off[j] for j in range(len(nm))]); sm={k:nm.index(v) for k,v in SM.items() if v in nm}
    ys=blur(P[:,0][:,[0,2]],8.0); fw=G[:,0][:,:,2]; fwd=norm(blur(np.stack([fw[:,0],fw[:,2]],1),14)); yaw=np.unwrap(np.arctan2(fwd[:,0],fwd[:,1]))
    if moving:
        vel=np.gradient(ys,axis=0)*FPS; sp=np.linalg.norm(vel,axis=1)
    else: sp=np.zeros(T)
    c,s_=np.cos(-yaw),np.sin(-yaw); Y=np.zeros((T,3,3));Y[:,1,1]=1;Y[:,0,0]=c;Y[:,0,2]=s_;Y[:,2,0]=-s_;Y[:,2,2]=c
    rel=P-np.stack([ys[:,0],np.zeros(T),ys[:,1]],1)[:,None]; rel=np.einsum('tij,tkj->tki',Y,rel); Gn=np.einsum('tij,tkjl->tkil',Y,G)
    F=np.concatenate([rel.reshape(T,-1),np.gradient(rel,axis=0).reshape(T,-1)*6],1).astype('f4'); cand=[]
    lw,rw,ls=[P[:,nm.index(q)] for q in('LeftWrist','RightWrist','LeftShoulder')]
    tp=((np.linalg.norm(lw-rw,axis=1)>1.15)&(np.abs(lw[:,1]-ls[:,1])<.3)&(np.abs(rw[:,1]-ls[:,1])<.3)); bad=np.concatenate([[0],np.cumsum(tp)]); still=np.abs(np.gradient(rel,axis=0)).mean((1,2)); 
    B=10; vmed=np.median(sp[sp>.15]) if moving else 0
    for L in range(int(lo*FPS),int(hi*FPS),4):
        n=T-L-B-30; e=((F[30:30+n]-F[30+L:30+L+n])**2).mean(1)+np.where(bad[30+L+B:30+L+B+n]-bad[30:30+n]>0,99,0)
        if moving:
            turn=np.abs(yaw[30+L:30+L+n]-yaw[30:30+n]); cs=np.concatenate([[0],np.cumsum(sp)]); av=(cs[30+L:30+L+n]-cs[30:30+n])/L; e=e+np.where(turn>.35,9,turn*.004)+np.where(av<vmed*.75,9,0)
        for i in np.argsort(e)[:6]: cand.append((e[i]*(1-.04*L/FPS),i+30,L))
    cand.sort(); used=[]; scale=HIP[1]/np.median(P[:,0,1])
    for name in names:
        for e,i,L in cand:
            if all(i+L<u or i>u+l for u,l in used): break
        used.append((i,L)); g=Gn[i:i+L+B]; g=retarget(g,np.repeat(np.eye(3)[None],len(nm),0),d,sm); pel=rel[i:i+L+B,0]*scale; pel=pel+HIP-[0,np.median(P[:,0,1])*scale,0]; g,pel=loopfix(g,pel,B)
        v=sp[i:i+L]*scale; store(name,g,pel,True,v if moving else None); print(f'{name}: {L/FPS:.1f}s err {e:.4f} speed {v.mean():.2f}')
# ---------- Quaternius ----------
def glbload(p):
    b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); bn=b[28+n:]
    def acc(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; k={'SCALAR':1,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); return np.frombuffer(bn,'<f4',a['count']*k,o).reshape(-1,k).astype(float)
    return j,acc
def ual(p,want,ren):
    j,acc=glbload(p); N=j['nodes']; par={c:i for i,n in enumerate(N) for c in n.get('children',[])}; order=[]
    def walk(i): order.append(i); [walk(c) for c in N[i].get('children',[])]
    for r in j['scenes'][0]['nodes']: walk(r)
    sk=j['skins'][0]; ib=acc(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1); B={jt:np.linalg.inv(m) for jt,m in zip(sk['joints'],ib)}; id={n.get('name'):i for i,n in enumerate(N)}
    G0=np.repeat(np.eye(3)[None],len(N),0); 
    for k,m in B.items(): u=m[:3,:3]; G0[k]=u/np.linalg.norm(u,axis=0,keepdims=True)
    d=np.zeros((len(N),3))
    for k in B:
        c=[x for x in N[k].get('children',[]) if x in B]; pick=[x for x in c if 'middle' in N[x]['name'] or 'fore' in N[x]['name']] or c; d[k]=B[pick[0]][:3,3]-B[k][:3,3] if pick else G0[k][:,1]
    sm={k:id[v] for k,v in ren.items() if v in id}
    for a in j['animations']:
        if a['name'] not in want: continue
        name,loop=want[a['name']]; tr={}
        dur=max(j['accessors'][s['input']]['max'][0] for s in a['samplers']); T=max(2,int(round(dur*FPS))+(0 if loop else 1)); ts=np.arange(T)/FPS
        for c in a['channels']:
            s=a['samplers'][c['sampler']]; t=acc(s['input'])[:,0]; v=acc(s['output']); k=c['target']['path']
            if s.get('interpolation')=='CUBICSPLINE': v=v.reshape(len(t),3,-1)[:,1]
            if k=='rotation':
                for q in range(1,len(v)):
                    if (v[q]*v[q-1]).sum()<0: v[q]*=-1
            tr[(c['target']['node'],k)]=np.stack([np.interp(ts,t,v[:,q]) for q in range(v.shape[1])],1)
        Gw=np.zeros((T,len(N),3,3)); Pw=np.zeros((T,len(N),3))
        for i in order:
            r=tr.get((i,'rotation'),np.tile(N[i].get('rotation',[0,0,0,1]),(T,1))); r=q2m(r/np.linalg.norm(r,axis=1,keepdims=True)); t=tr.get((i,'translation'),np.tile(N[i].get('translation',[0,0,0]),(T,1))); sc=np.array(N[i].get('scale',[1,1,1]))[0]
            if i in par: Gw[:,i]=Gw[:,par[i]]@r; Pw[:,i]=Pw[:,par[i]]+np.einsum('tij,tj->ti',Gw[:,par[i]],t)*SC[par[i]]; SC[i]=SC[par[i]]*sc
            else: Gw[:,i]=r;Pw[:,i]=t;SC[i]=sc
        hp=sm['pelvis']; k=HIP[1]/B[hp][1,3]; pel=(Pw[:,hp]-B[hp][:3,3])*k+HIP; GG=retarget(Gw,G0,d,sm); v=None
        if loop and any(q in name for q in('walk','sprint')):
            F=fk(GG,pel); b=[F[:,IDX['ball_'+q]] for q in 'lr']; dz=[np.gradient(q[:,2])*FPS for q in b]; low=np.where(b[0][:,1]<b[1][:,1],dz[0],dz[1]); v=np.full(T,-np.median(low)); print(name,'speed',v[0].round(2))
        store(name,GG,pel,loop,v,ground=False)
SC={}
R1={'pelvis':'DEF-hips','spine_01':'DEF-spine.001','spine_02':'DEF-spine.002','spine_03':'DEF-spine.003','neck_01':'DEF-neck','head':'DEF-head'};R2={'pelvis':'pelvis','spine_01':'spine_01','spine_02':'spine_02','spine_03':'spine_03','neck_01':'neck_01','head':'Head'}
for s,S in SIDES:
    R1.update({'clavicle_'+s:'DEF-shoulder.'+S,'upperarm_'+s:'DEF-upper_arm.'+S,'lowerarm_'+s:'DEF-forearm.'+S,'hand_'+s:'DEF-hand.'+S,'index_01_'+s:'DEF-f_index.01.'+S,'index_02_'+s:'DEF-f_index.02.'+S,'fingers_01_'+s:'DEF-f_ring.01.'+S,'fingers_02_'+s:'DEF-f_ring.02.'+S,'thumb_01_'+s:'DEF-thumb.01.'+S,'thumb_02_'+s:'DEF-thumb.02.'+S,'thigh_'+s:'DEF-thigh.'+S,'calf_'+s:'DEF-shin.'+S,'foot_'+s:'DEF-foot.'+S,'ball_'+s:'DEF-toe.'+S})
    R2.update({n+'_'+s:n+'_'+s for n in('clavicle','upperarm','lowerarm','hand','index_01','index_02','thumb_01','thumb_02','thigh','calf','foot','ball')}); R2.update({'fingers_01_'+s:'ring_01_'+s,'fingers_02_'+s:'ring_02_'+s})
style('Zombie_FW',['z_walk_a','z_walk_b','z_walk_c'],0); style('DragLeftLeg_FW',['z_drag_l'],0); style('DragRightLeg_FW',['z_drag_r'],0); style('LimpLeft_FW',['z_limp','h_limp'],0)
style('Drunk_FW',['z_drunk'],0); style('InTheDark_FW',['z_dark'],0); style('Zombie_FR',['z_run_a'],0,lo=1.2,hi=4); style('Drunk_FR',['z_run_b'],0,lo=1.2,hi=4); style('Neutral_FR',['h_jog','z_run_c'],0,lo=1.2,hi=4)
style('Neutral_FW',['h_walk'],0,lo=2,hi=5); style('Zombie_ID',['z_idle_a','z_idle_b'],0,False,3,8); style('Drunk_ID',['z_idle_c'],0,False,3,8); style('Depressed_ID',['z_idle_d','h_sad'],0,False,3,8); style('Neutral_ID',['h_idle'],0,False,3,8); style('InTheDark_ID',['h_scared'],0,False,3,8)
ual(glob.glob(RAW+'/anim/ual1/*/Godot/*.glb')[0],{'Crouch_Fwd_Loop':('crouch_walk',1),'Crouch_Idle_Loop':('crouch_idle',1),'Death01':('death',0),'Fixing_Kneeling':('kneel_fix',1),'Hit_Chest':('hit_chest',0),'Hit_Head':('hit_head',0),'Idle_Talking_Loop':('h_talk',1),'Interact':('interact',0),'Sprint_Loop':('sprint',1),'Sitting_Idle_Loop':('sit',1),'Push_Loop':('push_loop',1),'Pistol_Idle_Loop':('pistol_idle',1),'Jump_Loop':('jump_loop',1),'Punch_Cross':('punch',0)},R1)
SC={}
ual(glob.glob(RAW+'/anim/ual2/*/Unreal-Godot/UAL2*.glb')[0],{'Zombie_Scratch':('z_scratch',0),'Melee_Hook':('z_hook',0),'LayToIdle':('getup',0),'Hit_Knockback':('knockback',0),'ClimbUp_1m_RM':('climb',0),'Zombie_Walk_Fwd_Loop':('z_walk_d',1),'Zombie_Idle_Loop':('z_idle_e',1),'Sword_Regular_A':('h_swing',0),'Idle_FoldArms_Loop':('h_fold',1),'Consume':('h_eat',0)},R2)
# ---------- authored ----------
def pose(rots,n=1):
    """rots: {bone: 3x3 world-delta applied relative to parent (axis in world rest space)}"""
    G=np.zeros((len(NAMES),3,3)); D=np.zeros((len(NAMES),3,3))
    for i,b in enumerate(NAMES):
        pd=np.eye(3) if PAR[i]<0 else D[PAR[i]]; D[i]=pd@rots.get(b,np.eye(3)); G[i]=D[i]@R0[i]
    return G
X,Yx,Zx=[1,0,0],[0,1,0],[0,0,1]
def crawl(T,amp,name,sp):
    Gs=[];pel=[]
    for k in range(T):
        p=2*np.pi*k/T; r={}; r['pelvis']=rot(Yx,8*amp*np.sin(p))@rot(X,86)@rot(Yx,6*amp*np.sin(p)); 
        r['spine_01']=rot(X,-3)@rot(Zx,-6*amp*np.sin(p)); r['spine_02']=rot(X,-5)@rot(Zx,-6*amp*np.sin(p)); r['spine_03']=rot(X,-6); r['neck_01']=rot(X,-30); r['head']=rot(X,-26)@rot(Zx,12*np.sin(p*1+.7)); r['jaw']=rot(X,14+6*np.sin(p*2))
        for s,sg in(('l',1),('r',-1)):
            q=p+(0 if s=='l' else np.pi); reach=.5+.5*np.sin(q)*amp; lift=max(0,np.cos(q))*amp
            r['clavicle_'+s]=rot(Zx,sg*14*reach); r['upperarm_'+s]=rot(X,-27+13*lift)@rot(Zx,sg*(22+84*reach)); r['lowerarm_'+s]=rot(Zx,sg*(96-84*reach))@rot(X,6); r['hand_'+s]=rot(X,-14*lift+6); r['fingers_01_'+s]=rot(X,16-20*lift); r['fingers_02_'+s]=rot(X,18); r['index_01_'+s]=rot(X,12-16*lift)
            lg=.5+.5*np.sin(q+np.pi)*amp if s=='l' else .1
            r['thigh_'+s]=rot(X,-8-26*lg)@rot(Zx,sg*(10+24*lg)); r['calf_'+s]=rot(X,8+50*lg); r['foot_'+s]=rot(X,55)
        G=pose(r); P=fk(G[None],np.zeros((1,3)))[0]; low=min(P[IDX[b],1] for b in NAMES if b[:4] in('hand','calf','spin','pelv','lowe')); Gs.append(G); pel.append([0.02*amp*np.sin(p),.085-low,.03*np.sin(2*p)])
    store(name,np.array(Gs),np.array(pel),True,sp,ground=False)
T=42; crawl(T,1.0,'crawl',[.62*(0.35+.65*abs(np.cos(2*np.pi*k/T))) for k in range(T)]); crawl(60,.18,'crawl_idle',None)
def additive(src,name,fn,loop=None,seg=None,speed=True):
    G,pel,lp=CL[src]; a,b=seg or (0,len(G)); G=G[a:b]; pel=pel[a:b]; T=len(G); out=[];pp=[]
    L=np.einsum('tji,tjk->tik',np.repeat(np.eye(3)[None],T,0),np.repeat(np.eye(3)[None],T,0))
    for k in range(T):
        D=np.array([G[k,i]@R0[i].T for i in range(len(NAMES))]); loc=[D[i] if PAR[i]<0 else D[PAR[i]].T@D[i] for i in range(len(NAMES))]; r={n:loc[i] for i,n in enumerate(NAMES)}; r,dp=fn(r,k/T); out.append(pose(r)); pp.append(pel[k]+dp)
    sp0=SPEED[src]; CL[name]=(np.array(out),np.array(pp),lp if loop is None else loop); SPEED[name]=sp0[a:b] if speed and len(sp0)>1 else [0]
_dg=None
def lowarms(wl,wr,bend):
    def f(r,t):
        global _dg
        if _dg is None:
            G,_,_=CL['z_drag_l']; D=np.array([G[0,i]@R0[i].T for i in range(len(NAMES))]); _dg={n:(D[i] if PAR[i]<0 else D[PAR[i]].T@D[i]) for i,n in enumerate(NAMES)}
        for s_,w in(('l',wl),('r',wr)):
            for b in('upperarm_','lowerarm_','hand_'):
                q=m2q(np.array([r[b+s_],_dg[b+s_]])); q[1]*=np.sign((q[0]*q[1]).sum()) or 1; m=q[0]*(1-w)+q[1]*w; r[b+s_]=q2m(m/np.linalg.norm(m))
            r['lowerarm_'+s_]=r['lowerarm_'+s_]@rot(X,-bend*(1 if s_=='l' else .5))
        r['jaw']=rot(X,9+4*np.sin(6.28*t*2)); return r,0
    return f
for n,a in(('z_walk_a',(.85,.62,16)),('z_walk_b',(.55,.95,10)),('z_walk_c',(.95,.8,24)),('z_idle_a',(.9,.75,14)),('z_idle_b',(.7,.92,10))): additive(n,n,lowarms(*a))
def slump(r,t):
    s=np.sin(2*np.pi*t); r['spine_01']=r['spine_01']@rot(X,10); r['spine_02']=r['spine_02']@rot(X,12+s); r['spine_03']=r['spine_03']@rot(X,8+s); r['neck_01']=r['neck_01']@rot(X,26); r['head']=r['head']@rot(X,16+1.5*s)@rot(Zx,9); return r,0
additive('h_sad','dormant',slump)
def feed(r,t):
    s=np.sin(2*np.pi*t*3); r['spine_01']=r['spine_01']@rot(X,14); r['spine_02']=r['spine_02']@rot(X,14+4*s); r['neck_01']=r['neck_01']@rot(X,16+7*s); r['head']=r['head']@rot(X,8)@rot(Zx,8*np.sin(2*np.pi*t*2)); r['jaw']=rot(X,10+9*s); return r,0
additive('kneel_fix','feed',feed)
def grab(r,t):
    w=np.sin(2*np.pi*t*2);
    for s,sg in(('l',1),('r',-1)): 
        r['upperarm_'+s]=rot(Yx,-sg*(18+3*w))@rot(X,-72+5*w*sg)@rot(Zx,-sg*25); r['lowerarm_'+s]=rot(X,-38-8*w); r['fingers_01_'+s]=rot(Zx,-sg*28); r['fingers_02_'+s]=rot(Zx,-sg*40)
    r['spine_02']=r['spine_02']@rot(X,8+3*w); r['neck_01']=r['neck_01']@rot(X,8); r['head']=r['head']@rot(X,-14+9*np.sin(2*np.pi*t*5)); r['jaw']=rot(X,20+10*np.sin(2*np.pi*t*5)); return r,0
additive('z_idle_a','grab',grab,seg=(0,60))
def frantic(r,t):
    w=2*np.pi*t
    r['spine_01']=r['spine_01']@rot(X,7); r['spine_02']=r['spine_02']@rot(Zx,7*np.sin(w))@rot(X,5); r['neck_01']=r['neck_01']@rot(X,-14); r['head']=r['head']@rot(Zx,10+5*np.sin(w*2)); r['jaw']=rot(X,16)
    r['upperarm_l']=rot(Yx,-12)@rot(X,-58+14*np.sin(w))@rot(Zx,-30); r['lowerarm_l']=rot(X,-34-14*np.sin(w)); r['hand_l']=rot(X,20)
    r['upperarm_r']=r['upperarm_r']@rot(Zx,-14); r['fingers_01_l']=rot(Zx,-20); return r,0
additive('sprint','z_sprint_a',frantic)
def frantic2(r,t):
    w=2*np.pi*t; r['spine_01']=r['spine_01']@rot(X,10)@rot(Zx,5); r['spine_02']=r['spine_02']@rot(Zx,-8*np.sin(w+1)); r['neck_01']=r['neck_01']@rot(X,-16); r['head']=r['head']@rot(Yx,14)@rot(Zx,-12); r['jaw']=rot(X,20)
    for s,sg in(('l',1),('r',-1)): r['upperarm_'+s]=r['upperarm_'+s]@rot(Zx,sg*22); r['lowerarm_'+s]=r['lowerarm_'+s]@rot(X,24)
    return r,0
additive('sprint','z_sprint_b',frantic2)
def scream(r,t):
    e=np.sin(np.pi*min(1,t*1.1))**.5 if t<.9 else .2; j=np.sin(t*90)*1.6*e
    r['spine_02']=r['spine_02']@rot(X,-14*e); r['spine_03']=r['spine_03']@rot(X,-12*e+j); r['neck_01']=r['neck_01']@rot(X,-16*e); r['head']=r['head']@rot(X,-12*e+j); r['jaw']=rot(X,32*e)
    for s,sg in(('l',1),('r',-1)): r['upperarm_'+s]=r['upperarm_'+s]@rot(Zx,sg*20*e)@rot(X,16*e+j); r['lowerarm_'+s]=r['lowerarm_'+s]@rot(X,-30*e)
    return r,0
additive('z_idle_c','scream',scream,loop=False,seg=(0,66))
def swipe(side):
    def f(r,t):
        a=np.interp(t,[0,.35,.52,.72,1],[0,1,-.55,-.5,0]); o=1 if side=='l' else -1; tw=np.interp(t,[0,.35,.55,1],[0,18,-26,0]); lean=np.interp(t,[0,.3,.55,1],[0,-6,20,0]); up=np.interp(t,[0,.32,.55,.75,1],[0,1,.8,.4,0])
        r['spine_01']=r['spine_01']@rot(Yx,o*tw*.5)@rot(X,lean*.5); r['spine_02']=r['spine_02']@rot(Yx,o*tw)@rot(X,lean); r['neck_01']=r['neck_01']@rot(X,-lean*.4); r['jaw']=rot(X,22*up)
        r['upperarm_'+side]=r['upperarm_'+side]@np.eye(3) if up<.01 else rot(Yx,o*(a*50))@rot(X,-85*up)@rot(Zx,o*20*up)@(r['upperarm_'+side] if up<.3 else np.eye(3)); r['lowerarm_'+side]=rot(X,-(18+50*max(a,0)*up))
        os='r' if side=='l' else 'l'; r['upperarm_'+os]=r['upperarm_'+os]@rot(X,-34*up); r['lowerarm_'+os]=r['lowerarm_'+os]@rot(X,-30*up); return r,np.array([0,-.02*up,.10*up])
    return f
additive('z_idle_a','attack_l',swipe('l'),loop=False,seg=(0,34)); additive('z_idle_a','attack_r',swipe('r'),loop=False,seg=(0,34))
# smooth authored swipes
for n in('attack_l','attack_r','scream'):
    G,p,l=CL[n]; q=m2q(G)
    for t in range(1,len(q)): q[t]*=np.sign((q[t]*q[t-1]).sum(-1,keepdims=True))
    sh=q.shape; q=blur(q.reshape(sh[0],-1),1.6).reshape(sh); CL[n]=(q2m(q/np.linalg.norm(q,axis=-1,keepdims=True)),p,l)
# ---------- export ----------
g=GLB(); base=g.skeleton(H0,R0); g.j['scenes'][0]['nodes']=[base]; tri=np.array([[0,0,0],[.001,0,0],[0,.001,0]]); g.j['meshes']=[dict(name='mesh',primitives=[dict(attributes=dict(POSITION=g.acc(tri,'VEC3',mm=True),JOINTS_0=g.acc(np.zeros((3,4)),'VEC4',5121),WEIGHTS_0=g.acc(np.tile([1,0,0,0],(3,1)),'VEC4')))])]; g.j['nodes'].append(dict(name='mesh',mesh=0,skin=0)); g.j['scenes'][0]['nodes'].append(len(g.j['nodes'])-1)
for n,(G,pel,loop) in CL.items():
    T=len(G); idx=np.r_[np.arange(T),0] if loop else np.arange(T); G=G[idx]; pel=pel[idx]; t=g.acc((np.arange(len(idx))/FPS)[:,None],'SCALAR',mm=True); an=dict(name=n,samplers=[],channels=[])
    for i,b in enumerate(NAMES):
        l=G[:,i] if PAR[i]<0 else np.einsum('tji,tjk->tik',G[:,PAR[i]],G[:,i]); q=m2q(l)
        for k in range(1,len(q)):
            if (q[k]*q[k-1]).sum()<0: q[k]*=-1
        an['samplers'].append(dict(input=t,output=g.acc(q,'VEC4'),interpolation='LINEAR')); an['channels'].append(dict(sampler=len(an['samplers'])-1,target=dict(node=base+i,path='rotation')))
    an['samplers'].append(dict(input=t,output=g.acc(pel,'VEC3'))); an['channels'].append(dict(sampler=len(an['samplers'])-1,target=dict(node=base,path='translation'))); g.j['animations'].append(an)
g.save(OUT+'/anims.glb'); json.dump({n:dict(loop=bool(CL[n][2]),speed=SPEED[n],frames=len(CL[n][0])) for n in CL},open(OUT+'/anims.json','w')); print(len(CL),'clips',os.path.getsize(OUT+'/anims.glb')//1024,'KB')
