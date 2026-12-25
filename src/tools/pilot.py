#!/usr/bin/env python3
"""pilot.py plan|back|traps|fly LEVEL.. : proves that a level can be finished, by finishing it.
A copy of the hero's movement (see walk in game.asm) is searched for the
quickest way to the nearest dark lantern, and in the end to the gate.  The way
found is then played in VICE through the joystick port, picture by picture, and
the two heroes are compared.  Foes cannot hurt the hero in this test.
SECS=seconds before it gives up, REC=directory for pictures."""
import sys,time,os
from collections import Counter
from heapq import heappush,heappop
from lab import Game,L
import levels
U,D,LE,R=1,2,4,8
PROP=[0,1,1,2,1,0,0,0,0,0,0,0,2,0,0,1]
s8=lambda v:v-256 if v>127 else v
class Hero:                                   # x xf vx y yf vy coy jbuf jmpd onpl up lift
    __slots__='x xf vx y yf vy coy jbuf jmpd onpl up lift'.split()
    def copy(s):
        h=Hero.__new__(Hero)
        for k in Hero.__slots__: setattr(h,k,getattr(s,k))
        return h
def tri(t): t&=127; return t if t<64 else 127-t
class World:
    def __init__(s,m,foes): s.m=m; s.lifts=[f for f in foes if f[2]>=4]; s.phase={}
    def tile(s,x,y):
        ty=y>>4; tx=x>>3
        if ty>9: return 0
        return 2 if tx>127 else s.m[ty][tx]
    def lift(s,i,t):
        x,y,k=s.lifts[i]; t-=(t-s.phase.get(i,0))%3
        return (x*8+(tri(t)>>1),y*16) if k==4 else (x*8,y*16+tri(t))
    def solid(s,x,y): return PROP[s.tile(x,y)]&1
    def wall(s,x,y): return s.solid(x,y+1) or s.solid(x,y+10) or s.solid(x,y+19)
    def step(s,h,inp,t):
        """one picture; returns None (dead) or the set of tiles touched"""
        up=inp&U
        if up and not h.up: h.jbuf=6
        h.up=up
        if h.jbuf: h.jbuf-=1
        v=h.vx
        if inp&LE: v=max(-64,v-5)
        elif inp&R: v=min(64,v+5)
        elif v>0: v=max(0,v-6)
        elif v<0: v=min(0,v+6)
        h.vx=v; f=h.xf+v
        if f<0:
            h.xf=f+64
            if h.x==0 or s.wall(h.x,h.y): h.vx=h.xf=0
            else: h.x-=1
        elif f>=64:
            h.xf=f-64
            if s.wall(h.x+7,h.y): h.vx=h.xf=0
            else: h.x+=1
        else: h.xf=f
        if h.jbuf and h.coy: h.vy=-66; h.jbuf=h.coy=h.lift=0; h.jmpd=1
        if not up and h.jmpd and h.vy<-24: h.vy=-24
        h.vy=min(80,h.vy+3)
        if h.onpl and inp&D: h.y+=2
        feet=h.y+20; h.onpl=0; ground=0
        p=h.y*16+(h.yf>>4)+h.vy; h.y=p>>4; h.yf=(p&15)<<4
        if h.vy<0:
            if h.y<0: h.y=0; h.vy=h.yf=0
            elif s.solid(h.x+1,h.y) or s.solid(h.x+6,h.y): h.y=(h.y&~15)+16; h.vy=h.yf=0
        else:
            for dx in (1,6):
                ty=s.tile(h.x+dx,h.y+20); k=PROP[ty]; top=(h.y+20)&~15
                if k&1 or (k&2 and top>=feet):
                    if ty in(3,12): h.onpl=1 if not ground or h.onpl else 0
                    else: h.onpl=0
                    h.y=top-20; ground=1
            if ground: h.vy=h.yf=h.jmpd=h.lift=0; h.coy=5
            else:
                h.lift=0
                for i in range(len(s.lifts)):
                    lx,ly=s.lift(i,t-1)
                    if abs(h.x-lx)<7 and h.y+20>=ly and ly+4>=feet:
                        h.y=ly-20; h.vy=h.yf=h.jmpd=0; h.coy=5; h.lift=i+1; ground=1; break
        if not ground and h.coy: h.coy-=1
        if h.y>=152: return None
        got=set()
        for dy in (5,17):
            y=h.y+dy; ty=s.tile(h.x+3,y)
            if ty in(6,10): got.add(((h.x+3)>>3,y>>4))
            if ty==8 and y&15>=6: return None
            if ty==9 and y&15>=6 and h.vy>=0: h.vy=-92; h.jmpd=h.coy=0
        if h.lift:
            a,b=s.lift(h.lift-1,t-1),s.lift(h.lift-1,t); h.x+=b[0]-a[0]
            if b[1]!=a[1]: h.y=b[1]-20
        return got
