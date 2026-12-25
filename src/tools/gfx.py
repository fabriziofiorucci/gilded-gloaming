#!/usr/bin/env python3
"""gfx.py OUTDIR : draws the character set and the sprites from the pictures below.
A picture is made of multicolour pixels, two screen pixels wide:
  .  background ($ff15)   d  dark ($ff16)   l  light ($ff17)   #  colour of the cell"""
import sys,math
PX={'.':0,'d':1,'l':2,'#':3}
SB=170                                  # first character that belongs to the sprites

def rows(s): return [r.strip() for r in s.strip().split('\n')]
def byte(r): return PX[r[0]]<<6|PX[r[1]]<<4|PX[r[2]]<<2|PX[r[3]]
def by(l,d,n=16):
    return ''.join((l if i==0 else '').ljust(8)+'.byte '+','.join('$%02x'%(x&255) for x in d[i:i+n])+'\n' for i in range(0,len(d),n))

# --- the map's tiles: 8 x 16 pixels, four characters: top left, bottom left, right
T={}
T['grass']='''
#.##..#.
########
#l###l##
########
d##dd##d
dddddddd
#dd##dd#
########
###d####
########
######d#
########
#d######
########
####d###
########'''
T['earth']='''
########
##d#####
########
#######d
########
####d###
########
########
d#######
########
#####d##
########
##d#####
########
#######d
########'''
T['cobble']='''
llllllll
l######d
l######d
dddddddd
#d######
#d######
#d######
dddddddd
#####d##
#####d##
#####d##
dddddddd
#d######
#d######
#d######
dddddddd'''
T['wall']='''
#####d##
#####d##
#####d##
dddddddd
#d######
#d######
#d######
dddddddd
#####d##
#####d##
#####d##
dddddddd
#d######
#d######
#d######
dddddddd'''
T['plank']='''
llllllll
########
####d###
########
dddddddd
.d....d.
.dd..dd.
..d..d..
........
........
........
........
........
........
........
........'''
T['stone']='''
llllllll
l#######
l#####dd
l####d#d
l####ddd
l#######
l#######
l##l####
l#l#####
l##l####
l#######
l####dd#
l####dd#
l#######
########
dddddddd'''
T['mote']='''
........
........
........
........
........
........
........
........
.##.....
.##.....
#ll#....
#ll#....
#ll#....
#ll#....
.##.....
.##.....'''
T['lamp']='''
...dd...
..dddd..
.dddddd.
..d..d..
..d..d..
..d#.d..
..d#.d..
..dddd..
...dd...
...d....
...dd...
...d....
...dd...
...d....
..dddd..
.dddddd.'''
T['lit']='''
...dd...
..dddd..
.dddddd.
.#d##d#.
##dlld##
##dlld##
##dlld##
.#dddd#.
...dd...
...d....
...dd...
...d....
...dd...
...d....
..dddd..
.dddddd.'''
T['thorn']='''
........
........
........
........
........
........
...l....
.#.#..l.
.##.#.#.
..#.##..
#.##.#.#
.#.##.#.
.##.#.##
#.##.##.
.##d##.#
d##dd##d'''
T['spring']='''
........
........
........
........
........
........
........
........
llllllll
########
.d####d.
..d##d..
.d####d.
..d##d..
.d####d.
dddddddd'''
T['gatelow']='''
#d#dd#d#
#d#dd#d#
#dddddd#
#d#dd#d#
#d#dd#d#
#d#dl#d#
#d#dl#d#
#d#dd#d#
#d#dd#d#
#dddddd#
#d#dd#d#
#d#dd#d#
#d#dd#d#
#d#dd#d#
#dddddd#
########'''
T['gatetop']='''
........
...##...
..#ll#..
...##...
..####..
.######.
.#dddd#.
##d##d##
#d#dd#d#
#d#dd#d#
#d#dd#d#
#dddddd#
#d#dd#d#
#d#dd#d#
#d#dd#d#
#d#dd#d#'''
T['openlow']='''
#l#ll#l#
#l#ll#l#
#ll##ll#
#l#ll#l#
#l#ll#l#
#l#ll#l#
#l#ll#l#
#l#ll#l#
#l#ll#l#
#l#ll#l#
#l#ll#l#
#l#ll#l#
#l#ll#l#
#l#ll#l#
#llllll#
########'''
T['crumble']='''
.######.
########
##l####d
####d###
#d#####d
.d#dd#d.
..d..d..
........
........
........
........
........
........
........
........
........'''
T['fence']='''
........
........
........
........
........
.d....d.
.d....d.
dddddddd
.d....d.
.d....d.
.d....d.
dddddddd
.d....d.
.d....d.
.d....d.
.d....d.'''
T['tuft']='''
........
........
........
........
........
........
........
........
........
......l.
..l..l#l
.l#l..l.
..l...#.
#.#..#..
.##.##.#
#.###.#.'''
T['roof']='''
llllllll
########
d##d##d#
##d##d##
########
d##d##d#
##d##d##
dddddddd
########
########
#dd##dd#
#ll##ll#
#ll##ll#
#dd##dd#
########
########'''
T['house']='''
########
#dddd###
#d##d###
#d##d###
#dddd###
#d##d###
#d##d###
#dddd###
########
########
###d####
########
#######d
########
########
########'''
WATER={29:'''
....
l..l
.ll.
####
#dd#
d##d
dddd
#dd#''',30:'''
dddd
d##d
dddd
dddd
##dd
dddd
dddd
dd##''',32:'''
dddd
#ddd
dddd
dd#d
....
....
....
....'''}

