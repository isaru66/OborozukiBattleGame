"""Synthesizes every sound effect and music loop. Run: python compose.py (needs numpy and ffmpeg)."""
import subprocess, wave, os
import numpy as np
SR=44100
HERE=os.path.dirname(os.path.abspath(__file__))
rng=np.random.default_rng(7)
def T(d): return np.arange(int(SR*d))/SR
def smooth(x,n): return np.convolve(x,np.ones(n)/n,'same')
def sweep(a,b,d,k=4): 
    t=T(d); f=b+(a-b)*np.exp(-k*t/d); return np.sin(2*np.pi*np.cumsum(f)/SR)
def noise(d,n=1): return smooth(rng.uniform(-1,1,int(SR*d)),n)*n**.5
def env(d,k,a=.003): t=T(d); return np.exp(-k*t)*np.minimum(1,t/a)
def bell(f,d,k=6):
    t=T(d); return (np.sin(2*np.pi*f*t)+.4*np.sin(2*np.pi*f*2.01*t)*np.exp(-4*t)+.2*np.sin(2*np.pi*f*4.02*t)*np.exp(-9*t))*env(d,k)
def seq(notes,step,d=.5,k=7):
    out=np.zeros(int(SR*(step*len(notes)+d)))
    for i,f in enumerate(notes):
        b=bell(f,d,k); s=int(SR*step*i); out[s:s+len(b)]+=b
    return out
def write(path,x,peak=.8):
    x=x/np.abs(x).max()*peak; ch=1 if x.ndim==1 else 2
    with wave.open(path,'wb') as w:
        w.setnchannels(ch); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes())
def air(d,n0,k): # whoosh
    t=T(d); return noise(d,n0)*np.sin(np.pi*np.minimum(1,t/d))**2*np.exp(-k*t)
fx={
 'swing':(air(.17,9,3),.34),
 'heavy_swing':(air(.3,20,2)+.15*sweep(260,90,.3)*env(.3,8),.45),
 'hit':(noise(.13,4)*env(.13,42)+.8*sweep(420,110,.13)*env(.13,26),.55),
 'thud':(noise(.24,9)*env(.24,24)+1.1*sweep(300,62,.24)*env(.24,13),.68),
 'slam':(noise(.42,14)*env(.42,14)+1.4*sweep(260,44,.42,7)*env(.42,8)+.3*noise(.42,2)*env(.42,45),.8),
 'boom':(noise(.95,30)*env(.95,6)+1.5*sweep(190,34,.95,7)*env(.95,4),.88),
 'hurt':(np.sign(sweep(330,120,.24))*.35*env(.24,12)+noise(.24,10)*env(.24,22),.55),
 'pop':(sweep(240,900,.16)*env(.16,16)+.5*noise(.16,3)*env(.16,30),.42),
 'coin':(seq([1319,1976],.06,.3,14),.26),
 'pickup':(seq([784,988,1319],.055,.35,10),.4),
 'level':(seq([523,659,784,1047,1319,1568],.085,.9,4),.55),
 'ready':(seq([880,1175,1760],.07,.8,5),.45),
 'burst':(noise(.7,12)*np.linspace(0,1,int(SR*.7))**2*.8+sweep(110,1100,.7,-2)*np.linspace(0,.5,int(SR*.7)),.6),
 'menu':(bell(880,.13,24),.28),
 'deny':(np.sign(np.sin(2*np.pi*150*T(.14)))*env(.14,18),.2),
 'dodge':(air(.2,5,1)*1.0,.3),
 'clear':(seq([523,523,523,659,784,1047],.13,1.2,3),.55),
 'star':(bell(1568,.45,9)[:int(SR*.42)]+1.2*noise(.42,12)*env(.42,14)+sweep(300,60,.42)*env(.42,10),.55),
}
for k,(x,p) in fx.items(): write(f'{HERE}/{k}.wav',x,p)