REC=os.environ.get('REC')                     # a directory: keep every picture
ACT=[R,0,LE,R|U,U,LE|U,D]
def search(w,h0,t0,goals,limit=20000000):
    far=lambda h:min(max(abs(h.x+3-x*8-4)-4,0) for x,y in goals)*1.2     # best first
    q=[(0,0,(h0,t0,None))]; seen=set(); n=no=0
    while q:
        node=heappop(q)[2]; h,t,_=node
        for a in ACT:
            g=h.copy(); ok=1; path=0
            for i in range(4):
                r=w.step(g,a,t+i+1)
                if r is None: ok=0; break
                if r&goals:
                    out=[a]*(i+1); m=node
                    while m[2]: out=[m[2][1]]*4+out; m=m[2][0]
                    return out,(r&goals).pop(),g,t+i+1
            n+=4
            if not ok: continue
            k=(g.x>>1,g.y>>2,g.vy>>4,g.vx>>5,g.coy>0,g.lift,((t+4)&127)>>4 if w.lifts and any(abs(g.x-l[0]*8-16)<110 for l in w.lifts) else 0)
            if k in seen: continue
            seen.add(k); no+=1; heappush(q,(t+4-t0+far(g),no,(g,t+4,(node,a))))
        if n>limit: break
    return None
def world(i):
    m,foes,start,n=levels.parse(levels.LEVELS[i][1]); w=World(m,foes)
    h=Hero.__new__(Hero)
    for k in Hero.__slots__: setattr(h,k,0)
    h.x=start[0]*8; h.y=start[1]*16-4
    lamps={(x,y) for y in range(10) for x in range(128) if m[y][x]==6}
    gate=next((x,y) for y in range(10) for x in range(128) if m[y][x]==10)
    return w,h,lamps,gate
