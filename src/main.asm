; ---------------------------------------------------------------------------
;  T H E   G I L D E D   G L O A M I N G          a platform game for the C16
;  7501/8501 + TED, stock 16 KB machine.  64tass syntax.
;
;  What the picture is made of
;    rows 0-9     sky and far mountains          | background, border and dark
;    rows 10-11   roofs of the town              | colour change every 8 lines,
;    rows 12-19   mist behind the street         | by raster interrupts
;    rows 20-22   water, mirroring the sky's colours
;    rows 23-24   panel, letters from the ROM character set
;  The map scrolls over the parallax layers by two pixels a frame.  Two
;  complete screens, colours included, take turns: while one is shown the other
;  one is made ready, a column further on.  Everything that moves is a
;  software sprite drawn into characters of its own.
;
;  Memory while the game runs (ROM is switched off)
;    $0002-$00ff  variables              $0100-$01ff  more variables, stack
;    $0200-$04ab  the level, two tiles to a byte, and its foes
;    $04b0-$05ff  what lies under the sprites, raster colours
;    $0600-$07ff  mirror and mask tables
;    $0800-$0fff  screen A               $1000-$17ff  screen B
;    $1800-$1fff  character set          $2000-$3ffd  this program
; ---------------------------------------------------------------------------
        .cpu "6502"
        .enc "rom"
        .cdef "  ",$20
        .cdef "AZ",1
        .cdef "09",$30
        .cdef "..",$2e
        .cdef "!!",$21
        .cdef "--",$2d
        .cdef "''",$27
        .cdef ",,",$2c
        .cdef "//",$2f

map     = $0200
lstart  = map+640               ; behind the map: start, lanterns, gate, foes
lnum    = lstart+1
lgatex  = lstart+2
lgatey  = lstart+3
foes    = lstart+4
colA    = $0800
scrA    = $0c00
chars   = $1800
SB      = 170                   ; characters of the sprites: two sets of 43
NCELL   = 43
FARC    = 1                     ; mountains: 3 rows of 8 characters
NEARC   = 40                    ; town: 2 rows
PFROWS  = 20                    ; rows that scroll

        .virtual $04b0
uch     .fill NCELL             ; what lies under each sprite cell
uco     .fill NCELL
plo     .fill NCELL             ; and where; high byte 0 = nowhere
phi     .fill NCELL
cc      .fill NCELL             ; character of each sprite cell, 0 = empty
skyc    .fill 28                ; colours for the raster splits
skym    .fill 28
crx     .fill 6                 ; crumbling tiles
cry     .fill 6
crt     .fill 6
        .cerror *>$0600,"tables too long"
        .endv
flipt   = $0600
maskt   = $0700

I_UP=1
I_DOWN=2
I_LEFT=4
I_RIGHT=8
I_FIRE=16

F_SNUF=1                        ; what moves
F_MOTH=2
F_HOP=3
F_LIFTH=4
F_LIFTV=5
F_PUFF=6
NFOE=3
SPARK=3                         ; slots: 0-2 foes, 3 spark, 4 hero
HERO=4

; --- zero page --------------------------------------------------------------
        .virtual $02
