#!/usr/bin/env python3
"""tune.py OUT : the waltz.  A bar has 12 steps; notes are written NAME:STEPS."""
import sys
NOTES=['A','A#','B','C','C#','D','D#','E','F','F#','G','G#']
def num(s):                                 # A2 = 1
    n,o=s[:-1],int(s[-1]); k=NOTES.index(n); return 1+k+12*(o-(2 if k<3 else 3))
def f(c): return 1024-110840.45/c
N=[round(f(110*2**(i/12))) for i in range(37)]
BARS={
 'a1':'A4:4 D5:4 F5:4','a2':'E5:6 D5:2 C#5:4','a3':'D5:4 A#4:4 G4:4','a4':'A4:10 G4:2',
 'a5':'F4:4 A4:4 D5:4','a6':'F5:6 E5:2 D5:4','a7':'C#5:4 E5:4 A4:4','a8':'D5:12',
 'b1':'C5:4 F5:6 G5:2','b2':'E5:8 C5:4','b3':'D5:4 F5:6 A5:2','b4':'G5:4 F5:4 D5:4',
 'b5':'C5:4 F5:4 A5:4','b6':'G5:8 E5:4','b7':'C#5:4 E5:4 G5:4','b8':'E5:8 A4:4',
 'c1':'D4:2 F4:2 A4:2 D5:2 A4:2 F4:2','c2':'C#4:2 E4:2 A4:2 C#5:2 A4:2 E4:2',
 'c3':'G4:2 A#4:2 D5:2 G5:2 D5:2 A#4:2','c4':'F4:2 A4:2 C5:2 F5:2 C5:2 A4:2',
 'c5':'A#3:2 D4:2 F4:2 A#4:2 F4:2 D4:2','c6':'C4:2 E4:2 G4:2 C5:2 G4:2 E4:2',
}
#    bar, root of the bass (its fifth and tenth follow), minor?
SONG=[('a1','D3',1),('a2','A2',0),('a3','G3',1),('a4','A2',0),('a5','D3',1),('a6','A#2',0),('a7','A2',0),('a8','D3',1),
      ('a1','D3',1),('a2','A2',0),('a3','G3',1),('a4','A2',0),('a5','D3',1),('a6','A#2',0),('a7','A2',0),('a8','D3',1),
      ('b1','F3',0),('b2','C3',0),('b3','D3',1),('b4','A#2',0),('b5','F3',0),('b6','C3',0),('b7','A2',0),('b8','A2',0),
      ('c1','D3',1),('c2','A2',0),('c3','G3',1),('c4','F3',0),('c5','A#2',0),('c6','C3',0),('c2','A2',0),('c1','D3',1)]
LOW=min(num(w.split(':')[0]) for b in BARS.values() for w in b.split())
names=sorted(BARS); o=[]; pos=[]; cnt=0
for k in names:
    r=[]; tot=0
    for w in BARS[k].split():
        n,l=w.split(':'); l=int(l); tot+=l; r.append(num(n)-LOW|l//2<<5)
    assert tot==12,k; pos.append(cnt); cnt+=len(r)
    o.append('        .byte '+','.join(map(str,r)))
def by(l,d): return l.ljust(8)+'.byte '+','.join(map(str,d))+'\n'
s='LOWNOTE = %d\npats\n'%LOW+'\n'.join(o)+'\n'
s+=by('patof',pos)
s+=by('leadp',[names.index(b) for b,_,_ in SONG])
s+=by('bassr',[num(r)|(128 if m else 0) for _,r,m in SONG])
open(sys.argv[1],'w').write(s)
s=by('notelo',[0]+[n&255 for n in N])+by('notehi',[0]+[n>>8 for n in N])
open(sys.argv[1].replace('tune.inc','notes.inc'),'w').write(s)