# --- sprites ----------------------------------------------------------------
HERO='''
..dddd..  ..dddd..  ..dddd..  ..dddd..  ..dddd..  ..dddd..  ..dddd..
..d##d..  ..d##d..  ..d##d..  ..d##d..  ..d##d..  ..d##d..  ..d##d..
..dlld..  ..dlld..  ..dlld..  ..dlld..  ..dlld..  ..dlld..  ..dlld..
.dddddd.  .dddddd.  .dddddd.  .dddddd.  .dddddd.  .dddddd.  .dddddd.
..dlll..  ..dlll..  ..dlll..  ..dlll..  ..dlll..  ..dlll..  ..dlll..
..dldl..  ..dldl..  ..dldl..  ..dldl..  ..dldl..  ..dldl..  ..dldl..
..dlll..  ..dlll..  ..dlll..  ..dlll..  ..dlll..  ..dlll..  ..dlll..
.####l..  .####l..  .####l..  .####l..  .####l..  .####l..  .####l..
.######.  ######..  ######..  .######.  ######..  #.####.l  .#####..
.#d####.  .d####..  ##d###..  .#d####.  .d####..  .#d##d##  .##d##..
.#d##d#l  .d###d#l  ##d##d#l  .#d##d#l  .d###d#l  .#d####.  .#d##d#l
.#d##d##  .d###d##  .#d##d##  .#d##d##  .d###d##  .#d###..  .#d##d##
.ld###..  .ld##...  .ld###..  .ld###..  .ld##...  .l####..  .ld###..
..####..  .#####..  .#####..  ..####..  .#####..  .#####..  .#####..
..####..  ######..  #######.  ..####..  ######..  #####...  #######.
.######.  ##d.dd..  #dd.dd#.  .##dd#..  ##dd.d..  ##ddd...  ##dd.dd.
..d..d..  .dd..dd.  .dd..dd.  ...ddd..  ..dd.dd.  .dd.dd..  ..d...d.
..d..d..  dd....d.  .d....dd  ...dd...  .ddd..d.  dd...d..  .dd...d.
..d..d..  d.....dd  dd.....d  ...dd...  .d....dd  d....dd.  .d....dd
..dd.dd.  ........  d.......  ...ddd..  ........  ........  .dd.....'''
FOES='''
...ll...  ........  ........  ........  ........  ........  l......l  ........
..d##d..  ...ll...  #......#  ........  ........  ..dddd..  ..l..l..  ...l....
..d##d..  ..d##d..  ##.dd.##  ........  ........  .d####d.  .l....l.  ........
.d####d.  ..d##d..  ##dlld##  ..d..d..  ..dddd..  .dl##ld.  ...ll...  .......l
.d#l##d.  .d####d.  ###dd###  ...dd...  .d####d.  .dd##dd.  l.l##l..  .l......
.d#l##d.  .d#l##d.  .##ll##.  .##ll##.  d##..##d  d######d  ..#ll#.l  ........
d######d  .d#l##d.  ..#dd#..  ####dd##  dl#ll#ld  d#dddd#d  .l#ll#..  ....d...
d#l####d  d######d  ..#ll#..  ##dllllf  d#dlld#d  .dllll d  ..l##l..  ........
d#l####d  d#l####d  ..#dd#..  ###dd###  d##dd##d  .d####d.  .l.ll.l.  l.....l.
d######d  d######d  ...ll...  ##.ll.##  d######d  .d####d.  l......l  ........
dddddddd  dddddddd  ....d...  ...dd...  d#dddd#d  ..d##d..  ...l....  ...l....
.d.ll.d.  .d.ll.d.  ........  ....l...  .d####d.  ..d##d..  .l....l.  ........
.dlddld.  .dldldd.  ........  ........  ..dddd..  ...##...  ........  .....l..
..dlld..  ..dlld..  ........  ........  .dd..dd.  ...dd...  ..l..l..  ........
..d..d..  .dd..d..  ........  ........  dd....dd  ..d..d..  ........  ..l.....
.dd..dd.  .....dd.  ........  ........  ........  .d....d.  ........  ........'''.replace('f','#').replace('llll d','llld.d')
LIFT='''
llllllll
l######d
#d####d#
########
d######d
.dd##dd.
..d##d..
...dd...'''+'\n........'*8
SPARK='''
.ll.  .##.
llll  #ll#
#ll#  llll
#ll#  llll
.##.  #ll#
..#.  .#..'''
SPR={}
def split(s): 
    L=[r.split() for r in s.strip().split('\n')]
    return [[r[i] for r in L] for i in range(len(L[0]))]