p       .word ?
q       .word ?
d0      .word ?
d1      .word ?
d2      .word ?
g0      .word ?
g1      .word ?
t       .byte ?
t2      .byte ?
t3      .byte ?
ta      .byte ?
tb      .byte ?
tc      .byte ?
; interrupt only
spi     .byte ?
it      .byte ?
frames  .byte ?
; screens
curx    .byte ?                 ; screen shown: 0 = A, $18 = B
flipreq .byte ?
cline   .byte ?                 ; line for the new picture (-256), last
lastgo  .byte ?                 ; line / 2: too late to start changing things
shown   .byte ?                 ; the last picture has reached the screen
cam     .word ?                 ; left edge of the picture, in units of 2 pixels
camc    .byte ?                 ; the same in characters
camd    .byte ?                 ; ... of the screen that is on show
hdir    .byte ?                 ; hidden screen: direction, columns ready
hprog   .byte ?
wdir    .byte ?                 ; direction wanted
sh07    .byte ?
sh14    .byte ?
rolln   .byte ?                 ; layers to roll: 1 left, $ff right
rollf   .byte ?
rfrom   .byte ?                 ; far layer: lines to roll
rto     .byte ?
; sprite slots
son     .fill 5
sxl     .fill 5
sxh     .fill 5
sy      .fill 5
sfr     .fill 5
sfl     .fill 5
sco     .fill 5
sset    .fill 5
swc     .fill 5
swr     .fill 5
slot    .byte ?
code    .byte ?
strd    .byte ?
fy      .byte ?
yend    .byte ?
wc      .byte ?
wr      .byte ?
id      .byte ?
col     .byte ?
rw      .byte ?
ncol    .byte ?
cnt     .byte ?
mx      .byte ?
my      .byte ?
; foes
ft      .fill NFOE
fdir    .fill NFOE
ftm     .fill NFOE
fvy     .fill NFOE
fbase   .fill NFOE
fidx    .fill NFOE
fturn   .byte ?
; hero
hx      .word ?
hxf     .byte ?
hvx     .byte ?
hy      .byte ?
hyf     .byte ?
hvy     .byte ?
hfeet   .byte ?
ground  .byte ?
onpl    .byte ?
onlift  .byte ?
coy     .byte ?
jbuf    .byte ?
jmpd    .byte ?
face    .byte ?
inv     .byte ?
anim    .byte ?
spt     .byte ?                 ; life of the spark
spvy    .byte ?
; game
tick    .byte ?
inp     .byte ?
oinp    .byte ?
mode    .byte ?                 ; 0 title, 1 play, 2 hero falls, 3 level done
level   .byte ?
lives   .byte ?
lit     .byte ?
opened  .byte ?
gcur    .byte ?
gtgt    .byte ?
nq      .byte ?
si      .byte ?
dirty   .byte ?
bonus   .byte ?
        .endv
        .cerror bonus>$fe,"zero page full"

        .virtual $0be8          ; behind the colours of screen A
mtemp   .byte ?
mstep   .byte ?
mbar    .byte ?
mpos    .byte ?
mrem    .byte ?
mtick   .byte ?
mhi     .byte ?
mlo     .byte ?
mg      .byte ?
mblip   .byte ?
bl      .byte ?
bh      .byte ?
bt      .byte ?
xt      .byte ?
xlo     .byte ?
xhi     .byte ?
xdl     .byte ?
xdh     .byte ?
xctl    .byte ?
waitt   .byte ?
itline  .byte ?
        .cerror *>$0c00
        .endv

        .virtual $0100
qx      .fill 8                 ; tiles to draw again
qy      .fill 8
score   .fill 3
hiscore .fill 3
motes   .byte ?
ckx     .byte ?                 ; where to start again
cky     .byte ?
scol    .byte ?
m7rom   .byte ?
m7ram   .byte ?
tcc     .fill 64                ; the tiles' characters and colours in use
tco     .fill 32
mon     .byte ?
        .endv
        .cerror *>$01c8,"no room for the stack"

message .macro
        .byte (40-len(_t))/2,len(_t)
_t      .text \1
        .endm

* = $1000
; ---------------------------------------------------------------------------
;  once only: this part lies where screen B will be
; ---------------------------------------------------------------------------
start   sei
        ldx #$ff
        txs
        sta $ff3e               ; ROM on: the title is made of its letters
        jsr mklogo
        sta $ff3f               ; ROM off: all RAM, own interrupt vector
        jsr setscr
        ldx #2
        lda #0
-       sta 0,x
        inx
        bne -
-       sta $0100,x             ; (nothing on the stack from here on)
        inx
        cpx #$f0
        bne -
        ldx #23
-       sta $0be8,x
        dex
        bpl -
        inc mtick
        lda #<irq
        sta $fffe
        lda #>irq
        sta $ffff
        ldx #0                  ; tables
-       txa
        sta t
        ldy #4                  ; mirror a byte of four pixels
        lda #0
_m      asl a
        asl a
        sta t2
        lda t
        and #3
        ora t2
        lsr t
        lsr t
        dey
        bne _m
        sta flipt,x
        txa                     ; mask: %11 where a pixel is clear
        lsr a
        and #$55
        sta t
        txa
        and #$55
        ora t
        sta t
        asl a
        ora t
        eor #$ff
        sta maskt,x
        inx
        bne -
        lda $ff07
        and #$40
        ora #$08
        sta m7rom
        ldx #<309               ; PAL: 312 lines
        ldy #272/2
        and #$40
        beq +
        ldx #<259               ; NTSC: 262
        ldy #220/2
