#!/usr/bin/env python3
"""check.py [PORT [MODEL]] : the rules of the game, tried out in VICE."""
import sys,time
from lab import Game,L
port=int(sys.argv[1]) if len(sys.argv)>1 else 6540; model=sys.argv[2] if len(sys.argv)>2 else 'c16'
bad=[]
def ok(name,c): print(model,'ok  ' if c else 'FAIL',name,flush=True); c or bad.append(name)
g=Game(port=port,model=model)
def until(f,n=400):
    for _ in range(n):
        if f(): return True
        g.step()
    return False
def tile(x,y): b=g.mem(0x200+y*64+x//2,0x200+y*64+x//2)[0]; return b&15 if x&1 else b>>4
def place(x,y): g.poke(L['hx'],[x&255,x>>8]); g.poke(L['hy'],[y]); g.poke(L['hvy'],[0]); g.poke(L['hvx'],[0])
try:
    g.step(10); ok('title',g.b('mode')==0); g.start(); ok('fire starts the game',g.b('mode')==1 and g.b('lives')==4)
    x=g.w('hx'); g.joy(8); g.step(10); g.joy(0); ok('right, port 1',g.w('hx')>x)
    x=g.w('hx'); g.joy(4,1); g.step(30); g.joy(0,1); ok('left, port 2',g.w('hx')<x)
    y=g.b('hy'); g.step(15); g.joy(1); g.step(12); g.joy(0); ok('up jumps',g.b('hy')<y-20); g.step(50)
    # the snuffer of the first street stands at column 23
    place(100,108); ok('foe about',until(lambda:g.b('ft') or g.b('ft',1) or g.b('ft',2)))
    s=next(i for i in range(3) if g.b('ft',i)==1); fx=lambda:g.b('sxl',s)|g.b('sxh',s)<<8
    g.poke(L['inv'],[0]); place(fx(),g.b('sy',s)-30); until(lambda:g.b('ft',s)!=1,80); ok('stamping on a foe',g.b('ft',s) in(0,6) and g.b('mode')==1)
    g.step(80); g.poke(L['inv'],[200]); g.poke(L['foes'],[23]); g.poke(L['si'],[0]); until(lambda:1 in[g.b('ft',i) for i in range(3)])
    s=next(i for i in range(3) if g.b('ft',i)==1)
    place(fx()-16,108); g.poke(L['inv'],[200]); g.poke(L['face'],[0]); g.poke(L['spt'],[0]); g.step(2); g.joy(16); g.step(2); g.joy(0); until(lambda:g.b('ft',s)!=1,60); ok('spark hits a foe',g.b('ft',s)in(0,6))
    g.poke(L['inv'],[200]); g.step(50); place(8*8,108); g.poke(L['face'],[0]); g.step(3); g.joy(16); g.step(2); g.joy(0); until(lambda:tile(10,7)==7,60); ok('spark lights a lantern',tile(10,7)==7 and g.b('lit')==1)
    g.poke(L['ckx'],[3,7]); g.poke(L['mode'],[5]); g.step(3); g.poke(L['foes'],[14]); g.poke(L['si'],[0]); g.poke(L['inv'],[255]); ok('snuffer puts it out',until(lambda:tile(10,7)==6,1500) and g.b('lit')==0)
    s=next(i for i in range(3) if g.b('ft',i)==1)
    g.poke(L['inv'],[0]); place(fx(),108); until(lambda:g.b('mode')==2,60); ok('a foe costs a life',g.b('mode')==2)
    n=g.b('lives'); ok('and on again',until(lambda:g.b('mode')==1) and g.b('lives')==n-1); g.step(20)
    g.poke(L['motes'],[0x31]); place(12*8,90); ok('fifty motes, one life',until(lambda:g.b('lives')==n,60))
    g.poke(L['lives'],[1]); g.poke(L['inv'],[0]); place(24*8+4,120); until(lambda:g.b('mode')==2,100); ok('water',g.b('mode')==2)
    sc=g.mem(L['score'],L['score']+2)
    ok('game over',until(lambda:g.b('lives')==0,300)); g.step(20); g.shot('/tmp/c%d_over.png'%port,1)
    ok('the hero is out of sight',g.b('hy')==168)
    ok('title again',until(lambda:g.b('mode')==0,400)); g.step(20); g.shot('/tmp/c%d_title.png'%port,1)
    ok('best score kept',g.mem(L['hiscore'],L['hiscore']+2)==sc and sc!=b'\0\0\0')
    g.start(); ok('second game',g.b('mode')==1 and g.b('lives')==4 and g.b('lit')==0 and g.mem(L['score'],L['score']+2)==b'\0\0\0')
    g.poke(L['level'],[5]); g.poke(L['mode'],[4]); g.step(60); g.shot('/tmp/c%d_end.png'%port,1)
    ok('the end, then the title',until(lambda:g.b('mode')==0,900))
finally: g.quit()
sys.exit(bool(bad))
