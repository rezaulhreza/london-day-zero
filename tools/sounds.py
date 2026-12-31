"""Builds every game sound: edits CC0 recordings and synthesises the rest (siren, helicopter, bells, score).
usage: sounds.py RAW_DIR OUT_DIR [sfx|amb|music]"""
import sys,os,glob,subprocess,zlib,numpy as np,soundfile as sf
from scipy.signal import butter,sosfilt,fftconvolve,resample_poly
from concurrent.futures import ProcessPoolExecutor
RAW,OUT=sys.argv[1],sys.argv[2]; WHAT=sys.argv[3] if len(sys.argv)>3 else 'all'; SR=44100; os.makedirs(OUT,exist_ok=True)
def rd(p):
    o=subprocess.run(['ffmpeg','-v','error','-i',os.path.join(RAW,p),'-f','f32le','-ac','1','-ar',str(SR),'-'],capture_output=True).stdout
    return np.frombuffer(o,np.float32).astype(float)
def save(n,x,g=.9,norm=True):
    x=np.asarray(x,float); m=np.abs(x).max()+1e-9
    if norm: x=x/m*g
    with sf.SoundFile(f'{OUT}/{n}.ogg','w',SR,1 if x.ndim==1 else 2,format='OGG',subtype='VORBIS') as f:
        for i in range(0,len(x),20000): f.write(x[i:i+20000].astype('f4'))
def filt(x,lo=None,hi=None,o=2):
    if lo: x=sosfilt(butter(o,lo,'high',fs=SR,output='sos'),x,axis=0)
    if hi: x=sosfilt(butter(o,min(hi,SR/2-100),'low',fs=SR,output='sos'),x,axis=0)
    return x
def pitch(x,r): n=int(len(x)/r); return np.interp(np.arange(n)*r,np.arange(len(x)),x)
def trim(x,th=.02,pad=.01):
    a=np.abs(x); i=np.where(a>a.max()*th)[0]; p=int(pad*SR); return x[max(0,i[0]-p):i[-1]+p] if len(i) else x