+       stx cline
        sty lastgo
        ora #$90
        sta m7ram
        ora #7
        sta sh07
        lda #$08
        sta sh14
        lda #>chars
        sta $ff13
        lda #$ff
        sta $ff0c
        sta $ff0d
        lda #$71
        sta $ff17
        inc mon
        lda #0
        sta $ff19
        lda #28
        sta spi
        lda cline
        sta $ff0b
        lda #$03
        sta $ff0a
        lda #$ff
        sta $ff09
        cli
        jsr street
        ldx #17                 ; the name of the game
-       stx cnt
        lda logo,x
        beq +
        ldy logox,x
        jsr bigchar
+       ldx cnt
        dex
        bpl -
        jmp title1
; big letter with characters A..A+5 at screen position Y
bigchar sta t
        sty d0
        sty d1
        lda #>scrA
        ldx curx
        beq +
        lda #>(scrA+$800)
+       sta d0+1
        eor #4
        sta d1+1
        ldx #2
_c      ldy #40
_r      lda t
        sta (d0),y
        inc t
        lda #$6f
        sta (d1),y
        tya
        clc
        adc #40
        tay
        cmp #160
        bne _r
        inc d0
        inc d1
        dex
        bne _c
        rts

logo    .byte SB,SB+6,SB+12,0,SB+18,SB+24,SB+30,SB+36,SB+12,SB+36
        .byte SB+18,SB+30,SB+42,SB+48,SB+54,SB+24,SB+60,SB+18
logox   .byte 10,12,14,16,18,20,22,24,26,28
        .byte 132,134,136,138,140,142,144,146


; water and panel, the same on both screens
setscr  ldx #39
-       lda #29                 ; water: surface, depth, and a blank edge
        sta scrA+20*40,x
        sta scrA+$800+20*40,x
        lda #30
        sta scrA+21*40,x
        sta scrA+$800+21*40,x
        lda #32
        sta scrA+22*40,x
        sta scrA+$800+22*40,x
        lda ptext,x
        sta scrA+PROW,x
        sta scrA+$800+PROW,x
        lda #$6b
        sta colA+20*40,x
        sta colA+$800+20*40,x
        lda #$4e
        sta colA+21*40,x
        sta colA+$800+21*40,x
        sta colA+22*40,x
        sta colA+$800+22*40,x
        lda #$58
        sta colA+PROW,x
        sta colA+$800+PROW,x
        lda #$67
        sta colA+PROW+40,x
        sta colA+$800+PROW+40,x
        dex
        bpl -
        rts
ptext   .text "SCORE 000000 LAMP 00/00 MOTES 00 LIFE 00"


; big letters for the title: every ROM pixel becomes 2 x 3, light on top and
; with a shadow.  Six characters each, kept in the foes' part of the set
mklogo  ldx #0
_l      lda lgcode,x            ; where it goes
        sta q
        lda #0
        asl q
        rol a
        asl q
        rol a
        asl q
        rol a
        ora #>chars
        sta q+1
        lda lglet,x             ; the letter in ROM
        sta p
        lda #0
        asl p
        rol a
        asl p
        rol a
        asl p
        rol a
        ora #$d0
        sta p+1
        stx slot
        ldy #0
        sty t3                  ; line of 24
_row    lda #0
        sta t2                  ; third of the letter's line
_third  ldy cnt3
        lda (p),y
        sta ta                  ; pixels of this line
        dey
        bmi +
        lda (p),y
        .byte $2c
+       lda #0
        lsr a                   ; the line above, one to the right: shadow
        sta tb
        lda #0
        sta col
_half   lda #0
        sta t
        ldx #4
_px     asl tb
        rol tc                  ; keep the shadow's bit
        asl ta
        bcc _dark
        ldy t2                  ; light on the first third, colour below
        lda #3
        cpy #0
        bne _put
        lda #2
        bne _put
_dark   lda tc
        and #1
        beq _put
        lda t2
        cmp #2
        lda #1
        bcc _put
        lda #0
_put    asl t
        asl t
        ora t
        sta t
        dex
        bne _px
        lda t3
        ldy col
        beq +
        clc
        adc #24