def hz(m): return 440*2**((m-69)/12)
SCALES={'major':[0,2,4,5,7,9,11],'minor':[0,2,3,5,7,8,10],'dorian':[0,2,3,5,7,9,10]}
def track(name,bpm,root,scale,chords,melody,lead,drums,feel=2,transpose=0,pad=.5):
    """chords: one scale degree per bar; melody: per-bar strings, one char per eighth ('.' rest, '-' hold)."""
    beat=60/bpm; eighth=beat/2; bars=len(chords); per=len(melody[0]); total=int(SR*eighth*per*bars)
    L=np.zeros(total); R=np.zeros(total)
    def add(at,x,g,pan=0):
        i=(int(at*SR)+np.arange(len(x)))%total   # tails wrap so the loop is seamless
        np.add.at(L,i,x*g*(1-max(0,pan))); np.add.at(R,i,x*g*(1+min(0,pan)))
    s=SCALES[scale]; root+=transpose
    def note(d,o=0): return hz(root+12*(o+d//7)+s[d%7])
    def pluck(f,d):
        t=T(d); return sum(np.sin(2*np.pi*f*n*t)/n*np.exp(-(3+2*n)*t) for n in range(1,7))*np.minimum(1,t*300)
    def flute(f,d):
        t=T(d+.08); v=1+.006*np.sin(2*np.pi*5.2*t)*np.minimum(1,t*3)
        p=2*np.pi*np.cumsum(f*v)/SR; e=np.minimum(1,t/.03)*np.minimum(1,(d+.08-t)/.08)
        return (np.sin(p)+.28*np.sin(2*p)+.1*np.sin(3*p))*e
    def reed(f,d):
        t=T(d+.05); v=1+.005*np.sin(2*np.pi*5.8*t); p=2*np.pi*np.cumsum(f*v)/SR
        e=np.minimum(1,t/.012)*np.minimum(1,(d+.05-t)/.05)*(.6+.4*np.exp(-5*t))
        return sum(np.sin(n*p)/n for n in (1,2,3,4,5,7))*.7*e
    def chime(f,d): return bell(f,d+1.0,3.2)
    voice={'pluck':pluck,'flute':flute,'reed':reed,'chime':chime}[lead]
    for b,c in enumerate(chords):
        t0=b*per*eighth
        tri=[c,c+2,c+4]
        for j,d in enumerate(tri):                         # soft pad
            dur=per*eighth; t=T(dur+.3); f=note(d,0); e=np.minimum(1,t/.18)*np.minimum(1,(dur+.3-t)/.3)
            add(t0,(np.sin(2*np.pi*f*t)+np.sin(2*np.pi*f*1.004*t)+.3*np.sin(4*np.pi*f*t))*e,.045*pad,(-.5,0,.5)[j])
        for e8 in range(per):                              # arpeggio and bass
            add(t0+e8*eighth,pluck(note(tri[[0,1,2,1][e8%4]],1),.45),.055*pad*2,.45 if e8%2 else -.45)
            if feel==1 or e8%feel==0:
                bd=c if e8%4<3 else c+4
                t=T(eighth*1.5); f=note(bd,-2)
                add(t0+e8*eighth,(np.sin(2*np.pi*f*t)+.5*np.sin(4*np.pi*f*t)+.2*np.sin(6*np.pi*f*t))*env(eighth*1.5,5,.006),.2)
        line=melody[b%len(melody)]; i=0
        while i<per:
            ch=line[i]
            if ch in '.-': i+=1; continue
            n=1
            while i+n<per and line[i+n]=='-': n+=1
            d=int(ch,36); f=note(d,1); x=voice(f,n*eighth*.95)
            add(t0+i*eighth,x,.15); add(t0+i*eighth+eighth*1.5,x,.032,.6); i+=n
        for e8 in range(per):
            at=t0+e8*eighth
            kick,snare,hat=[ch[e8%len(ch)]=='x' for ch in drums]
            if kick: add(at,sweep(150,42,.22,7)*env(.22,14),.42)
            if snare: add(at,noise(.16,2)*env(.16,24)+.5*sweep(240,150,.16)*env(.16,22),.17)
            if hat: add(at,np.diff(rng.uniform(-1,1,int(SR*.06)+1))*env(.06,75),.05,.3)
    x=np.stack([L,R],1); x=np.tanh(x*1.15); tmp=f'{HERE}/{name}.tmp.wav'; write(tmp,x,.72)
    subprocess.run(['ffmpeg','-y','-v','error','-i',tmp,'-c:a','libvorbis','-q:a','4',f'{HERE}/{name}.ogg'],check=True); os.remove(tmp)

track('title',92,60,'major',[0,5,3,4,0,5,1,4],
  ['4---2-','5--4--','3-4-5-','4-----','7---4-','5-4-2-','3---1-','1-----'],'chime',('......','......','......'),3,pad=1)
track('orchard',132,55,'major',[0,3,4,0,5,3,1,4,0,3,4,0,3,4,0,4],
  ['4.4.5.4.','2---0.2.','3.3.4.3.','2-------','5.5.7.5.','4---2.4.','3.4.3.1.','1---..4.',
   '7.7.8.7.','5---4.5.','6.5.4.6.','7---4...','5.5.4.3.','4.6.8.6.','7-------','..4.5.6.'],'flute',('x...x...','..x...x.','xxxxxxxx'))
track('bridge',118,57,'dorian',[0,3,0,6,0,3,4,0,2,3,0,6,2,3,4,4],
  ['0-2-4---','5-4-3---','2-4-7---','6-----4-','7-6-4-2-','3---5-3-','4---1---','0-------',
   '4-6-8---','7-5-3---','4---2-0-','1---6---','8-9-8-6-','7---5-7-','8---6---','4---....'],'pluck',('x..x..x.','....x...','x.xxx.xx'))
track('tower',104,57,'minor',[0,0,5,5,3,3,4,4,0,2,5,6,3,1,4,4],
  ['7-..4-..','2-..4---','5-..7-..','9-..7---','3-5-7-5-','a---9---','8-----6-','4-------',
   '7-9-b---','9-8-6---','7-5-c---','b---8---','a-9-7---','8-5-3---','4---6---','8---....'],'chime',('x.....x.','....x...','x.x.x.x.'),4)
BOSS=[0,0,5,6,0,0,3,4,2,6,5,4,3,5,6,4]
LINE=['7.7-6.4.','7.7-9.7.','c--b9-7-','8-----6.','7.7-6.4.','b--a9-7-','a.9.7.5.','8-6-4---',
  'b-9-b-d-','d--c8---','c-9-7-9-','b---8-6-','a.a.9.7.','9.9.7.5.','8-9-a-b-','b---4.6.']
track('boss',150,52,'minor',BOSS,LINE,'reed',('x..xx...','..x...x.','xxxxxxxx'),1,pad=.8)
track('fury',168,52,'minor',BOSS,LINE,'reed',('x.xxx.x.','..x..xx.','xxxxxxxx'),1,2,pad=.9)