def fade(x,a=.003,b=.03):
    x=x.copy(); n,m=min(int(a*SR),len(x)//2),min(int(b*SR),len(x)//2); w=(lambda v:v[:,None] if x.ndim>1 else v)
    if n: x[:n]*=w(np.linspace(0,1,n))
    if m: x[-m:]*=w(np.linspace(1,0,m))
    return x
def rng(s): return np.random.default_rng(zlib.crc32(s.encode()))
def noise(n,s='n'): return rng(s).standard_normal(int(n))
def T(d): return np.arange(int(d*SR))/SR
def mix(*L):
    n=max(int(o*SR)+len(x) for x,o,g in L); y=np.zeros(n)
    for x,o,g in L: i=int(o*SR); y[i:i+len(x)]+=x/(np.abs(x).max()+1e-9)*g
    return y
def verb(x,d=1.2,wet=.3,hi=5000,s='ir',st=False):
    n=int(d*SR); e=np.exp(-6.5*np.arange(n)/n)
    f=lambda k:fftconvolve(x,filt(noise(n,s+k)*e,120,hi))
    l=f('l'); l/=np.abs(l).max()+1e-9; m=np.abs(x).max()
    dry=np.concatenate([x,np.zeros(n-1)])
    if not st: return dry*(1-wet*.4)+l*wet*m
    r=f('r'); r/=np.abs(r).max()+1e-9; return np.stack([dry*(1-wet*.4)+l*wet*m,dry*(1-wet*.4)+r*wet*m],1)
def onsets(x,minlen=.18,th=.12,mx=.6):
    h=int(.005*SR); e=np.sqrt(np.convolve(x*x,np.ones(h*2)/(h*2),'same'))[::h]; e/=e.max(); out=[];i=0
    while i<len(e):
        if e[i]>th:
            j=i
            while j<len(e) and (j-i)*h<mx*SR and (e[j]>th*.25 or (j-i)*h<minlen*SR): j+=1
            s=x[max(0,i*h-int(.008*SR)):j*h]
            if len(s)>.06*SR: out.append(fade(s,.004,.06))
            i=j+4
        else: i+=1
    return sorted(out,key=lambda s:-np.abs(s).max())
def loop(x,xf=1.5):
    n=int(xf*SR); w=np.linspace(0,1,n); w=w[:,None] if x.ndim>1 else w; y=x[:-n].copy(); y[:n]=x[:n]*np.sqrt(w)+x[-n:]*np.sqrt(1-w); return y
def grp(n,L,g=.9): 
    for i,x in enumerate(L): save(f'{n}_{i}',fade(trim(x)),g)
W='wm100/';X='sfx100/';C='creature80/'
def sfx():
    Z=[rd(f'zombies/zombies/zombie-{i}.wav') for i in range(1,25)]; Z=[trim(z) for z in Z]; Z.sort(key=len)
    k=len(Z); short,mid,long_=Z[:8],Z[8:16],Z[16:]
    grp('z_attack',[pitch(z,.92) for z in short[2:8]]+[pitch(rd(C+f'roar_0{i}.ogg'),.85) for i in (1,2)]); grp('z_idle',[filt(pitch(z,.80),hi=4200) for z in mid]+[filt(pitch(z,.86),hi=5000) for z in long_[:3]],.7)
    grp('z_chase',[pitch(z,1.0) for z in mid[:5]]+[pitch(z,.95) for z in long_[3:7]]); grp('z_alert',[pitch(z,1.08) for z in short[:4]]+[pitch(rd(C+'monster_02.ogg'),.9)]); grp('z_die',[pitch(z,.72) for z in short[:5]],.8); grp('z_grab',[pitch(z,1.05) for z in long_[-3:]]+[pitch(rd(C+'roar_03.ogg'),.9)]); grp('z_wake',[filt(pitch(z,.65),hi=3000) for z in mid[2:5]],.7)
    m=rd('moans.ogg'); O=onsets(m,.5,.10,3.5)[:6]; grp('z_breath',[filt(pitch(o,.82),hi=3200) for o in O],.6)
    for i,(a,p) in enumerate((('scream_01',.78),('scream_02',.70))): x=trim(rd(C+a+'.ogg')); y=mix((pitch(x,p),0,1),(pitch(x,p*.5),.02,.6),(pitch(x,p*1.49),.03,.35)); save(f'z_scream_{i}',fade(verb(np.tanh(y*1.8),2.2,.5)))
    # footsteps
    st=[rd(f'fantozzi/Fantozzi-footsteps/flac/Fantozzi-Stone{s}{i}.flac') for s in 'LR' for i in (1,2,3)]; grp('step_stone',st+[s for s in onsets(rd('steps/stone01.ogg'))[:4]],.7)
    sa=[rd(f'fantozzi/Fantozzi-footsteps/flac/Fantozzi-Sand{s}{i}.flac') for s in 'LR' for i in (1,2,3)]; grp('step_gravel',onsets(rd('steps/gravel.ogg'))[:8],.7); grp('step_carpet',[filt(x,hi=1400) for x in sa],.5)
    wd=[o for i in (1,2,3) for o in onsets(rd(f'steps/wood0{i}.ogg'))[:4]]; grp('step_wood',wd,.7); mt=[rd(W+f'metal_hit_0{i}.ogg') for i in range(1,6)]; grp('step_metal',[fade(mix((filt(a,hi=2600)[:int(.35*SR)],0,.5),(s,0,.8)),.002,.12) for a,s in zip(mt,st)],.7)
    gl=[rd(X+f'glass_0{i}.ogg') for i in range(1,6)]; grp('step_glass',[fade(mix((filt(g,1800)[:int(.3*SR)],.01,.6),(s,0,.7))) for g,s in zip(gl,st)],.6)
    grp('step_z',[filt(pitch(s,.85),hi=2600) for s in st[:4]]+[filt(o,hi=2400) for o in onsets(rd('steps/mud02.ogg'))[:3]],.6); grp('scuff',[filt(x,300,5000) for x in sa[:4]],.5); grp('drag',[filt(np.concatenate([x*.8,pitch(x,.8),pitch(x,.7)*.7]),200,3500) for x in sa[2:6]],.5)
    grp('splash',[rd(X+'splash_01.ogg'),rd(X+'splash_02.ogg')]+[pitch(o,1.1) for o in onsets(rd('steps/mud02.ogg'))[:3]],.6)
    # impacts
    H=[trim(rd(f'hits/hits/hit{i:02d}.mp3.flac')) for i in range(1,38)]; H.sort(key=len); sub=lambda f,d:np.sin(2*np.pi*f*T(d)*np.exp(-T(d)*9))*np.exp(-T(d)*16)
    grp('hit_flesh',[mix((h,0,1),(filt(noise(.14*SR,f'fl{i}'),200,1500)*np.exp(-T(.14)*30),.01,.6),(sub(75,.2),0,.7)) for i,h in enumerate(H[4:10])]); grp('hit_bone',[mix((h,0,1),(rd(W+f'wood_cracking_0{i%4+1}.ogg')[:int(.25*SR)],.005,.8),(sub(60,.2),0,.7)) for i,h in enumerate(H[10:15])]); grp('hit_body',[mix((filt(h,hi=2500),0,1),(sub(55,.25),0,.9)) for h in H[15:20]]); grp('punch',[mix((h,0,1),(sub(70,.15),0,.6)) for h in H[20:25]])
    grp('hit_metal',[mix((x,0,1),(sub(90,.12),0,.4)) for x in mt]); grp('hit_wood',[rd(W+f'wood_hit_0{i}.ogg') for i in range(1,7)]); grp('hit_stone',[mix((rd(W+f'wood_slam_0{i}.ogg'),0,.8),(filt(noise(.1*SR,f'hs{i}'),900)*np.exp(-T(.1)*45),0,.7)) for i in range(1,5)]); grp('break_wood',[mix((rd(W+f'wood_breaking_0{i}.ogg'),0,1),(rd(W+f'wood_falling_0{i}.ogg'),.12,.7)) for i in (1,2)])
    grp('impact',[mix((filt(noise(.12*SR,f'im{i}'),700,7000)*np.exp(-T(.12)*42),0,1),(sub(120,.1),0,.4)) for i in range(4)],.7); grp('body_fall',[mix((filt(rd(W+f'wood_falling_0{i}.ogg')[:int(.7*SR)],hi=900),0,.8),(sub(48,.35),.02,1),(filt(sa[i],hi=1800),.1,.5)) for i in range(1,5)])
    def ric(i): t=T(.5);f=(2800-i*300)*np.exp(-t*2.4)+400;return np.sin(np.cumsum(f)/SR*2*np.pi+3*np.sin(t*190))*np.exp(-t*9)+filt(noise(len(t),f'r{i}'),2500)*np.exp(-t*60)
    grp('ricochet',[verb(ric(i),.5,.25) for i in range(4)],.6)
    # guns: recorded shot + punch + urban slapback tail
    def shot(p,d,low,tail,pit=1.0,s='g'):
        x=trim(pitch(rd(p),pit),.05)[:int(d*SR)]; x=fade(np.tanh(x/np.abs(x).max()*2.6),.0005,.1); b=np.sin(2*np.pi*low*T(.3)*np.exp(-T(.3)*5))*np.exp(-T(.3)*14); y=mix((x,0,1),(b,0,.9),(filt(noise(.03*SR,s),1500)*np.exp(-T(.03)*150),0,.7)); y=verb(y,tail,.42,3800,s); e=filt(y,hi=1600); return fade(np.tanh(mix((y,0,1.3),(e,.11,.22),(e,.23,.13)),),.0005,.3)
    for i,p in enumerate((1.0,.96,1.03)): save(f'pistol_{i}',shot('guns/sounds/cz.wav',.7,95,1.4,p)); save(f'shotgun_{i}',shot('guns/sounds/shotty.wav',.9,62,1.9,p*.95)); save(f'rifle_{i}',shot('guns/sounds/sks.wav',.6,85,1.3,p*1.05))
    t=T(1.1); save('rocket_0',fade(mix((filt(noise(len(t),'rk'),120,5200)*np.exp(-t*3.2),0,1),(shot('guns/sounds/mosin.wav',.7,55,1.6,.7),0,1.1)))); t=T(1.6); f=loop(filt(noise(len(t),'rf'),300,4200)*(.8+.2*np.sin(2*np.pi*31*t)),.3); save('rocket_fly_0',f,.7)
    ex=rd(X+'explosion.ogg')
    for i in range(2): t=T(3.2); r=filt(noise(len(t),f'ex{i}'),30,420)*np.exp(-t*1.7); save(f'explosion_{i}',fade(np.tanh(mix((pitch(ex,.72+i*.06),0,1.5),(r,0,1.4),(np.sin(2*np.pi*42*t*np.exp(-t*.9))*np.exp(-t*3.2),0,1.5),(filt(noise(len(t),f'deb{i}'),1500,7000)*np.exp(-((t-.7)**2)*4)*(rng('d').random(len(t))>.985),.0,.5))),.001,.5))
    tk=[rd(W+f'tools_{i:02d}.ogg') for i in range(1,13)]; k1=rd(W+'lock_open_01.ogg'); mc=rd(W+'metal_close_01.ogg'); mo=rd(W+'metal_open_01.ogg'); sh=[rd(X+f'metal_{i:02d}.ogg') for i in range(1,13)]
    cl=lambda x,a=0,d=.22,p=1.0:fade(trim(pitch(x,p),.05)[int(a*SR):int((a+d)*SR)],.001,.05)
    save('reload_pistol_0',mix((cl(tk[0],p=1.3),.10,.6),(cl(sa[1],d=.2),.35,.25),(cl(k1,p=1.2),.85,.9),(cl(mo,p=1.5),1.22,.8),(cl(mc,p=1.7),1.36,.9))); save('reload_shotgun_0',mix((cl(mo,d=.3),.08,.9),(cl(sh[3],p=.9),.55,.5),(cl(sh[4],p=1.1),.95,.5),(cl(sh[5],p=1.1),1.3,.5),(cl(mc,d=.35,p=.9),1.85,1))); save('reload_rifle_0',mix((cl(tk[1],p=1.1),.12,.7),(cl(sa[2],d=.25),.5,.25),(cl(k1),1.05,.9),(cl(mo,p=1.2),1.6,.9),(cl(mc,p=1.3),1.78,1))); save('reload_rocket_0',mix((cl(sh[6],d=.4,p=.7),.3,.7),(cl(sa[3],d=.3),.8,.3),(cl(k1,p=.7,d=.3),1.5,1),(cl(mc,p=.7,d=.3),2.1,.8)))
    grp('dry',[cl(k1,d=.1,p=1.6),cl(mc,d=.09,p=1.9)],.5); save('torch_0',cl(rd(X+'switch_01.ogg'),d=.15),.5); save('switch_0',mix((rd(X+'switch_02.ogg'),0,1),(cl(mc,p=.7,d=.3),.02,.8))); save('click_0',cl(rd(X+'switch_01.ogg'),d=.08,p=1.5),.35); save('radio_click_0',mix((filt(noise(.09*SR,'rc'),800,3800)*np.exp(-T(.09)*22),0,1),(cl(k1,d=.05,p=2),0,.5)),.4)
    grp('unlock',[rd(X+'key_open_01.ogg'),rd(X+'key_open_02.ogg')]); D=[rd(f'door/door/door-0{i}.flac') for i in range(1,10)]; grp('door_open',[rd(W+'door_open_01.ogg'),rd(X+'door_open.ogg'),rd(X+'door_01.ogg')]); grp('door_close',[rd(X+f'door_close_0{i}.ogg') for i in range(1,5)]); grp('door_locked',[cl(D[i],d=.5) for i in (0,2)]); grp('door_metal',[pitch(mo,.62),pitch(rd(X+'slam_02.ogg'),.8)]); grp('door_bang',[mix((filt(rd(W+f'wood_slam_0{i}.ogg'),hi=3200),0,1),(sub(58,.35),0,1.1)) for i in range(1,5)]); grp('door_metal_bang',[mix((pitch(rd(W+'metal_slam_01.ogg'),p),0,1),(sub(50,.4),0,1)) for p in (.7,.8,.65)]); grp('hammer',[rd(W+f'hammer_0{i}.ogg') for i in range(1,5)])
    grp('rummage',[mix((cl(tk[i],d=.5),0,.6),(cl(rd(X+f'paper_0{i-1}.ogg'),d=.5),.15,.5),(cl(rd(W+f'wood_misc_0{i}.ogg'),d=.4),.4,.6)) for i in (2,3,4)],.6); grp('pickup',[mix((cl(sa[i],d=.2),0,.5),(cl(tk[4+i],d=.15,p=1.2),.04,.6)) for i in range(3)],.5); grp('paper',[rd(X+f'paper_0{i}.ogg') for i in range(1,5)],.5)
    grp('bandage',[mix(*[(filt(x,900,6000),.18*j,.7) for j,x in enumerate(sa[:5])])],.5); grp('eat',[rd(C+f'eat_0{i}.ogg') for i in (1,2)],.5); save('drink_0',mix(*[(cl(rd(X+f'plop_0{j%2+1}.ogg'),d=.15,p=.7+.06*j),.28*j,.7) for j in range(4)]),.5); grp('cloth',[filt(x,500,4500) for x in sa],.35)
    def wh(i,d,f0): t=T(d); e=np.sin(np.pi*t/d)**2.2; n=noise(len(t),f'w{i}'); a,b=filt(n,f0*.5,f0),filt(n,f0,f0*2.6); return (a*(1-t/d)+b*np.sin(np.pi*t/d))*e
    grp('whoosh',[wh(i,.34+.03*i,480+90*i) for i in range(4)],.6); grp('breath_effort',[filt(pitch(rd(C+f'grunt_0{i}.ogg'),1.0),200,5000)[:int(.35*SR)] for i in (1,2,3)],.4); grp('hurt',[rd(C+f'hurt_0{i}.ogg') for i in range(1,6)],.6); save('die_0',pitch(rd(C+'hurt_04.ogg'),.8))
    def beat(): b=lambda f:np.sin(2*np.pi*f*T(.22)*np.exp(-T(.22)*4))*np.exp(-T(.22)*17); return mix((b(62),0,1),(b(52),.19,.7),(np.zeros(100),.75,0))
    save('heartbeat_0',beat(),.9)
    g=rd('glass.wav'); O=onsets(g,.3,.15,1.6); grp('glass_break',[mix((o,0,1),(gl[i],.05,.6)) for i,o in enumerate(O[:3])]+[mix((gl[3],0,1),(gl[4],.06,.8))]); grp('glass_hit',[cl(gl[0],d=.3),cl(gl[1],d=.3)],.6)
    # stings
    for i in range(3):
        t=T(2.8); y=sum(np.sin(2*np.pi*f*(1+.004*np.sin(2*np.pi*(5+j)*t))*t+j) *(1+.6*np.sin(2*np.pi*(9+j*1.7)*t)) for j,f in enumerate([233*(1+.06*i),247*(1+.06*i),466,494,933,988,61.7])); y=np.tanh(y*.8)*np.minimum(1,t/.012)*np.exp(-t*1.5); save(f'sting_{i}',fade(verb(y,2,.4),.002,.6),.8)
def pink(n,s): 
    f=np.fft.rfft(noise(n,s)); k=np.arange(len(f)); f/=np.sqrt(np.maximum(k,20)); x=np.fft.irfft(f,int(n)); return x/np.abs(x).max()
def st(f): return np.stack([f('L'),f('R')],1)
def amb():
    r=[rd(f'rain/{i}.ogg') for i in (1,2)]; rn=rd('rainynight.ogg'); d=int(28*SR); seg=lambda x,o:np.resize(x,o+d)[o:o+d]
    a=np.stack([seg(rn,int(3*SR)),seg(rn,int(11*SR))],1); a/=np.abs(a).max(); b=np.stack([seg(r[0],0),seg(r[0],SR*2)],1); b/=np.abs(b).max(); R=loop(a*.6+b*.5,2.5); save('amb_rain_0',R,.8); save('amb_rain_in_0',filt(R,hi=620,o=2)+filt(R,2500)*.03,.8)
    w=[rd(f'wind/wind/Wind{i}.ogg') for i in ('','2','3')]; d=int(24*SR); save('amb_wind_0',loop(np.stack([seg(w[0],0),seg(w[1],0)],1),2),.8)
    D=26; t=T(D)
    save('amb_city_0',loop(st(lambda s:filt(pink(len(t),'c'+s),40,240)+.10*filt(pink(len(t),'ch'+s),300,1200)*(.5+.5*np.sin(2*np.pi*t/13+(s=='L')))),2),.7)
    save('amb_river_0',loop(st(lambda s:filt(pink(len(t),'rv'+s),180,1600)*(.6+.4*np.sin(2*np.pi*t*.23+(1.3 if s=='L' else 0)))+.6*filt(pink(len(t),'rl'+s),60,240)),2),.7)
    save('amb_room_0',loop(st(lambda s:filt(pink(len(t),'rm'+s),50,190)+.012*np.sin(2*np.pi*50*t)),2),.6)
    save('amb_hum_0',loop(sum(np.sin(2*np.pi*f*t)*g for f,g in ((50,.5),(100,1),(150,.3),(200,.45),(300,.2),(400,.1)))*(.92+.08*np.sin(2*np.pi*t*.5))+.05*filt(noise(len(t),'hm'),2000,6000),1),.5)
    def tun(s):
        y=filt(pink(len(t),'tn'+s),35,170); R=rng('tn'+s); 
        for k in range(5): o=R.uniform(0,D-8); f=R.uniform(48,92); q=T(7); i=int(o*SR); y[i:i+len(q)]+=.35*np.sin(2*np.pi*f*q+2*np.sin(q*.7))*np.sin(np.pi*q/7)**2
        return y
    save('amb_tunnel_0',loop(st(tun),2.5),.75)
    y=np.zeros((len(t)+SR*3,2)); R=rng('drip')
    for k in range(24): o=R.uniform(0,D); f=R.uniform(900,2600); q=T(.12); dr=np.sin(2*np.pi*f*q*(1+q*4))*np.exp(-q*60); v=verb(dr,2.2,.7,3500,f'dr{k%4}',True); i=int(o*SR); p=R.uniform(.2,.9); n=min(len(v),len(y)-i); y[i:i+n]+=v[:n]*[p,1-p]*R.uniform(.3,1)
    save('amb_drip_0',loop(y[:len(t)],1),.7)
    # radio static
    q=T(8); s=filt(noise(len(q),'st'),500,4200)*(.7+.3*filt(noise(len(q),'st2'),hi=3)*30); s+=.25*np.sin(2*np.pi*(1000+300*np.sin(q*2.1))*q)*(np.sin(q*1.3)>.7); save('static_0',loop(s,1),.5)
    # siren: Carter style, two rotors, slow rise and fall
    D=18; t=T(D); f=180+250*(.5-.5*np.cos(2*np.pi*t/9))**.8; ph=np.cumsum(f)/SR; y=sum(np.tanh(3*np.sin(2*np.pi*ph*r*(1+.0)))*g for r,g in ((1,.6),(1.2,.5))); y=filt(y,150,1500); y=verb(y,4,.75,1400,'si',True); y=y[int(3*SR):int(3*SR)+int(9*1*SR)+int(2*SR)]; save('siren_0',loop(y,2),.8)
    # helicopter: tandem rotor
    t=T(6); f=5.4*3; bl=np.maximum(0,np.sin(2*np.pi*f*t))**7; y=filt(noise(len(t),'he'),60,900)*bl*1.3+np.sin(2*np.pi*f*4*t)*bl*.8+.16*filt(noise(len(t),'tu'),1500,6000)+.12*np.sin(2*np.pi*2350*t)*.4; y=np.tanh(y*1.1); save('heli_0',loop(y,1),.85)
    # Big Ben: E below middle C hour bell, inharmonic partials
    t=T(9); P=((.5,.9,.28),(1,1,.42),(1.19,.55,.6),(1.5,.35,.8),(2,.7,.75),(2.52,.35,1.2),(3.01,.25,1.6),(4.1,.16,2.4),(5.4,.1,3.5)); y=sum(g*np.sin(2*np.pi*165*r*t+r)*np.exp(-t*k) for r,g,k in P)*np.minimum(1,t/.003)+.5*filt(noise(len(t),'bb'),500,3000)*np.exp(-t*40); save('bigben_0',fade(verb(y,4,.45,1800,'bb'),.001,1.5),.85)
    for i in range(3): t=T(8); e=np.minimum(1,t/(.05+i*.25))*np.exp(-t*.55); y=filt(noise(len(t),f'th{i}'),24,170)*e*(1+.9*filt(noise(len(t),f'tm{i}'),hi=5)*18)+.35*filt(noise(len(t),f'tc{i}'),200,1500)*np.exp(-t*(5+i))*(i<2); save(f'thunder_{i}',fade(np.tanh(verb(y,3,.5,700,'th',True)*1.6),.005,1.5),.9)
    t=T(9); fr=filt(noise(len(t),'fi'),90,700)*.5; cr=filt((rng('cr').random(len(t))>.9994)*noise(len(t),'cq')*30,1200,7000); save('fire_0',loop(fr+cr*.9,1),.7)
    # a crowd running on wet tarmac, with voices inside it
    D=8; y=np.zeros((int((D+2)*SR),2)); R=rng('hd'); src=[rd(f'fantozzi/Fantozzi-footsteps/flac/Fantozzi-Stone{s}{i}.flac') for s in 'LR' for i in (1,2,3)]
    for r in range(26):
        o=R.uniform(0,.4); st_=R.uniform(.27,.38); g=R.uniform(.25,1); p=R.random(); pt=R.uniform(.7,1.0)
        while o<D+1: x=pitch(src[R.integers(6)],pt)[:int(.3*SR)]; i=int(o*SR); n=min(len(x),len(y)-i); y[i:i+n]+=x[:n,None]*[g*(1-p),g*p]; o+=st_*R.uniform(.92,1.08)
    y=y/np.abs(y).max(); Z=[rd(f'zombies/zombies/zombie-{i}.wav') for i in (2,5,8,11,14,17,20,23)]
    for k in range(26): x=filt(pitch(Z[k%8],R.uniform(.75,1.1)),hi=2600); x=x/np.abs(x).max(); i=int(R.uniform(0,D)*SR); n=min(len(x),len(y)-i); p=R.random(); y[i:i+n]+=x[:n,None]*[.28*(1-p),.28*p]
    save('horde_run_0',loop(filt(y,60,5000)[:int((D+1)*SR)],1),.9)
    t=T(4.5); y=sum(np.tanh(2*np.sin(2*np.pi*f*t)) for f in (415,520)); g=((t%1.4)<.9)*1.0; save('alarm_0',filt(verb(y*g,1,.3),200,3000),.5)
# ---------- score ----------
N={n:i for i,n in enumerate(['C','C#','D','D#','E','F','F#','G','G#','A','A#','B'])}
def hz(n): return 440*2**((N[n[:-1]]+12*(int(n[-1])+1)-69)/12)
def pad(f,d,s,bright=900,det=.004,vib=.0025):
    t=T(d); y=np.zeros(len(t)); R=rng(s)
    for v in range(6): fr=f*(1+R.uniform(-det,det))*(1+vib*np.sin(2*np.pi*R.uniform(3.8,5.6)*t+R.uniform(0,6))); ph=np.cumsum(fr)/SR+R.random(); y+=2*(ph%1)-1
    y=filt(filt(y,60),hi=bright)+.05*filt(noise(len(t),s),900,3500); a=min(d*.4,2.6); return y*np.minimum(1,t/a)*np.minimum(1,(d-t)/a)/6
def piano(f,d=5,v=1.0): t=T(d); return v*sum(np.sin(2*np.pi*f*k*np.sqrt(1+.0004*k*k)*t)*np.exp(-t*(.7+.55*k))/k**1.25 for k in range(1,9))*np.minimum(1,t/.003)
def drum(f=46,d=1.4,s='dr'): t=T(d); return np.sin(2*np.pi*(f*t+7*(1-np.exp(-t*24))/2/np.pi*2.4))*np.exp(-t*4.2)+.35*filt(noise(len(t),s),80,900)*np.exp(-t*22)
def metal(s,d=6): R=rng(s); t=T(d); return sum(np.sin(2*np.pi*R.uniform(140,2600)*t+R.random()*6)*np.exp(-t*R.uniform(.5,2.5))*R.random() for _ in range(18))*np.minimum(1,t/.8)
class Song:
    def __init__(s,d): s.y=np.zeros((int((d+6)*SR),2)); s.d=d
    def add(s,x,o,g=1,p=.5,wrap=True):
        i=int(o*SR); n=min(len(x),len(s.y)-i)
        if n>0: s.y[i:i+n]+=x[:n,None]*[np.sqrt(1-p)*g,np.sqrt(p)*g]
    def out(s,n,wet=.45,tail=3.6,hi=3600,g=.85,looped=True):
        l=verb(s.y[:,0],tail,wet,hi,'hl'+n); r=verb(s.y[:,1],tail,wet,hi,'hr'+n); y=np.stack([l,r],1); e=int(s.d*SR)
        if looped: z=y[:e].copy(); k=y[e:e*2]; z[:len(k)]+=k; y=z
        else: y=fade(y,.01,4)
        save(n,np.tanh(y/np.abs(y).max()*1.6),g)
def m_title():
    s=Song(64); 
    for i,ch in enumerate((['D2','A2','F3'],['D2','A#2','F3'],['G2','D3','A#3'],['A2','C#3','E3'],['D2','A2','D3','F3'],['A#1','F2','D3'],['G2','A#2','D3'],['A1','E2','C#3'])):
        for j,n in enumerate(ch): s.add(pad(hz(n),10,f't{i}{j}',700+j*160),i*8,.5,.3+.2*j)
    for o,n,v in ((2,'A4',.5),(4,'F4',.5),(6,'D4',.6),(12,'A#4',.4),(14,'A4',.5),(18,'D5',.4),(20,'A#4',.4),(22,'G4',.5),(28,'E4',.5),(34,'A4',.5),(36,'F4',.5),(38,'E4',.4),(39,'D4',.6),(44,'F4',.4),(46,'D4',.4),(50,'G4',.4),(52,'A#4',.4),(58,'C#4',.5)): s.add(piano(hz(n)),o,v*.55,.62)
    for k in range(4): s.add(metal(f'tm{k}'),k*16+9,.05,.2+.2*k)
    return s.out('mus_title')
def m_calm():
    s=Song(72)
    for i in range(6): s.add(pad(hz(['D2','D2','C2','D2','A#1','A1'][i]),15,f'c{i}',260,.006),i*12,.75,.5); s.add(pad(hz(['A3','G#3','G3','F3','F3','E3'][i]),14,f'ch{i}',520,.008),i*12+2,.20,.7)
    for o,n in ((7,'D4'),(9,'D#4'),(26,'A3'),(29,'G#3'),(43,'F4'),(45,'E4'),(62,'A#3')): s.add(piano(hz(n),6,.6),o,.38,.35)
    for k in range(7): s.add(metal(f'cm{k}',7),k*10+3,.045,rng(f'p{k}').random())
    return s.out('mus_calm',.6,4.5,2400)
def m_tense():
    s=Song(48); b=60/84
    for i in range(4): s.add(pad(hz('D2'),14,f'n{i}',320),i*12,.7); s.add(pad(hz(['D#4','E4','D#4','F4'][i]),13,f'na{i}',1100,.012,.006),i*12,.17,.7); s.add(pad(hz(['D4','D#4','D4','E4'][i]),13,f'nb{i}',1100,.012,.006),i*12+1,.17,.3)
    k=0
    while k*b<48:
        s.add(drum(44,1.2),k*b,.62 if k%4==0 else .25)
        if k%8==6: s.add(drum(60,.7,'d2'),k*b+b/2,.3)
        k+=1
    for q in range(int(48/(b/2))): t=T(.09); s.add(filt(noise(len(t),f'tk{q%5}'),2500,7000)*np.exp(-t*60),q*b/2,.05 if q%2 else .09,.3+.4*(q%3)/2)
    return s.out('mus_tense',.4,3,3000)
def m_chase():
    s=Song(38.4); b=60/150
    for k in range(96):
        o=k*b; bar=(k//16)%6; root=['D','D','F','D','G#','A'][bar]
        if k%4 in (0,) or k%16 in (6,11,14): s.add(drum(48,.9),o,.95)
        if k%8==4: x=filt(noise(.28*SR,f'sn{k%3}'),200,5000)*np.exp(-T(.28)*17); s.add(x,o,.55,.55)
        for h in range(4): t=T(.085); f=hz(root+'2')*(1 if h%4<2 else 1.0594 if (k%4==3) else 1); x=np.tanh(3*np.sin(2*np.pi*f*t)+.9*np.sin(2*np.pi*f*2.01*t))*np.exp(-t*16); s.add(x,o+h*b/4,.27,.35 if h%2 else .65)
    for i in range(6):
        r=['D','D','F','D','G#','A'][i]
        for j,(oc,dt) in enumerate(((3,1),(4,1.0),(4,1.0594),(5,1.0594*1.122))): s.add(pad(hz(r+str(oc))*dt,6.6,f'h{i}{j}',1700,.01,.007),i*6.4,.26,.2+.2*j)
        s.add(metal(f'cs{i}',4),i*6.4,.10,.5)
    return s.out('mus_chase',.28,1.8,4500,.92)
def m_final():
    s=Song(76.8); b=60/75
    CH=(['D2','A2','D3','F3'],['A#1','F2','D3','F3'],['F2','C3','F3','A3'],['C2','G2','E3','G3'],['G1','D2','A#2','D3'],['A#1','F2','A#2','D3'],['A1','E2','C#3','A3'],['A1','E2','C#3','E3'])
    for i in range(12):
        c=CH[i%8]
        for j,n in enumerate(c): s.add(pad(hz(n),8.4,f'f{i}{j}',900+j*300+i*60),i*6.4,.34+.012*i,.2+.2*j)
        for j,n in enumerate(c[2:]): s.add(pad(hz(n)*2,8.0,f'fh{i}{j}',2200,.006,.005),i*6.4,.05+.014*i,.35+.3*j)
    for k in range(96): 
        if k%2==0 or k>48: s.add(drum(42,1.5),k*b,.5+.004*k if k%4==0 else .22+.003*k)
        if k>32:
            for h in range(4): n=CH[(k//8)%8][h%4]; t=T(.16); f=hz(n)*2; s.add(filt(np.sign(np.sin(2*np.pi*f*t))*.5,hi=1800)*np.exp(-t*13),k*b+h*b/4,.12,.3+.13*h)
    for i,(o,n) in enumerate(((6.4,'A4'),(9.6,'F4'),(12.8,'A4'),(16,'C5'),(19.2,'G4'),(25.6,'A#4'),(28.8,'A4'),(32,'D5'),(38.4,'C#5'),(44.8,'A4'),(51.2,'D5'),(54.4,'F5'),(57.6,'C5'),(64,'E5'),(70.4,'D5'))): s.add(piano(hz(n),6),o,.35,.6); s.add(pad(hz(n),3.4,f'fl{i}',2400,.005,.006),o,.18,.45)
    return s.out('mus_final',.42,3.2,4200,.92)
def m_end():
    s=Song(56)
    for i,c in enumerate((['F2','C3','A3'],['C2','G2','E3'],['D2','A2','F3'],['A#1','F2','D3'],['F2','C3','A3'],['C2','G2','E3'],['A#1','F2','D3'],['F1','C2','A2'])):
        for j,n in enumerate(c): s.add(pad(hz(n),9,f'e{i}{j}',800+200*j),i*7,.42,.3+.2*j)
    for o,n in ((1,'A4'),(3,'C5'),(5,'F5'),(8,'E5'),(10,'C5'),(12,'G4'),(15,'F4'),(17,'A4'),(19,'D5'),(22,'D5'),(24,'C5'),(26,'A#4'),(29,'A4'),(31,'C5'),(33,'F5'),(36,'G5'),(38,'E5'),(40,'C5'),(43,'D5'),(45,'A#4'),(47,'F4'),(50,'A4'),(52,'F4')): s.add(piano(hz(n),6),o,.42,.55)
    return s.out('mus_end',.5,4,3800,looped=False)
JOBS={'sfx':[sfx],'amb':[amb],'music':[m_title,m_calm,m_tense,m_chase,m_final,m_end]}
def run(f): f(); return f.__name__
if __name__=='__main__':
    J=[f for k in JOBS for f in JOBS[k] if WHAT in ('all',k)]
    with ProcessPoolExecutor(4) as x:
        for r in x.map(run,J): print(r,'done')