+       tay
        lda t
        sta (q),y
        inc col
        lda col
        cmp #2
        bne _half
        inc t3
        inc t2
        lda t2
        cmp #3
        bne _third
        inc cnt3
        lda cnt3
        cmp #8
        bne _row
        lda #0
        sta cnt3
        ldx slot
        inx
        cpx #lgend-lglet
        beq +
        jmp _l
+       rts
cnt3    .byte 0
lglet   .text "THEGILDOAMN"
lgend
lgcode  .byte SB+range(11)*6
        .cerror *>$1320,"start-up code too long"
* = $13e8                       ; 24 bytes behind the colours of screen B
rlines  .byte 0,1,2,3,4,5,6,7,64,65,66,67,68,69,70,71,128,129,130,131
        .cerror *>$1400
* = $17e8                       ; and 24 behind its characters
maplo   .byte <(map+range(10)*64)
maphi   .byte >(map+range(10)*64)
        .cerror *>$1800

* = chars
        .include "build/chars.inc"
        .include "build/lev0.inc"
m0      #message "PRESS FIRE"
m1      #message "LAMPLIGHT LANE"
m2      #message "THE HUSHED ORCHARD"
m3      #message "BELLWETHER RIDGE"
m4      #message "THE DROWNED ARCADE"
m5      #message "ROOKERY ROOFS"
m6      #message "EVENTIDE SPIRE"
m7      #message "THE GATE IS OPEN"
m8      #message "WELL LIT!"
m9      #message "GAME OVER"
m10     #message "THE TOWN GLOWS. GOOD NIGHT!"
        .include "build/notes.inc"
portsel .byte $fa,$fd
portbut .byte $40,$80
fcol    .byte $5c,$5b,$49,$6d,$6d,$7f
ripple  .char 0,-1,0,1
lcols   .byte $4c,$2c,$4a,$4e
        .byte $4d,$2d,$4a,$4b
        .byte $4b,$2c,$4a,$4e
        .byte $4e,$2e,$4b,$4b
        .byte $4a,$3e,$4d,$4c
        .byte $4c,$2c,$4a,$4c
gthr    .byte 19,18,16,14,12,10,7,5,3,1
        .byte 2,4,6,8,9,11,13,15
        .byte 8,17
gold    .byte $22,$2b,$32,$38,$48,$48,$58,$57,$67,$77
        .byte $48,$48,$38,$38,$39,$29,$29,$19
        .byte $29,$09
        .cerror *>chars+SB*8,"too much behind the characters"

* = $2000
; ---------------------------------------------------------------------------
;  interrupts: 26 changes of colour, then panel, sound, and the new picture
; ---------------------------------------------------------------------------
irq     pha
        txa
        pha
        ldx spi
        cpx #26
        bcs _spec
        lda skyc,x
        .rept 8                 ; until the beam is off the right-hand edge
        nop
        .endrept
        sta $ff15
        sta $ff19
        lda skym,x
        sta $ff16
_next   inx
        stx spi
        lda spline,x
        sta $ff0b
        lda #$ff
        sta $ff09
        pla
        tax
        pla
        rti
_spec   bne _sound
        lda m7rom               ; panel: letters from the ROM
        sta $ff07
        lda #$d0
        sta $ff13
        lda mhi
        ora #4
        sta $ff12
        lda #0
        sta $ff19
        sta $ff15
        beq _next
_sound  cpx #27
        bne _top
        tya
        pha
        lda #28
        sta spi
        lda cline
        sta $ff0b
        lda #$03
        sta $ff0a
        lda #$ff
        sta $ff09
        inc frames
        jsr music
        pla
        tay
        pla
        tax
        pla
        rti
_top    lda sh07                ; the new picture, all at once
        sta $ff07
        lda sh14
        sta $ff14
        sta shown
        lda #>chars
        sta $ff13
        lda mhi
        sta $ff12
        lda skyc
        sta $ff15
        sta $ff19
        lda skym
        sta $ff16
        lda #$02
        sta $ff0a
        ldx #0
        jmp _next
spline  .byte 0
        .byte 8*range(1,21)-1
        .byte 165,168,173,176,181,184,206

; ---------------------------------------------------------------------------
;  the two screens
; ---------------------------------------------------------------------------
rowlo   .byte <(scrA+range(25)*40)
rowhi   .byte >(scrA+range(25)*40)