if __name__=='__main__':
    out=sys.argv[1]; cs=[None]*SB; cs[0]=[0]*8
    # far mountains: 32 pixels wide, 3 rows (characters 1-24); near: characters 40-55
    def wrap(x,c): return min(abs(x-c),32-abs(x-c))
    far=[[0]*32 for _ in range(24)]
    for x in range(32):
        top=min(1+wrap(x,8)*1.55,7+wrap(x,20)*1.35,9+wrap(x,29)*1.2)+[0,.7,0,-.5][x%4]
        for y in range(24):
            if y<20 and y>=top:
                far[y][x]=1
                peak=1+wrap(x,8)*1.55
                if y<top+3.4-wrap(x,8)*.55 and top<6: far[y][x]=2          # snow
    near=[[0]*32 for _ in range(16)]
    def box(x0,x1,t):
        for x in range(x0,x1):
            for y in range(t,12): near[y][x]=1
    def tri(c,t,b,w):
        for y in range(t,b):
            h=(y-t+1)*w/(b-t)
            for x in range(32):
                if abs(x+.5-c)<=h: near[y][x]=1
    box(0,32,10); box(2,7,6); tri(4.5,3,7,3.5); box(5,6,3); box(9,15,7); tri(12,5,8,4)
    box(17,20,3); tri(18.5,0,4,2); tri(24,2,10,3.4); tri(28.5,4,11,3)
    for x,y in((3,8),(5,8),(10,9),(13,9),(18,5)): near[y][x]=2; near[y+1][x]=2 if y<8 else 1
    def chars(p,base):
        for r in range(len(p)//8):
            for c in range(8):
                cs[base+r*8+c]=[p[r*8+y][c*4]<<6|p[r*8+y][c*4+1]<<4|p[r*8+y][c*4+2]<<2|p[r*8+y][c*4+3] for y in range(8)]
    chars(far,1); chars(near,40)
    for k,s in WATER.items(): cs[k]=[byte(r) for r in rows(s)]
    free=[i for i in range(25,SB) if cs[i] is None]; code={}
    for n,s in T.items():
        p=rows(s); assert len(p)==16 and all(len(r)==8 for r in p),n
        q=[]
        for x in (0,4):
            for y in (0,8):
                c=[byte(r[x:x+4]) for r in p[y:y+8]]
                if c in cs and not 1<=cs.index(c)<25: q.append(cs.index(c))
                else: i=free.pop(0); cs[i]=c; q.append(i)
        code[n]=q
    print('characters left:',len(free)); assert free==list(range(free[0],SB))
    f=open(out+'/chars.inc','w'); f.write(by('',sum([c or [0]*8 for c in cs[:free[0]]],[]))); f.close()
    f=open(out+'/tiles.inc','w')
    for n,q in code.items(): f.write('T_%s = [%s]\n'%(n,','.join(map(str,q))))
    f.close()
    foe=split(FOES); frames=split(HERO)[:6]+foe[:6]+split(LIFT)+foe[6:7]
    f=open(out+'/sprites.inc','w'); lab=[]
    for i,p in enumerate(frames):
        assert all(len(r)==8 for r in p),(i,p)
        f.write(by('fr%d'%i,[byte(r[:4]) for r in p]+[byte(r[4:]) for r in p])); lab.append('fr%d'%i)
    for i,p in enumerate(split(SPARK)):
        f.write(by('fs%d'%i,[byte(r) for r in p]+[0]*6)); lab.append('fs%d'%i)
    f.write('frlo    .byte '+','.join('<'+l for l in lab)+'\nfrhi    .byte '+','.join('>'+l for l in lab)+'\n'); f.close()
