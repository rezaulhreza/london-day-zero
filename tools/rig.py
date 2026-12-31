"""Shared rig definition + minimal glTF writer."""
import json,struct,numpy as np
SIDES=(('l','L'),('r','R'))
# name, parent, MH source bones (weights), head joint, tail joint
BONES=[('pelvis',None),('spine_01','pelvis'),('spine_02','spine_01'),('spine_03','spine_02'),('neck_01','spine_03'),('head','neck_01'),('jaw','head')]
for s,_ in SIDES:
    BONES+=[(f'clavicle_{s}','spine_03'),(f'upperarm_{s}',f'clavicle_{s}'),(f'lowerarm_{s}',f'upperarm_{s}'),(f'hand_{s}',f'lowerarm_{s}')]
    for f in ('thumb','index','fingers'): BONES+=[(f'{f}_01_{s}',f'hand_{s}'),(f'{f}_02_{s}',f'{f}_01_{s}')]
for s,_ in SIDES:
    BONES+=[(f'thigh_{s}','pelvis'),(f'calf_{s}',f'thigh_{s}'),(f'foot_{s}',f'calf_{s}'),(f'ball_{s}',f'foot_{s}')]
NAMES=[b[0] for b in BONES]; IDX={n:i for i,n in enumerate(NAMES)}; PAR=[IDX[p] if p else -1 for _,p in BONES]

def norm(v): return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)
def basis(y,zhint):
    y=norm(np.asarray(y,float)); z=np.asarray(zhint,float); z=norm(z-y*np.dot(z,y)); x=np.cross(y,z); return np.stack([x,y,z],1)
def arc(a,b):
    a=norm(np.asarray(a,float)); b=norm(np.asarray(b,float)); v=np.cross(a,b); c=float(a@b)
    K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); return np.eye(3)+K+K@K/(1+c+1e-9)
def rot(ax,deg):
    a=np.radians(deg); ax=norm(np.asarray(ax,float)); K=np.array([[0,-ax[2],ax[1]],[ax[2],0,-ax[0]],[-ax[1],ax[0],0]]); return np.eye(3)+np.sin(a)*K+(1-np.cos(a))*K@K
def q2m(q):
    x,y,z,w=np.moveaxis(np.asarray(q,float),-1,0)
    return np.stack([np.stack([1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],-1),np.stack([2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],-1),np.stack([2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)],-1)],-2)
def m2q(m):
    m=np.asarray(m,float); sh=m.shape[:-2]; m=m.reshape(-1,3,3); K=np.zeros((len(m),4,4))
    a=m
    K[:,0,0]=a[:,0,0]-a[:,1,1]-a[:,2,2];K[:,1,1]=a[:,1,1]-a[:,0,0]-a[:,2,2];K[:,2,2]=a[:,2,2]-a[:,0,0]-a[:,1,1];K[:,3,3]=a[:,0,0]+a[:,1,1]+a[:,2,2]
    K[:,0,1]=K[:,1,0]=a[:,1,0]+a[:,0,1];K[:,0,2]=K[:,2,0]=a[:,2,0]+a[:,0,2];K[:,1,2]=K[:,2,1]=a[:,2,1]+a[:,1,2]
    K[:,0,3]=K[:,3,0]=a[:,2,1]-a[:,1,2];K[:,1,3]=K[:,3,1]=a[:,0,2]-a[:,2,0];K[:,2,3]=K[:,3,2]=a[:,1,0]-a[:,0,1]
    w,v=np.linalg.eigh(K); q=v[:,:,-1]; q[q[:,3]<0]*=-1; return q.reshape(sh+(4,))

class GLB:
    def __init__(s): s.j=dict(asset=dict(version='2.0',generator='ldz'),scene=0,scenes=[dict(nodes=[])],nodes=[],meshes=[],accessors=[],bufferViews=[],buffers=[],materials=[],textures=[],images=[],samplers=[dict()],skins=[],animations=[]); s.b=bytearray()
    def view(s,data,target=None):
        while len(s.b)%4: s.b.append(0)
        v=dict(buffer=0,byteOffset=len(s.b),byteLength=len(data)); 
        if target: v['target']=target
        s.b+=data; s.j['bufferViews'].append(v); return len(s.j['bufferViews'])-1
    def acc(s,a,typ,ct=5126,target=None,mm=False,normalized=False):
        dt={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[ct]; a=np.ascontiguousarray(a,dtype=dt); d=dict(bufferView=s.view(a.tobytes(),target),componentType=ct,count=len(a),type=typ)
        if normalized: d['normalized']=True
        if mm: f=a.reshape(len(a),-1); d['min']=f.min(0).tolist(); d['max']=f.max(0).tolist()
        s.j['accessors'].append(d); return len(s.j['accessors'])-1
    def image(s,path):
        u='tex/'+path.split('/')[-1]
        for i,m in enumerate(s.j['images']):
            if m['uri']==u: return i
        s.j['images'].append(dict(uri=u)); s.j['textures'].append(dict(source=len(s.j['images'])-1,sampler=0)); return len(s.j['textures'])-1
    def skeleton(s,heads,R):
        """heads: J,3 world; R: J,3,3 rest world orientation"""
        base=len(s.j['nodes']); 
        for i,n in enumerate(NAMES):
            p=PAR[i]; lr=R[i] if p<0 else R[p].T@R[i]; lt=heads[i] if p<0 else R[p].T@(heads[i]-heads[p])
            s.j['nodes'].append(dict(name=n,translation=[float(x) for x in lt],rotation=[float(x) for x in m2q(lr)]))
        for i,p in enumerate(PAR):
            if p>=0: s.j['nodes'][base+p].setdefault('children',[]).append(base+i)
        ib=[]
        for i in range(len(NAMES)):
            M=np.eye(4); M[:3,:3]=R[i].T; M[:3,3]=-R[i].T@heads[i]; ib.append(M.T.reshape(-1))
        s.j['skins'].append(dict(joints=list(range(base,base+len(NAMES))),inverseBindMatrices=s.acc(np.array(ib),'MAT4'),skeleton=base,name='Skeleton'))
        return base
    def save(s,p):
        for k in list(s.j):
            if s.j[k]==[]: del s.j[k]
        s.j['buffers']=[dict(byteLength=len(s.b))]; j=json.dumps(s.j).encode(); j+=b' '*(-len(j)%4); b=bytes(s.b)+b'\0'*(-len(s.b)%4)
        open(p,'wb').write(struct.pack('<III',0x46546C67,2,28+len(j)+len(b))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(b),0x004E4942)+b)