; copy a quarter of rows 2-19 (0 and 1 are always sky) to the hidden screen, as one long line:
; X = to, Y = from, cnt = how many
copy
_a      .for r in range(4)
        lda scrA+80+r*180,y
        sta scrA+$800+80+r*180,x
        lda colA+80+r*180,y
        sta colA+$800+80+r*180,x
        .next
        inx
        iny
        dec cnt
        bne _a
        stx cnt                 ; and take the sprites out of the copy
        lda #1
        sec
        sbc hdir
        tay
        lda #$18
        jsr under
        ldx cnt
        rts
flip    ldx #45                 ; the screens change places: turn round copy
-       lda copy+2,x
        eor #$18
        sta copy+2,x
        dex
        dex
        dex
        bpl -
        lda curx
        eor #$18
        sta curx
        rts

; the tile at column X, row Y of the map -> A
gettile cpy #10
        bcs _no
        txa
        bmi _wall
        lda maplo,y
        sta p
        lda maphi,y
        sta p+1
        txa
        lsr a
        tay
        lda (p),y
        bcs +
        lsr a
        lsr a
        lsr a
        lsr a
        rts
+       and #15
        rts
_no     lda #0
        rts
_wall   lda #2
        rts

; tile A to column X, row Y, and note that it must be drawn
settile sta t
        stx mx
        sty my
        lda maplo,y
        sta p
        lda maphi,y
        sta p+1
        txa
        lsr a
        tay
        lda (p),y
        bcs +
        and #15
        sta t2
        lda t
        asl a
        asl a
        asl a
        asl a
        bcc _s
+       and #$f0
        sta t2
        lda t
_s      ora t2
        sta (p),y
redraw  ldx nq
        cpx #8
        bcs +
        inc nq
        lda mx
        sta qx,x
        lda my
        sta qy,x
+       rts

; two cells of a tile: column wc of the map, tile row my, to (d0) and (d1)
dtile   lda wc
        lsr a
        tax
        ldy my
        jsr gettile
        sta t                   ; type
        asl a
        sta t2                  ; for the colours
        asl a
        sta t3
        lda wc
        and #1
        asl a
        ora t3
        sta t3                  ; for the characters
        lda my
        asl a
        tax                     ; row
        ldy #0
        jsr _cell
        inx
        inc t3
        inc t2
        ldy #40
_cell   stx ta
        ldx t3
        lda tcc,x
        bne _c
        ldx ta                  ; nothing there: mountains, town or sky
        lda bgrow,x
        beq _c
        sta tb
        lda wc
        and #7
        clc
        adc tb
_c      sta (d0),y
        ldx t2
        lda tco,x
        sta (d1),y
        ldx ta
        rts
bgrow   .byte 0,0,0,0,0,0,0,FARC,FARC+8,FARC+16,NEARC,NEARC+8,0,0,0,0,0,0,0,0

; draw column wc of the map at column X of the screen; A = 0 or $18
drawcol stx d0
        stx d1
        ora #>scrA
        cmp #$1c
        bne +
        lda #$14
+       sta d0+1
        eor #4
        sta d1+1
        lda #0
        sta my
-       jsr dtile
        lda d0
        clc
        adc #80
        sta d0
        sta d1
        bcc +
        inc d0+1
        inc d1+1
+       inc my
        lda my
        cmp #10
        bne -
        ldy #0                  ; the copy may have run over into the water
        lda #29
        sta (d0),y
        lda #$6b
        sta (d1),y
        rts

; draw tile mx,my again: on both screens
drawt   lda mx
        asl a
        sta wc
        jsr _two
        inc wc
_two    lda wc
        sec
        sbc camd
        ldx curx
        jsr _one
        lda wc
        sec
        sbc camd
        sec
        sbc hdir                ; the other screen is a column further on
        pha
        lda curx
        eor #$18
        tax
        pla
_one    cmp #40
        bcs _x
        sta t
        lda my
        asl a
        tay
        lda rowlo,y
        clc
        adc t
        sta d0
        sta d1
        lda rowhi,y
        adc #0
        cpx #0
        beq +
        clc
        adc #8
+       sta d0+1
        sec
        sbc #4
        sta d1+1
        jmp dtile
_x      rts

; the whole view around the hero, with the picture switched off
drawall lda #$0b
        sta $ff06
        lda hx
        sec
        sbc #76
        sta cam
        lda hx+1
        sbc #0
        sta cam+1
        bpl +
        lda #0
        sta cam
        sta cam+1
