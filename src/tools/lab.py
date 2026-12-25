"""Labels of the last build, and a machine with the game running in it."""
import os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from vmon import Vice
SRC=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')
L={}
for l in open(SRC+'/build/game.lbl'):
    k,_,x=l.partition('='); x=x.strip()
    try: L[k.strip()]=eval(x.replace('$','0x'),{},L)
    except Exception: pass                  # (a list or a text)
class Game(Vice):
    def __init__(s,port=6502,model='c16',warp=True,prg=SRC+'/../dist/gilded-gloaming.prg'):
        super().__init__(['-autostartprgmode','1','-autostart',os.path.abspath(prg)],port=port,model=model,warp=warp)
        s.s.settimeout(90); k=s.bp(L['title1']); s.run_to_stop(); s.bpdel(k); s.k=s.bp(L['frame'])
    def b(s,n,d=0): return s.mem(L[n]+d,L[n]+d)[0]
    def w(s,n): m=s.mem(L[n],L[n]+1); return m[0]|m[1]<<8
    def step(s,n=1):
        for _ in range(n): s.run_to_stop()
    def start(s,level=0):
        s.step(20); s.joy(16); s.step(2); s.joy(0)
        if level: s.poke(L['level'],[level-1]); s.poke(L['mode'],[4])
        s.step(3)
