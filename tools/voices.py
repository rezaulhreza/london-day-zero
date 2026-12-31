"""Dialogue script and voice renderer (Kokoro TTS, British voices).
usage: voices.py MODEL.onnx VOICES.bin OUT_DIR [part parts]"""
import sys,os,json
C={'NIA':('bf_emma',1.06,1.0),'FRANK':('bm_george',.94,.90),'PRIYA':('bf_isabella',1.02,1.0),'TOM':('bm_fable',1.10,1.09),'ROURKE':('bm_lewis',1.06,.97),'BROADCAST':('bm_daniel',.92,1.0)}
R='radio'
L=[
('bc1','BROADCAST',"This is an emergency broadcast from His Majesty's Government. It is day fourteen. A final evacuation flight will leave from Westminster Bridge at five forty this morning. There will be no further flights.",R),
('bc2','BROADCAST',"Stay indoors after dark. Do not approach the infected. Do not attempt to help the infected, even if you know them.",R),
('bc3','BROADCAST',"No rescue is planned for your area. Stay quiet, stay hidden, and stay alive until morning.",R),
('bc4','BROADCAST',"All residents of Lambeth and Southwark. Infected groups are moving towards your position. Lock every door. Good luck.",R),
('n1_1','NIA',"Hello? Is anyone on this channel? If you can hear me, pick up. Please.",R),
('n1_2','NIA',"You're alive. Right. Okay. I'm Nia. Nia Okafor. I'm an engineer, down at Marsh Gate station.",R),
('n1_3','NIA',"They're flying one last helicopter out. Westminster Bridge, twenty to six this morning. After that, London's closed.",R),
('n1_4','NIA',"Come to me, and I can get us most of the way underground. Take something heavy with you. And keep quiet. They hear everything.",R),
('n1_5','NIA',"Stairwells are bad. Stay low, and don't run unless you mean it.",R),
('n2_1','NIA',"You're outside? Good. Keep off the middle of the road. They look slow. Then they see you, and they're not.",R),
('n2_2','NIA',"There's a Fairway supermarket on Marsh Lane. Get some food and water. Batteries too, if there are any left.",R),
('n2_3','NIA',"Cut through the yard beside the Fairway. It brings you out on Bridge Road, facing the station.",R),
('n2_4','NIA',"I've got you on the station camera. There are a lot of them between us. Pick your moment.",R),
('n2_5','NIA',"That scream? That's one of them calling the others. Move!",R),
('n3_1','NIA',"I'm in the staff room, at the bottom of the escalators. The ones down here are asleep. Mostly.",R),
('n3_2','NIA',"You actually came. Sorry. I'd shake your hand, but, you know. You're not bitten? Good.",''),
('n3_3','NIA',"The tunnel shutter's electric, and the supply's blown a fuse. That one there should fit. The switch is at the far end of the platform.",''),
('n3_4','NIA',"Power on means lights on, and lights on means they wake up. The second you throw it, we run for the tunnel.",''),
('n3_5','NIA',"That's done it! The shutter's opening. Go, go, go!",''),
('n3_6','NIA',"Up the stairs. The car park brings us out on Baylis Street.",''),
('n3_7','NIA',"Fresh air. Well, fresh-ish. There are people holed up in a pub near here. The Lamplighter. They've got a nurse.",''),
('f4_1','FRANK',"Hold it there! Hands where I can see them. Is either of you bitten?",''),
('n4_1','NIA',"No, Frank. It's Nia. From the station. We talked on the radio.",''),
('f4_2','FRANK',"Nia? Bloody hell, girl. Get in, get in. And shut that door.",''),
('p4_1','PRIYA',"I'm Priya. I was in A and E at Saint Thomas's. I've got bandages, and not much else.",''),
('t4_1','TOM',"Is it true, about the helicopter? My mum's meant to be at the bridge.",''),
('p4_2','PRIYA',"Frank won't tell you, so I will. He was bitten on Tuesday. He's burning up. Antibiotics would buy him a day.",''),
('f4_3','FRANK',"Don't you go risking your neck for an old publican.",''),
('p4_3','PRIYA',"The army left a medical camp by the river, at the end of Bridge Road. If there's anything left, it's there.",''),
('p4_4','PRIYA',"You found them. Oh, thank God. Is that for Frank, or are you keeping it?",''),
('f4_4','FRANK',"I don't know what to say. Your drinks are free. For life. However long that is.",''),
('p4_5','PRIYA',"I see. I'll make him comfortable, then. I won't tell him you had a choice.",''),
('t4_2','TOM',"They're outside. Oh God. There's loads of them.",''),
('f4_5','FRANK',"Get those windows boarded! Nobody breaks into my pub!",''),
('n4_2','NIA',"It's thinning out. Back door, now! There's a railway arch on The Cut. We can hide there.",''),
('f4_6','FRANK',"Go on, the lot of you. I'll hold the bar. I always lock up last.",''),
('n4_3','NIA',"This is it. Lock the door. Rest a minute. It's the last quiet we'll get.",''),
('n5_1','NIA',"It's gone half past five. The bridge is straight ahead. Once that helicopter starts up, everything in London will hear it.",''),
('r5_1','ROURKE',"Any survivors, this is Captain Rourke. We are on the ground, west side of Westminster Bridge. We lift at five forty. We cannot wait.",R),
('n5_2','NIA',"Listen. Can you hear that? Footsteps. Don't look back. Run!",''),
('t5_1','TOM',"They're right behind us!",''),
('r5_2','ROURKE',"I see you! Keep moving! Do not stop on the bridge!",R),
('r5_3','ROURKE',"Two minutes! Whoever is here gets a seat!",R),
('r5_4','ROURKE',"One minute! Get in, or get left!",R),
('r5_5','ROURKE',"Is that everyone? Right. Get in. Get in!",''),
('r5_6','ROURKE',"Stop there. Look at your eyes. I'm sorry. I can't let you on this aircraft.",''),
('e_all','NIA',"We never found out how many people were left in the city. I only know how many were in that helicopter. All of us.",''),
('e_some','NIA',"There were empty seats. Nobody sat in them. Nobody said anything until we were over the sea.",''),
('e_alone','ROURKE',"One survivor recovered from Westminster. Name of Sam. They haven't spoken yet. I haven't asked.",R),
('e_left','NIA',"I watched the bridge until the fog took it. You were still standing there. You waved.",''),
('nia_follow','NIA',"Right behind you.",''),('nia_stay','NIA',"Fine. Don't be long.",''),('nia_fear','NIA',"There's too many of them!",''),('nia_hurt','NIA',"I'm hurt! It's all right. Keep going.",''),('nia_behind','NIA',"Behind you!",''),('nia_good','NIA',"Nice one.",''),('nia_bleed','NIA',"You're bleeding. Sort it out before they smell it.",''),('nia_torch','NIA',"Your torch is going.",''),('nia_quiet','NIA',"Quiet. There's one close.",''),
('frank_follow','FRANK',"Lead on. I'm not as slow as I look.",''),('frank_stay','FRANK',"I'll mind the door.",''),('frank_fear','FRANK',"Get back, you filthy animals!",''),('frank_hurt','FRANK',"Agh! It's nothing. I've had worse on a Friday night.",''),
('priya_follow','PRIYA',"I'm with you.",''),('priya_stay','PRIYA',"All right. Please come back.",''),('priya_fear','PRIYA',"They're too close! They're too close!",''),('priya_hurt','PRIYA',"I'm bleeding. I can walk. I can walk.",''),('priya_heal','PRIYA',"Hold still. This will sting.",''),
('tom_follow','TOM',"Okay. Okay, I'm coming.",''),('tom_stay','TOM',"You're coming back, though? Right?",''),('tom_fear','TOM',"I can't do this. I can't do this!",''),('tom_hurt','TOM',"It got me! It got me!",''),
('d_tom','NIA',"Tom. No. No, no. He was just a kid.",''),('d_priya','NIA',"Priya's gone. We can't help her. We have to keep moving.",''),('d_frank','NIA',"Oh, Frank. You stubborn old man.",''),('d_nia','PRIYA',"Nia's dead. Don't stop. She'd want us to run.",''),
]
def main():
    m,v,out=sys.argv[1:4]; part,parts=(int(sys.argv[4]),int(sys.argv[5])) if len(sys.argv)>5 else (0,1)
    os.makedirs(out,exist_ok=True)
    if part==0: json.dump({i:dict(who=w,text=t,**({'radio':True} if r else {})) for i,w,t,r in L},open(out+'/lines.json','w'),indent=0,ensure_ascii=False)
    import numpy as np,soundfile as sf
    from kokoro_onnx import Kokoro
    k=Kokoro(m,v)
    only=os.environ.get('ONLY','').split()
    for n,(i,w,t,r) in enumerate(L):
        if only and i not in only: continue
        if n%parts!=part: continue
        vo,sp,pi=C[w]; x,sr=k.create(t.replace('Baylis','Bay-liss'),voice=vo,speed=sp/pi,lang='en-gb'); x=np.asarray(x,float)
        if pi!=1: q=int(len(x)/pi); x=np.interp(np.arange(q)*pi,np.arange(len(x)),x)
        a=np.where(np.abs(x)>.01)[0]; x=x[max(0,a[0]-600):a[-1]+1800]; x=np.tanh(x/np.abs(x).max()*1.5)*.88
        with sf.SoundFile(f'{out}/{i}.ogg','w',sr,1,format='OGG',subtype='VORBIS') as f:
            for j in range(0,len(x),20000): f.write(x[j:j+20000].astype('f4'))
    print('part',part,'done')
main()