+       lda cam+1
        cmp #>864
        bcc +
        lda cam
        cmp #<864
        bcc +
        lda #<864
        sta cam
+       lda cam
        and #$fc
        sta cam
        sta t
        lda cam+1
        lsr a
        ror t
        lsr a
        ror t
        lda t
        sta camc
        sta camd
        ldx #0
        stx flipreq
        stx nq
        stx hprog
        inx
        stx hdir
        stx wdir
        ldx #NCELL-1
        lda #0
-       sta phi,x
        dex
        bpl -
        ldx #HERO
-       sta son,x
        dex
        bpl -
        ldx #0
-       txa
        pha
        clc
        adc camc
        sta wc
        lda curx
        jsr drawcol
        pla
        tax
        inx
        cpx #40
        bne -
        jsr shadows
        lda #$1b
        sta $ff06
        rts

shadows lda cam                 ; what the next picture needs
        and #3
        asl a
        eor #7
        ora m7ram
        sta sh07
        ldx #$08
        lda curx
        beq +
        ldx #$10
+       stx sh14
        rts

; ---------------------------------------------------------------------------
;  parallax: roll the characters of a layer by one pixel (two on the screen)
; ---------------------------------------------------------------------------
rleft   .macro                  ; base; X = line; twice: two bits are a pixel
        lda #2
        sta t
-       lda \1,x
        asl a
        .for i in range(7,-1,-1)
        rol \1+i*8,x
        .next
        dec t
        bne -
        .endm
rright  .macro
        lda #2
        sta t
-       lda \1+56,x
        lsr a
        .for i in range(8)
        ror \1+i*8,x
        .next
        dec t
        bne -
        .endm
rollnear ldy #11
        lda rolln
        bmi _r
_l      ldx rlines,y
        #rleft chars+NEARC*8
        dey
        bpl _l
        rts
_r      ldx rlines,y
        #rright chars+NEARC*8
        dey
        bpl _r
        rts
rollfar ldy rfrom               ; the peaks, or the rest: half the work each
        lda rollf
        bmi _r
_l      ldx rlines,y
        #rleft chars+FARC*8
        dey
        cpy rto
        bne _l
        rts
_r      ldx rlines,y
        #rright chars+FARC*8
        dey
        cpy rto
        bne _r
        rts

; ---------------------------------------------------------------------------
;  sprites: compose slot X into its hidden characters
; ---------------------------------------------------------------------------
slid    .byte 0,9,18,27,31      ; first cell
slrow   .byte 3,3,3,2,4         ; rows and columns
slcol   .byte 3,3,3,2,3
slh     .byte 16,16,16,6,20     ; lines
dummy   = $0fe8                 ; 24 bytes behind screen A

compose stx slot
        lda sset,x
        eor #NCELL
        sta sset,x
        clc
        adc slid,x
        adc #SB
        sta code
        ldy #0
        sty d0+1
        asl a
        rol d0+1
        asl a
        rol d0+1
        asl a
        rol d0+1
        sta d0
        lda d0+1
        ora #>chars
        sta d0+1
        lda slrow,x
        asl a
        asl a
        asl a
        sta strd
        clc
        adc d0
        sta d1
        lda d0+1
        adc #0
        sta d1+1
        lda d1
        clc
        adc strd
        sta d2
        lda d1+1
        adc #0
        sta d2+1
        cpx #SPARK
        bne +
        lda #<dummy
        sta d2
        lda #>dummy
        sta d2+1
+       lda sxh,x               ; which cell, which pixel
        sta t
        lda sxl,x
        lsr t
        ror a
        lsr t
        ror a
        sta swc,x
        sta wc
        lda sy,x
        lsr a
        lsr a
        lsr a
        sta swr,x
        sta wr
        lda sy,x
        and #7
        sta fy
        clc
        adc slh,x
        sta yend
        ldy sfr,x               ; its picture: left half, right half
        lda frlo,y
        sec
        sbc fy
        sta g0
        lda frhi,y
        sbc #0
        sta g0+1
        lda g0
        clc
        adc slh,x
        sta g1
        lda g0+1
        adc #0
        sta g1+1
        lda slcol,x
        sta ncol
        ldy yend                ; clear above and below it
        lda #0