def plan(i):
    """without the emulator: can it be done?"""
    w,h,lamps,gate=world(i); t=0; name=levels.LEVELS[i][0]
    while 1:
        r=search(w,h,t,lamps or {gate})
        if not r: print(name,'STUCK at',h.x>>3,h.y>>4,'left',sorted(lamps) or gate,flush=True); return False
        path,g,h,t=r
        if not lamps: print(name,'can be done in %d s'%(t//50),flush=True); return True
        print(name,g,t,flush=True) if '-v' in sys.argv else None
        lamps.discard(g); w.m[g[1]][g[0]]=7
def back(i):
    """can the hero always go back?  A snuffer may put any lantern out again"""
    w,h,lamps,gate=world(i); t=0; bad=[]
    h.x,h.y=gate[0]*8-10,gate[1]*16-4
    for g in sorted(lamps,reverse=True):
        r=search(w,h,t,{g},4000000)
        if r: h,t=r[2],r[3]
        else: bad.append((g,(h.x>>3,h.y>>4)))
    print(levels.LEVELS[i][0],'backwards:',bad or 'every lantern can be reached',flush=True)
def traps(i):
    """is there a lantern within reach of every place where the hero can stand?"""
    w,_,lamps,gate=world(i); bad=[]
    for x in range(127):
        for y in range(2,10):
            if PROP[w.tile(x*8,y*16)] and not any(PROP[w.tile(x*8,z*16)]&1 or w.tile(x*8,z*16)==8 for z in (y-1,y-2)):
                h=world(i)[1]; h.x,h.y=x*8,y*16-20
                if not search(w,h,0,lamps,400000): bad.append((x,y))
    print(levels.LEVELS[i][0],'traps:',bad or 'none',flush=True)
def fly(i):
    """in VICE"""
    name=levels.LEVELS[i][0]; w,_,lamps,gate=world(i); t0=time.time()
    g=Game(port=6520+i)
    try:
        g.start(i); path=[]; n=re=0; slow=0; f0=0; hist=Counter(); falls=Counter(); shots=set(a for a in sys.argv if a.startswith('shot'))
        while time.time()-t0<float(os.environ.get('SECS','75')):
            z=g.mem(0,0xff); b=lambda k,d=0:z[L[k]+d]
            f0=b('frames')
            if b('mode')==2:                                  # fell in the water: again
                falls[b('hx')+256*b('hx',1)>>3]+=1; g.joy(0); g.poke(L['lives'],[5])
                while g.b('mode')==2: g.step(5)
                continue
            if b('mode')!=1: break
            s=Hero.__new__(Hero); s.x=b('hx')|b('hx',1)<<8; s.xf=b('hxf'); s.vx=s8(b('hvx')); s.y=s8(b('hy')) if b('hy')>200 else b('hy')
            s.yf=b('hyf'); s.vy=s8(b('hvy')); s.coy=b('coy'); s.jbuf=b('jbuf'); s.jmpd=b('jmpd'); s.onpl=b('onpl'); s.up=b('inp')&1; s.lift=0
            tick=b('tick')
            m=g.mem(0x200,0x47f)
            w.m=[[m[y*64+x//2]>>4 if x%2==0 else m[y*64+x//2]&15 for x in range(128)] for y in range(10)]
            lamps={(x,y) for y in range(10) for x in range(128) if w.m[y][x]==6}
            for sl in range(3):
                if b('ft',sl) in(4,5):
                    fx=g.mem(L['foes']+b('fidx',sl),L['foes']+b('fidx',sl))[0]&127
                    for k,l in enumerate(w.lifts):
                        if l[0]==fx:
                            w.phase[k]=tick-(b('fturn')-sl)%3
                            if b('onlift')==sl+1: s.lift=k+1
            r=search(w,s,tick,lamps or {gate})
            if not r and not s.coy:                      # missed: start again
                g.joy(0)
                while g.b('mode')==1 and not g.b('coy'): g.step(2)
                continue
            if not r: print(name,'pilot is lost at',s.x>>3,s.y>>4,sorted(lamps),{k:getattr(s,k) for k in Hero.__slots__},'tick',tick,w.phase); break
            path=list(r[0]); re+=1; h=s
            while path:                                  # follow it until reality differs
                a=path.pop(0); g.joy(a); 
                if n%64==0 or REC: g.poke(L['inv'],[3 if REC else 200])
                if REC: g.shot(REC+'/%05d.png'%n,1)
                g.step(); n+=1; tick+=1; w.step(h,a,tick)
                z=g.mem(0,0xff); x=z[L['hx']]|z[L['hx']+1]<<8; y=z[L['hy']]; f=z[L['frames']]; hist[(f-f0)&255]+=1; f0=f
                if (x,y)!=(h.x,h.y&255) or z[L['mode']]!=1: break
        print(name,'finished' if g.b('mode')in(3,4) else 'NOT FINISHED','- mode',g.b('mode'),'lit %d/%d'%(g.b('lit'),g.b('lnum')),'frames per picture',dict(hist),'plans',re,'falls at',dict(falls),'score',g.mem(L['score'],L['score']+2).hex(),flush=True)
    finally: g.quit()
if __name__=='__main__':
    for a in sys.argv[2:]:
        if a.isdigit(): {'plan':plan,'back':back,'traps':traps,'fly':fly}[sys.argv[1]](int(a)-1)