-       cpy strd
        bcs +
        sta (d0),y
        sta (d1),y
        sta (d2),y
        iny
        bne -
+       ldy fy
        beq +
-       dey
        sta (d0),y
        sta (d1),y
        sta (d2),y
        bne -
+       ldy sfl,x               ; facing left: mirrored, halves changed over
        bne +
        lda #$2c                ; (lda flipt,x -> bit flipt)
        bne _set
+       ldy g0
        lda g1
        sta g0
        sty g1
        ldy g0+1
        lda g1+1
        sta g0+1
        sty g1+1
        lda #$bd
_set    sta f0
        sta f1
        sta f2
        sta f3
        sta f4
        sta f5
        sta f6
        sta f7
        lda sxl,x
        and #3
        tay
        lda drawlo,y
        sta p
        lda drawhi,y
        sta p+1
        ldy yend
        dey
        jmp (p)
drawlo  .byte <ds0,<ds1,<ds2,<ds3
drawhi  .byte >ds0,>ds1,>ds2,>ds3

; the four loops, one for each pixel within a character.  Facing right, the
; instruction that looks up the mirrored byte is made harmless
fetch   .macro                  ; pointer
        lda (\1),y
        tax
        lda flipt,x
        .endm
shiftr  .macro                  ; by 1 or 2 pixels
        #fetch g1
        sta tb
        lda #0
        sta tc
        #fetch g0
        .rept \1*2
        lsr a
        ror tb
        ror tc
        .endrept
        sta (d0),y
        lda tb
        sta (d1),y
        lda tc
        sta (d2),y
        dey
        cpy fy
        .endm
f0      = ds0+3                 ; where the look-ups are
f1      = ds0+11
f2      = ds1+3
f3      = ds1+15
f4      = ds2+3
f5      = ds2+15
f6      = ds3+7
f7      = ds3+15
ds0
        #fetch g0
        sta (d0),y
        #fetch g1
        sta (d1),y
        dey
        cpy fy
        bpl ds0
        lda #2
        sta ncol
        jmp cells
ds1
        #shiftr 1
        bpl ds1
        gmi cells
ds2
        #shiftr 2
        bpl ds2
        gmi cells
ds3     lda #0
        sta ta
        #fetch g0
        sta tb
        #fetch g1
        asl a
        rol tb
        rol ta
        asl a
        rol tb
        rol ta
        sta (d2),y
        lda tb
        sta (d1),y
        lda ta
        sta (d0),y
        dey
        cpy fy
        bpl ds3

; put what lies behind into every cell that is not empty
cells   ldx slot
        lda slid,x
        sta id
        lda slrow,x
        sta cnt
        lda #0
        sta col
_col    ldx id                  ; X = cell from here on
        lda wr
        sta rw
        lda cnt
        sta t3
        lda col
        cmp ncol
        bcc _row
        lda #0                  ; a column that is not used
-       sta cc,x
        inx
        dec t3
        bne -
        rts
_row    ldy #0
        lda (d0),y
        .rept 7
        iny
        ora (d0),y
        .endrept
        sec   
        beq _none
        lda rw
        cmp #PFROWS
        bcc +
        lda #0
        beq _none
+       tay
        lda rowlo,y
        sta p
        lda rowhi,y
        ldy curx
        beq +
        clc
        adc #8
+       sta p+1
        lda wc
        clc
        adc col
        sec
        sbc camd
        cmp #40
        bcs _free
        tay
        stx t
        lda (p),y
_chk    cmp #SB                 ; a sprite?  look under it
        bcc _ok
        sbc #SB
        cmp #NCELL
        bcc +
        sbc #NCELL
+       tax
        lda uch,x
        jmp _chk
_ok     ldx t
        cmp #0
        beq _free
        sta q                   ; mix with the character behind
        lda #0
        asl q
        rol a
        asl q
        rol a
        asl q
        rol a
        ora #>chars
        sta q+1
        ldy #7
-       lda (d0),y
        sta t2
        tax
        lda (q),y
        and maskt,x
        ora t2
        sta (d0),y
        dey
        bpl -
        ldx t
_free   lda code
_none   sta cc,x
        inc code
        inc rw
        inx
        lda d0
        clc
        adc #8
        sta d0
        bcc +
        inc d0+1
+       dec t3
        beq +
        jmp _row
+
        stx id
        inc col
        lda col
        cmp #3
        beq +
        ldy slot
        cmp slcol,y
        beq +
        jmp _col
+       rts

; ---------------------------------------------------------------------------
;  sprites: put slot X on the screen
; ---------------------------------------------------------------------------
putspr  stx slot
        lda sco,x
        sta scol
        lda swc,x
        sec
        sbc camd
        sta wc
        lda slid,x
        sta id
        lda slcol,x
        sta ncol
_col    ldx slot
        lda wc
        cmp #40
        bcs _skip
        ldy swr,x
        lda slrow,x
        sta cnt
        lda rowlo,y
        clc
        adc wc
        sta p
        sta q
        lda rowhi,y
        adc #0
        ldy curx
        beq +
        clc
        adc #8
+       sta p+1
        eor #4
        sta q+1
        ldx id
        ldy #0
_row    lda cc,x
        beq _no
        lda (p),y
        sta uch,x
        lda cc,x
        sta (p),y
        lda (q),y
        sta uco,x
        lda scol
        sta (q),y
        tya
        clc
        adc p
        sta plo,x
        lda p+1
        adc #0
        sta phi,x
_no     inx
        tya
        clc
        adc #40
        tay
        dec cnt
        bne _row
_skip   inc wc
        ldx slot
        lda id
        clc
        adc slrow,x
        sta id
        dec ncol
        beq +
        jmp _col
+       rts

; ---------------------------------------------------------------------------
;  below the picture: everything on the screens changes here
; ---------------------------------------------------------------------------
flush
-       lda shown
        beq -
        lda spi                 ; wait until the beam has left the picture
        cmp #21
        bcc -
        cmp #28
        bcc _go
        lda $ff1c               ; too late?  then the next time
        lsr a
        lda $ff1d
        ror a
        cmp lastgo
        bcc _go
_late   lda spi
        cmp #21
        bcs _late
        bcc -
_go     lda #0                  ; take the sprites away
        sta shown
        ldy #1
        jsr under
        ldx #NCELL-1
        lda #0
-       sta phi,x
        dex
        bpl -
_tiles  ldx nq                  ; tiles that have changed
        beq _flip
        dex
        stx nq
        lda qx,x
        sta mx
        lda qy,x
        sta my
        jsr drawt
        jmp _tiles
_flip   lda flipreq
        beq +
        lda #0
        sta flipreq
        sta hprog
        jsr flip
        lda camc
        sta camd
+       ldx #0
-       lda son,x
        beq +
        jsr putspr
        ldx slot
+       inx
        cpx #HERO+1
        bne -
        jsr shadows
        jmp hidden              ; a quarter of the other screen, at leisure

; put back what lies under the sprites, last one first.  Y = 1, A = 0: on the
; screen itself; Y = 1-hdir, A = $18: on the other one, a column further on
under   sta t2
        ldx #NCELL-1
-       lda phi,x
        beq +
        lda plo,x
        sec
        sbc #1
        sta p
        sta q
        lda phi,x
        sbc #0
        eor t2
        sta p+1
        eor #4                  ; the screens are $0c00 and $1400, their
        sta q+1                 ; colours lie $400 below
        lda uch,x
        sta (p),y
        lda uco,x
        sta (q),y
+       dex
        bpl -
        rts

; prepare the hidden screen in four steps.  hprog = steps done
hidden  lda wdir
        cmp hdir
        beq +
        sta hdir
        lda #0
        sta hprog
+       ldy hprog
        cpy #4
        bcs _x
        lda camd                ; is there anything on that side?
        adc hdir
        cmp #217
        bcs _x
        inc hprog
        lda #45
        sta cnt
        lda _fr,y
        tay
        tax
        lda hdir
        bmi _left
        iny
        jsr copy
        cpx #180
        bne _x
        lda camd                ; (carry is set)
        adc #39
        ldx #39
        bne _new
_left   inx
        jsr copy
        cpx #181
        bne _x
        lda camd
        sbc #1
        ldx #0
_new    sta wc
        lda curx
        eor #$18
        jmp drawcol
_x      rts
_fr     .byte 0,45,90,135

        .include "build/levels.inc"
        .include "build/sprites.inc"
        .include "sound.asm"
        .include "game.asm"
        .cwarn *>$3ffe,"program too long"
        FREE    = $3ffe-*
