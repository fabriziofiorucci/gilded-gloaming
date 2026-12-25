; ---------------------------------------------------------------------------
;  title, levels, hero, foes, camera, colours, panel
; ---------------------------------------------------------------------------
street  ldx #2                  ; the title shows the best score
-       lda hiscore,x
        sta score,x
        dex
        bpl -
        stx dirty
        lda #0
        sta mode
        sta level
        jsr loadlev
        lda #0
        sta sset+HERO
        ldx #M_FIRE
        jsr msg
        lda #2                  ; the tune in its quiet form
        jsr newsong
        jmp drawall
title   jsr street
title1
_loop   jsr frame
        lda inp
        and #I_FIRE
        beq _loop
        lda oinp
        and #I_FIRE
        bne _loop
; --- a new game ---
        lda #0
        sta score
        sta score+1
        sta score+2
        sta motes
        lda #4
        sta lives
        lda #0
        jsr newsong
nextlev jsr loadlev
        jsr drawall
        ldx level
        inx                     ; the name of the street
        jsr msg
        lda #1
        sta mode
        sta dirty
_play   jsr frame
        lda mode
        cmp #4
        bcc _play
        beq _won
        cmp #5
        beq _again
        ldx #M_OVER             ; no lives left
        jsr msg
        lda #4
        sta mode
        jsr best
        lda #150
        jsr wait
        jmp title
_again  jsr respawn
        jmp _play
_won    inc level
        lda level
        cmp #NLEV
        bcc nextlev
        ldx #M_END
        jsr msg
        jsr best
        lda #250
        jsr wait
        lda #250
        jsr wait
        jmp title

wait    sta waitt
-       jsr frame
        dec waitt
        bne -
        rts

best    ldx #0                  ; best score of the evening
-       lda score,x
        cmp hiscore,x
        bcc _x
        bne _new
        inx
        cpx #3
        bne -
_x      rts
_new    ldx #2
-       lda score,x
        sta hiscore,x
        dex
        bpl -
        rts

; ---------------------------------------------------------------------------
;  one picture
; ---------------------------------------------------------------------------
frame   inc tick
        lda inp
        sta oinp
        jsr input
        lda mode
        cmp #1
        bne +
        jsr walk
        jmp _w
+       cmp #2
        bne _w
        jsr falling
_w      jsr fly
        jsr crumble
        jsr camera
        lda mode
        beq _nofoe
        jsr spawn
        lda spi                 ; short of time?  then the foe can wait
        sec
        sbc #8
        cmp #19
        bcc _nofoe
        ldx fturn               ; the foes take turns, one in each picture
        inx
        cpx #NFOE
        bcc +
        ldx #0
+       stx fturn
        stx slot
        lda ft,x
        beq +
        jsr foe
        ldx slot
        lda son,x
        beq +
        jsr compose
+
_nofoe  lda son+SPARK
        beq +
        ldx #SPARK
        jsr compose
+       jsr colours
        jsr pose
        lda sy+HERO             ; low in the street there is no layer behind
        cmp #92                 ; the hero: no need to wait
        php
        bcc +
        jsr herospr
+       lda rolln
        ora rollf
        beq _still
-       lda shown               ; the town has been drawn: roll the layers
        beq -
        lda spi
        cmp #13
        bcc -
        lda rolln
        beq +
        jsr rollnear
+       lda rollf
        beq +
        jsr rollfar
+       lda #0
        sta rolln
        sta rollf
_still  plp
        bcs +
        jsr herospr
+       jsr flush
        lda dirty
        beq +
        jsr panel
+       rts
herospr lda mode                ; on the title it stands still, and the big
        bne +                   ; letters have half of its characters
        lda sset+HERO
        bne _x
+       ldx #HERO
        jmp compose
_x      rts

; ---------------------------------------------------------------------------
;  joystick in either port, and keys
; ---------------------------------------------------------------------------
input   ldx #$ff
        stx $fd30
        inx
        stx t
        inx
-       lda portsel,x
        sta $ff08
        lda $ff08
        eor #$ff
        pha
        and #$0f
        ora t
        sta t
        pla
        and portbut,x
        beq +
        lda #I_FIRE
        ora t
        sta t
+       dex
        bpl -
        ldx #nkeys-1
-       lda keyrow,x
        sta $fd30
        lda #$ff
        sta $ff08
        lda $ff08
        and keybit,x
        bne +
        lda keyact,x
        ora t
        sta t
+       dex
        bpl -
        lda t
        sta inp
        bmi _pause
        eor oinp
        and inp
        and #32                 ; S: music on, off
        beq +
        lda mon
        eor #1
        sta mon
+       rts
_pause  lda mode
        cmp #1
        bne _np
-       jsr _pk                 ; let go, press, let go
        beq -
-       jsr _pk
        bne -
-       jsr _pk
        beq -
_np     rts
_pk     lda #$df
        sta $fd30
        lda #$ff
        sta $ff08
        lda $ff08
        and #$02
        rts
;       cursor  down up  left right SPACE  Z   S   P
keyrow  .byte $df,$df,$bf,$bf,$7f,$fd,$fd,$df
keybit  .byte $01,$08,$01,$08,$10,$10,$20,$02
keyact  .byte I_DOWN,I_UP,I_LEFT,I_RIGHT,I_FIRE,I_UP,32,128
nkeys   = *-keyact

; ---------------------------------------------------------------------------
;  levels
; ---------------------------------------------------------------------------
loadlev ldx level
        lda levlo,x
        sta g0
        lda levhi,x
        sta g0+1
        lda #<map
        sta d0
        lda #>map
        sta d0+1
        ldy #0                  ; unpack
_next   jsr _get
        tax
        beq _done
        bmi _copy
-       jsr _get
        jsr _put
        dex
        bne -
        beq _next
_copy   and #$40
        sta t
        txa
        and #$3f
        tax
        inx
        inx
        jsr _get
        sta t2
        lda t
        beq +
        jsr _get
+       sta t3
        sec
        lda d0
        sbc t2
        sta q
        lda d0+1
        sbc t3
        sta q+1
-       lda (q),y
        jsr _put
        inc q
        bne +
        inc q+1
+       dex
        bne -
        beq _next
_get    lda (g0),y
        inc g0
        bne +
        inc g0+1
+       rts
_put    sta (d0),y
        inc d0
        bne +
        inc d0+1
+       rts
_done   ldx #63                 ; tiles and colours of this street
-       lda tilechr,x
        sta tcc,x
        dex
        bpl -
        ldx #31
-       lda tilecol,x
        sta tco,x
        dex
        bpl -
        ldy level
        lda lstyle,y
        tax
        ldy #0
-       lda gstyle,x
        sta tcc+4,y
        inx
        iny
        cpy #8
        bne -
        lda level
        asl a
        asl a
        tax
        ldy #0
-       lda lcols,x
        sta tco+2,y             ; ground, earth, plank, stone; the lower half
        sec                     ; is darker
        sbc #$10
        sta tco+3,y
        inx
        iny
        iny
        cpy #8
        bne -
        ldx #3
-       lda tco+8,x
        sta tco+30,x
        dex
        bpl -
        lda #0
        sta lit
        sta opened
        sta gcur
        sta gtgt
        ldx #5
-       sta crt,x
        dex
        bpl -
        ldx lstart
        stx ckx
        lda #7
        sta cky
        jsr newsky
; put the hero at the last lantern
restart lda #0
        ldx #inv-hxf
-       sta hxf,x
        dex
        bpl -
        sta hx+1
        lda ckx
        asl a
        asl a
        rol hx+1
        asl a
        rol hx+1
        sta hx
        lda cky
        asl a
        asl a
        asl a
        asl a
        sec
        sbc #4
        sta hy
        lda #0
        sta spt
        sta si
        sta rolln
        sta rollf
        ldx #NFOE-1
-       lda ft,x                ; foes that were about may come back
        beq +
        cmp #F_PUFF
        beq +
        ldy fidx,x
        lda foes,y
        and #$7f
        sta foes,y
+       lda #0
        sta ft,x
        dex
        bpl -
        lda #100
        sta inv
        rts

respawn jsr restart
        jsr drawall
        lda #1
        sta mode
        sta dirty
        rts

; ---------------------------------------------------------------------------
;  hero
; ---------------------------------------------------------------------------
; the tile at hero + X across (units), line A.  Leaves its place in ta, tb
probe   pha
        txa
        clc
        adc hx
        sta t
        lda hx+1
        adc #0
        sta t3
        pla
        sta tb
        lda t
; the tile at line tb and unit t3/A -> A, its place in ta, tb
tileat  .rept 3
        lsr t3
        ror a
        .endrept
        sta ta
        tax
        lda tb
        lsr a
        lsr a
        lsr a
        lsr a
        sta tb
        tay
        jmp gettile
prop    .byte 0,1,1,2,1,0,0,0,0,0,0,0,2,0,0,1   ; 1 solid, 2 from above only

wall    stx t2                  ; anything solid at column X?
        lda hy
        clc
        adc #1
        jsr _p
        bne wallx
        lda hy
        clc
        adc #10
        jsr _p
        bne wallx
        lda hy
        clc
        adc #19
_p      ldx t2
solid   jsr probe               ; at column X, line A
        tax
        lda prop,x
        and #1
wallx   rts

walk    lda inv
        beq +
        dec inv
+       lda inp
        and #I_UP
        beq +
        lda oinp
        and #I_UP
        bne +
        lda #6                  ; a jump pressed a little early still counts
        sta jbuf
+       lda jbuf
        beq +
        dec jbuf
+       lda inp
        and #I_LEFT
        beq _nl
        lda #1
        sta face
        lda hvx
        sec
        sbc #5
        bpl _vx
        cmp #<-64
        bcs _vx
        lda #<-64
        bne _vx
_nl     lda inp
        and #I_RIGHT
        beq _nr
        lda #0
        sta face
        lda hvx
        clc
        adc #5
        bmi _vx
        cmp #64
        bcc _vx
        lda #64
        bne _vx
_nr     lda hvx                 ; slow down
        beq _vx
        bmi +
        sec
        sbc #6
        bpl _vx
        lda #0
        beq _vx
+       clc
        adc #6
        bmi _vx
        lda #0
_vx     sta hvx
        lda hxf                 ; across: never more than one unit
        clc
        adc hvx
        bmi _west
        cmp #64
        bcc _xok
        sbc #64
        sta hxf
        ldx #7
        jsr wall
        bne _stop
        inc hx
        bne _down
        inc hx+1
        bne _down
_west   clc
        adc #64
        sta hxf
        lda hx
        ora hx+1
        beq _stop
        ldx #0
        jsr wall
        bne _stop
        lda hx
        bne +
        dec hx+1
+       dec hx
        jmp _down
_stop   lda #0
        sta hvx
_xok    sta hxf
_down   lda jbuf                ; jump
        beq +
        lda coy
        beq +
        lda #<-66
        sta hvy
        lda #0
        sta jbuf
        sta coy
        sta onlift
        lda #1
        sta jmpd
        ldx #FX_JUMP
        jsr sfx
+       lda inp                 ; let go early: a smaller jump
        and #I_UP
        bne +
        lda jmpd
        beq +
        lda hvy
        bpl +
        cmp #<-24
        bcs +
        lda #<-24
        sta hvy
+       lda hvy
        clc
        adc #3
        bmi +
        cmp #80
        bcc +
        lda #80
+       sta hvy
        lda onpl                ; down through a plank
        beq +
        lda inp
        and #I_DOWN
        beq +
        inc hy
        inc hy
+       lda hy
        clc
        adc #20
        sta hfeet
        lda #0
        sta ground
        sta onpl
        lda hvy
        asl a
        asl a
        asl a
        asl a
        clc
        adc hyf
        sta hyf
        php
        lda hvy
        jsr asr4
        plp
        adc hy
        sta hy
        lda hvy
        bpl _fall
        lda hy                  ; going up
        cmp #200
        bcc +
        lda #0
        sta hy
        beq _bump
+       ldx #1
        jsr solid
        bne +
        lda hy
        ldx #6
        jsr solid
        beq _air
+       lda hy
        and #$f0
        clc
        adc #16
        sta hy
_bump   lda #0
        sta hvy
        sta hyf
_air    jmp _items
_fall   ldx #1                  ; going down: ground under either foot?
        jsr foot
        ldx #6
        jsr foot
        lda ground
        beq _lift
_land   lda #0
_land2  sta onlift              ; slot + 1, or none
        lda #0
        sta hvy
        sta hyf
        sta jmpd
        lda #5
        sta coy
        bne _items
_lift   ldx #NFOE-1                  ; a moving platform?
-       lda ft,x
        cmp #F_LIFTH
        bcc _nx
        cmp #F_PUFF
        bcs _nx
        jsr dist
        cmp #7
        bcs _nx
        lda hy
        adc #20
        cmp sy,x
        bcc _nx
        lda sy,x
        adc #4
        cmp hfeet
        bcc _nx
        lda sy,x
        sbc #20
        sta hy
        inx
        txa
        bne _land2
_nx     dex
        bpl -
        lda #0
        sta onlift
_items  lda ground
        bne +
        lda coy
        beq +
        dec coy
+       lda hy
        cmp #152                ; into the water
        bcc +
        lda #0
        sta inv
        ldx #FX_SPLASH
        jmp die
+       clc
        adc #5
        jsr item
        lda hy
        clc
        adc #17
        jsr item
        lda inp                 ; throw a spark
        and #I_FIRE
        beq +
        lda oinp
        and #I_FIRE
        bne +
        lda spt
        bne +
        lda #45
        sta spt
        lda #<-16
        sta spvy
        lda hx
        clc
        adc #2
        sta sxl+SPARK
        lda hx+1
        adc #0
        sta sxh+SPARK
        lda hy
        clc
        adc #9
        sta sy+SPARK
        lda face
        sta sfl+SPARK
        ldx #FX_SPARK
        jsr sfx
+       rts

foot    stx t2                  ; ground under the foot at X?
        lda hy
        clc
        adc #20
        jsr probe
        sta t3
        tax
        lda prop,x
        beq _x
        lsr a
        bcs _on                 ; solid
        lda hy
        adc #20
        and #$f0
        cmp hfeet               ; from above only
        bcc _x
        lda ground
        bne +
        lda #1
        sta onpl
+       lda t3
        cmp #12
        bne _on
        jsr crack
        jmp _on2
_on     lda t3
        cmp #12
        beq _on2
        cmp #3
        beq _on2
        lda #0
        sta onpl
_on2    lda hy
        clc
        adc #20
        and #$f0
        sec
        sbc #20
        sta hy
        lda #1
        sta ground
_x      rts

asr4    .rept 4
        cmp #$80
        ror a
        .endrept
noitem  rts

; what is at the middle of the hero, line A
item    sta itline
        ldx #3
        jsr probe
        cmp #5
        bcc noitem
        bne _n5
        lda #0                  ; mote
        ldx ta
        ldy tb
        jsr settile
        lda #1
        jsr points
        inc motes
        lda motes
        cmp #50
        bne +
        lda #0
        sta motes
        inc lives
        ldx #FX_LIFE
        jmp sfx
+       ldx #FX_MOTE
        jmp sfx
_n5     cmp #6
        beq light
        cmp #8
        beq _thorn
        cmp #9
        beq _spring
        cmp #10
        bne _x
        lda opened
        beq _x
        lda #3                  ; through the gate
        sta mode
        lda #90
        sta ftm
        lda #$25
        jsr points
        ldx #M_DONE
        jsr msg
        ldx #FX_LIFE
        jmp sfx
_thorn  lda itline
        and #15
        cmp #6
        bcc _x
        ldx #FX_HIT
        gne die
_spring lda itline
        and #15
        cmp #6
        bcc _x
        lda hvy
        bmi _x
        lda #<-92
        sta hvy
        lda #0
        sta jmpd
        sta coy
        ldx #FX_SPRING
        jmp sfx
_x      rts

; light the lantern at ta, tb
light   ldx ta
        stx ckx
        ldy tb
        sty cky
        lda #7
        jsr settile
        inc lit
        lda #$10
        jsr points
        jsr goal
        ldx #FX_LIGHT
        jsr sfx
        lda lit
        cmp lnum
        bne _x
        lda opened
        bne _x
        inc opened              ; the last one: the gate opens
        ldx #3
-       lda gopen,x
        sta tcc+40,x
        dex
        bpl -
        lda #$6f
        sta tco+20
        sta tco+21
        sta tco+22
        sta tco+23
        ldx lgatex
        stx mx
        ldy lgatey
        sty my
        jsr redraw
        dec my
        jsr redraw
        ldx #M_GATE
        jsr msg
        ldx #FX_LIFE
        jsr sfx
_x      rts

die     lda mode
        cmp #1
        bne _x
        lda inv
        bne _x
        lda #2
        sta mode
        lda #<-60
        sta hvy
        lda #70
        sta bonus
        jmp sfx
_x      rts

falling lda hvy                 ; the hero falls out of the picture
        clc
        adc #3
        cmp #81                 ; (it starts at -60)
        bne +
        lda #78
+       sta hvy
        jsr asr4
        clc
        adc hy
        cmp #224
        bcs +
        cmp #168
        bcc +
        lda #168
+       sta hy
        dec bonus
        bne _x
        dec lives
        ldx #1
        stx dirty
        ldx #5
        lda lives
        bne +
        inx
+       stx mode
_x      rts

pose    lda hx                  ; the hero's picture
        sta sxl+HERO
        lda hx+1
        sta sxh+HERO
        lda hy
        cmp #200
        bcc +
        lda #0
+       sta sy+HERO
        lda face
        sta sfl+HERO
        lda #$4a
        sta sco+HERO
        lda inv
        and #4
        eor #4
        sta son+HERO
        ldx #5
        lda mode
        cmp #2
        beq _set
        cmp #3
        bne +
        dec ftm                 ; (level done: wait a little)
        bne +
        inc mode
+       lda coy
        bne _on
        ldx #5
        lda hvy
        bmi _set
        ldx #2
        bne _set
_on     ldx #0
        lda hvx
        beq _set
        inc anim
        lda anim
        lsr a
        lsr a
        and #3
        tax
        inx
_set    stx sfr+HERO
        rts

; distance hero - slot X in units -> A = |d| (255 = far), Y = 1 if the hero is left
dist    ldy #0
        lda hx
        sec
        sbc sxl,x
        sta t
        lda hx+1
        sbc sxh,x
        beq +
        cmp #$ff
        bne _far
        iny
        lda #0
        sbc t
        beq _far
        rts
+       lda t
        rts
_far    lda #255
        rts

; ---------------------------------------------------------------------------
;  crumbling tiles
; ---------------------------------------------------------------------------
crack   ldy #5                  ; ta, tb: already going?
-       lda crt,y
        beq +
        lda crx,y
        cmp ta
        bne +
        lda cry,y
        cmp tb
        beq _x
+       dey
        bpl -
        ldy #5
-       lda crt,y
        beq _new
        dey
        bpl -
_x      rts
_new    lda ta
        sta crx,y
        lda tb
        sta cry,y
        lda #150
        sta crt,y
        rts
crumble lda tick
        and #7
        cmp #6
        bcs _x
        tax                     ; one of the six in each picture
        lda crt,x
        beq _x
        sec
        sbc #8
        sta crt,x
        cmp #126
        bne +
        lda #0
        beq _set
+       cmp #7
        bcs _x
        lda #0
        sta crt,x
        lda #12
_set    ldy cry,x
        pha
        lda crx,x
        tax
        pla
        jmp settile
_x      rts

; ---------------------------------------------------------------------------
;  the spark
; ---------------------------------------------------------------------------
fly     lda spt
        sta son+SPARK
        bne +
        rts
+
        dec spt
        ldx #2                  ; two units a picture
_mv     lda sfl+SPARK
        bne +
        inc sxl+SPARK
        bne _m1
        inc sxh+SPARK
        jmp _m1
+       lda sxl+SPARK
        bne +
        dec sxh+SPARK
        bpl +
        gne _off
+       dec sxl+SPARK
_m1     dex
        bne _mv
        lda spvy
        clc
        adc #3
        sta spvy
        jsr asr4
        clc
        adc sy+SPARK
        cmp #158
        bcs _off
        sta sy+SPARK
                                ; what does it meet?
        adc #3
        sta tb
        lda sxh+SPARK
        sta t3
        lda sxl+SPARK
        clc
        adc #2
        bcc +
        inc t3
+       jsr tileat
        cmp #6
        beq _lamp
        tax
        lda prop,x
        beq _fly
        lsr a
        bcc +
        lda spvy                ; bounce off the ground, stop at a wall
        bmi _off
        lda sy+SPARK
        and #15
        cmp #8
        bcs _off
+       lda spvy
        bmi _fly
        lda #<-36
        sta spvy
_fly    lda tick
        lsr a
        lsr a
        and #1
        clc
        adc #14                 ; its pictures come last
        sta sfr+SPARK
        lda #$7f
        sta sco+SPARK
        rts
_lamp   lda ckx                 ; lit from afar: do not start again there
        pha
        lda cky
        pha
        jsr light
        pla
        sta cky
        pla
        sta ckx
_off    lda #0
        sta spt
        sta son+SPARK
_x      rts

; ---------------------------------------------------------------------------
;  foes
; ---------------------------------------------------------------------------
spawn   ldy si                  ; look at one of the list in each picture
        lda foes,y
        cmp #$ff
        bne +
        lda #0
        sta si
        rts
+       iny
        iny
        sty si
        cmp #0
        bmi _x
        asl a
        sta t
        sec
        sbc camc
        clc
        adc #6
        cmp #52
        bcs _x
        ldx #NFOE-1
-       lda ft,x
        beq _free
        dex
        bpl -
_x      rts
_free   dey
        dey
        tya
        sta fidx,x
        lda foes,y              ; it is about
        ora #$80
        sta foes,y
        iny
        lda foes,y
        pha
        and #15
        asl a
        asl a
        asl a
        asl a
        sta sy,x
        sta fbase,x
        pla
        lsr a
        lsr a
        lsr a
        lsr a
        sta ft,x
        tay
        lda fcol-1,y
        sta sco,x
        lda #0
        sta sxh,x
        sta sfl,x
        sta sfr,x
        sta fvy,x
        lda t
        asl a
        rol sxh,x
        asl a
        rol sxh,x
        sta sxl,x
        lda #$ff
        sta fdir,x
        lda #32
        sta ftm,x
        rts

foe     lda ft,x                ; X = slot
        cmp #F_LIFTH
        bcs +
        jsr near                ; too far away: gone until next time
        bcs _gone
        lda ft,x
+       cmp #F_PUFF
        beq _puff
        ldy #1
        sty son,x
        tay
        dey
        bne +
        jmp snuffer
+       dey
        bne +
        jmp moth
+       dey
        bne +
        jmp hopper
+       jmp lift
_puff   lda #13
        sta sfr,x
        dec ftm,x
        beq _end
        rts
_gone   ldy fidx,x
        lda foes,y
        and #$7f
        sta foes,y
_end    lda #0
        sta ft,x
        sta son,x
        rts

near    lda sxh,x               ; carry set: out of the picture by far
        sta t
        lda sxl,x
        lsr t
        ror a
        lsr t
        ror a
        sec
        sbc camc
        clc
        adc #12
        cmp #64
        rts

fprobe  sta t                   ; tile at foe X + A units, line t2 -> A, Y
        lda t2
        sta tb
        lda sxh,x
        sta t3
        lda sxl,x
        clc
        adc t
        bcc +
        inc t3
+       jsr tileat
        ldx slot
        tay
        rts

step    lda fdir,x              ; one unit on
        bmi +
        lda #0
        sta sfl,x
        inc sxl,x
        bne _x
        inc sxh,x
        rts
+       lda #1
        sta sfl,x
        lda sxl,x
        bne +
        dec sxh,x
+       dec sxl,x
_x      rts
turn    lda fdir,x
        eor #$fe
        sta fdir,x
        rts

ahead   lda sy,x                ; what is in front: Z = clear
        clc
        adc #8
        sta t2
        lda #8
        ldy fdir,x
        bpl +
        lda sxl,x
        ora sxh,x
        beq _w                  ; the end of the world
        lda sxl,x
        sec
        sbc #1
        sta sxl,x
        bcs _z
        dec sxh,x
_z      lda #0
        jsr fprobe
        inc sxl,x
        bne _t
        inc sxh,x
_t      lda prop,y
        and #1
        rts
+       jsr fprobe
        jmp _t
_w      lda #1
        rts

snuffer jsr ahead
        bne _turn
        lda sy,x                ; ground in front?
        clc
        adc #17
        sta t2
        lda #7
        ldy fdir,x
        bpl +
        lda #0
+       jsr fprobe
        lda prop,y
        bne _go
_turn   jsr turn
_go     jsr step
        lda tick
        lsr a
        lsr a
        lsr a
        and #1
        clc
        adc #6
        sta sfr,x
        lda sy,x                ; a lantern alight?  out with it
        clc
        adc #8
        sta t2
        lda #4
        jsr fprobe
        cmp #7
        bne +
        lda #6
        ldx ta
        ldy tb
        jsr settile
        dec lit
        jsr goal
        ldx #FX_SNUFF
        jsr sfx
        ldx slot
+       jmp touch

moth    dec ftm,x
        bne +
        lda #64
        sta ftm,x
        jsr turn
+       jsr step
        lda ftm,x
        and #31
        lsr a
        tay
        lda msin,y
        clc
        adc fbase,x
        sta sy,x
        lda tick
        lsr a
        lsr a
        and #1
        clc
        adc #8
        sta sfr,x
        jmp touch
msin    .char 0,4,8,11,12,11,8,4,0,-4,-8,-11,-12,-11,-8,-4

hopper  lda #10
        sta sfr,x
        lda ftm,x               ; sitting
        beq _air
        dec ftm,x
        bne +
        jsr dist                ; off, towards the hero
        lda #1
        cpy #0
        beq _d
        lda #$ff
_d      sta fdir,x
        lda #<-88
        sta fvy,x
+       jmp touch
_air    inc sfr,x
        jsr ahead
        beq +
        jsr turn
+       jsr step
        lda fvy,x
        clc
        adc #10
        cmp #102                ; (it starts at -88)
        bne +
        lda #92
+       sta fvy,x
        jsr asr4
        clc
        adc sy,x
        cmp #152
        bcc +
        cmp #200
        bcs +
        jmp foe._gone           ; fell in the water
+       sta sy,x
        lda fvy,x
        bmi touch
        lda sy,x
        clc
        adc #16
        sta t2
        lda #4
        jsr fprobe
        lda prop,y
        beq touch
        lda t2
        and #15
        cmp #8
        bcs touch
        lda t2
        and #$f0
        sec
        sbc #16
        sta sy,x
        lda #28
        sta ftm,x

; does foe X meet the spark or the hero?
touch   lda spt
        beq _hero
        lda sxl+SPARK
        sec
        sbc sxl,x
        clc
        adc #4
        cmp #12
        bcs _hero
        lda sxh+SPARK
        cmp sxh,x
        bne _hero
        lda sy+SPARK
        sbc sy,x
        clc
        adc #6
        cmp #22
        bcs _hero
        lda #0
        sta spt
        geq _kill
_hero   lda mode
        cmp #1
        bne _x
        jsr dist
        cmp #6
        bcs _x
        lda hy
        adc #18
        sec
        sbc sy,x                ; feet against its head: 0-34 = they touch
        bcc _x
        cmp #32
        bcs _x
        ldy hvy
        bmi _x                  ; on the way up: let it pass
        cmp #24
        bcs _hurt
        cpy #8
        bcs _stamp
        cmp #13
        bcs _hurt
        rts
_stamp
        lda #<-44               ; stamped on
        sta hvy
        lda #1
        sta jmpd
_kill   lda #F_PUFF
        sta ft,x
        lda #9
        sta ftm,x
        lda fcol+5
        sta sco,x
        lda #5
        jsr points
        ldx #FX_POP
        jsr sfx
        ldx slot
_x      rts
_hurt   ldx #FX_HIT
        jsr die
        ldx slot
        rts

; moving platforms follow the clock
lift    lda #12
        sta sfr,x
        lda sxl,x               ; keep the place
        sta t2
        lda sxh,x
        sta t3
        lda tick                ; 0-63 and back
        and #$7f
        cmp #64
        bcc +
        eor #$7f
+       sta tb
        ldy fidx,x
        lda ft,x
        cmp #F_LIFTV
        beq _vert
        lda foes,y
        and #$7f
        sta ta
        lda #0
        sta sxh,x
        lda ta
        asl a
        asl a
        rol sxh,x
        asl a
        rol sxh,x
        sta sxl,x
        lda tb
        lsr a
        clc
        adc sxl,x
        sta sxl,x
        bcc +
        inc sxh,x
+       lda onlift              ; it takes the hero along
        beq _r
        dec onlift
        cpx onlift
        php
        inc onlift
        plp
        bne _r
        lda sxl,x
        sec
        sbc t2
        clc
        bmi +
        adc hx
        sta hx
        bcc _r
        inc hx+1
        bne _r
+       adc hx
        sta hx
        bcs _r
        dec hx+1
_r      lda foes,y              ; gone when its place is far away
        and #$7f
        asl a
        sec
        sbc camc
        clc
        adc #12
        cmp #64
        bcc +
        jmp foe._gone
+       rts
_vert   lda fbase,x
        clc
        adc tb
        sta sy,x
        lda onlift
        beq _r
        dec onlift
        cpx onlift
        php
        inc onlift
        plp
        bne _r
        lda sy,x
        sec
        sbc #20
        sta hy
        jmp _r

; ---------------------------------------------------------------------------
;  camera: the hero stays near the middle
; ---------------------------------------------------------------------------
camera  lda mode
        bne +
        jmp _title
+
        lda hx
        sec
        sbc cam
        cmp #80
        bcs _east
        cmp #72
        bcc _west
        rts
_east   cmp #82
        bcc _x
        lda cam+1
        cmp #>864
        bcc +
        lda cam
        cmp #<864
        bcs _x
+       lda #1
        sta wdir
        lda cam
        and #3
        cmp #3
        bne +
        lda #1
        jsr _ready
        bcc _x
+       inc cam
        bne +
        inc cam+1
+       ldx #1
        lda cam                 ; which layer moves with this step
        bcs _layer
        bcc _layer
_west   lda cam
        ora cam+1
        beq _x
        lda #$ff
        sta wdir
        lda cam
        and #3
        bne +
        lda #$ff
        jsr _ready
        bcc _x
+       lda cam
        pha
        bne +
        dec cam+1
+       dec cam
        ldx #$ff
        pla
_layer  lsr a
        bcs +
        stx rolln
        rts
+       stx rollf
        ldx #7
        ldy #$ff
        lsr a
        bcc +
        ldx #19
        ldy #7
+       stx rfrom
        sty rto
_x      rts
_ready  cmp hdir                ; may the camera cross into the next column?
        bne _no
        ldy hprog
        cpy #4
        bne _no
        clc
        adc camc
        sta camc
        lda #1
        sta flipreq
        sec
        rts
_no     clc
        rts
_title  lda tick                ; title: only the horizon moves
        and #7
        bne _x
        lda tick
        lsr a
        lsr a
        lsr a
        ldx #1
        bne _layer

; ---------------------------------------------------------------------------
;  colours: every lantern turns more of the sky to gold, from the horizon up
; ---------------------------------------------------------------------------
goal    lda #0                  ; gtgt = 20 * lit / lanterns
        sta dirty
        inc dirty
        ldx lit
        beq _z
-       clc
        adc #20
        dex
        bne -
        dex
        sec
-       inx
        sbc lnum
        bcs -
        txa
_z      sta gtgt
        rts

colours lda gcur
        cmp gtgt
        beq _water
        lda tick
        and #3
        bne _water
        lda gcur
        cmp gtgt
        bcc +
        dec gcur
        gcs _new
+       inc gcur
_new    jsr newsky
_water  lda tick                ; ripples: the sky, upside down
        lsr a
        lsr a
        lsr a
        sta t
        ldx #4
-       txa
        clc
        adc t
        and #3
        tay
        lda ripple,y
        clc
        adc wsky,x
        tay
        lda skyc,y
        sta skyc+21,x
        dex
        bpl -
        lda tick                ; flames
        and #7
        bne _x
        ldx #5
-       lda chars+T_lit[0]*8+3,x
        eor flick,x
        sta chars+T_lit[0]*8+3,x
        lda chars+T_lit[2]*8+3,x
        eor flick+3,x
        sta chars+T_lit[2]*8+3,x
        dex
        bpl -
_x      rts
flick   .byte $30,$c0,$00,$c0,$00,$30,$c0,$03,$00
wsky    .byte 8,7,5,3,1

newsky  lda level               ; mix the evening and the gold: 20 colours each
        asl a
        asl a
        adc level
        asl a
        asl a
        tay
        ldx #0
_l      lda gthr,x
        cmp gcur
        bcs +
        lda gold,x
        bcc _p
+       lda dusk,y
_p      cpx #10
        bcs +
        sta skyc,x
        bcc _n
+       cpx #18
        bcs +
        sta skyc+2,x            ; mist: splits 12-19
        bcc _n
+       bne _m2
        stx t
        ldx #9
-       sta skym,x              ; far mountains
        dex
        bpl -
        ldx t
        sta skyc+10
        sta skyc+11
        bne _n
_m2     sta skym+10             ; town
        sta skym+11
        ldx #7
-       sta skym+20,x
        dex
        bpl -
        ldx #19
_n      iny
        inx
        cpx #20
        bne _l
        lda skyc+19
        sta skyc+20
        lda #0                  ; outlines in the street
        ldx #8
-       sta skym+12,x
        dex
        bpl -
        rts

; ---------------------------------------------------------------------------
;  panel
; ---------------------------------------------------------------------------
points  sed                     ; add A (tens) to the score
        clc
        adc score+2
        sta score+2
        lda score+1
        adc #0
        sta score+1
        lda score
        adc #0
        sta score
        cld
        lda #1
        sta dirty
        rts

PROW    = 23*40
panel   lda #0
        sta dirty
        ldx #0
        ldy #6
-       lda score,x
        jsr hex
        inx
        cpx #3
        bne -
        ldy #18
        lda lit
        jsr dec2
        ldy #21
        lda lnum
        jsr dec2
        ldy #30
        lda motes
        jsr dec2
        ldy #38
        lda lives
dec2    ldx #0                  ; A below 100
        sec
-       sbc #10
        bcc +
        inx
        bne -
+       adc #10
        sta t
        txa
        asl a
        asl a
        asl a
        asl a
        ora t
        ldx #2
hex     pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr _d
        pla
        and #15
_d      ora #$30
        sta scrA+PROW,y
        sta scrA+$800+PROW,y
        iny
        rts

msg     lda msglo,x             ; message X on the bottom line
        sta g0
        lda msghi,x
        sta g0+1
        ldy #39
        lda #$20
-       sta scrA+PROW+40,y
        sta scrA+$800+PROW+40,y
        dey
        bpl -
        ldy #0
        lda (g0),y              ; where, how long
        tax
        iny
        lda (g0),y
        sta t
        iny
-       lda (g0),y
        sta scrA+PROW+40,x
        sta scrA+$800+PROW+40,x
        inx
        iny
        dec t
        bne -
        rts
M_FIRE  = 0
M_GATE  = 7
M_DONE  = 8
M_OVER  = 9
M_END   = 10
msglo   .byte <m0,<m1,<m2,<m3,<m4,<m5,<m6,<m7,<m8,<m9,<m10
msghi   .byte >m0,>m1,>m2,>m3,>m4,>m5,>m6,>m7,>m8,>m9,>m10

; ---------------------------------------------------------------------------
;  tables
; ---------------------------------------------------------------------------
        .include "build/tiles.inc"
tilechr .byte 0,0,0,0
        .byte T_grass,T_earth,T_plank,T_stone
        .byte T_mote,T_lamp,T_lit,T_thorn
        .byte T_spring,T_gatelow,T_gatetop
        .byte T_crumble,T_fence,T_tuft,T_stone
gopen   .byte T_openlow
gstyle  .byte T_grass,T_earth,T_cobble,T_wall,T_roof,T_house
lstyle  .byte 8,0,0,8,16,8
tilecol .byte $0f,$0f           ; upper and lower half; +8 = multicolour
        .byte 0,0,0,0,0,0,0,0
        .byte $7f,$7f           ; mote
        .byte $3e,$2e           ; lantern
        .byte $7f,$4f           ; alight
        .byte $4d,$3d           ; thorns
        .byte $5b,$4a           ; spring
        .byte $3c,$3c,$3c,$3c   ; gate
        .byte $4a,$3a           ; crumbling
        .byte $2a,$2a           ; fence
        .byte $4d,$3d           ; grass
        .byte $3a,$2a           ; crate
;             ground, below, plank, stone
; how much gold it takes to change each colour: sky from the top, mist, layers
dusk    .byte $06,$06,$0e,$16,$1e,$26,$2e,$24,$34,$3b     ; lane
        .byte $1e,$1e,$26,$26,$2e,$2e,$36,$36
        .byte $16,$06
        .byte $05,$0c,$0c,$1c,$1c,$2c,$2c,$3c,$45,$4f     ; orchard
        .byte $1c,$1c,$1c,$2c,$2c,$2c,$3c,$3c
        .byte $1c,$05
        .byte $04,$04,$14,$14,$24,$2b,$32,$3b,$48,$57     ; ridge
        .byte $14,$14,$24,$24,$2b,$2b,$3b,$3b
        .byte $14,$04
        .byte $06,$0e,$0d,$1e,$1d,$2d,$2d,$33,$43,$53     ; arcade
        .byte $1d,$1d,$2d,$2d,$2d,$23,$23,$33
        .byte $1d,$0d
        .byte $02,$02,$0b,$12,$12,$1b,$22,$28,$38,$47     ; roofs
        .byte $12,$12,$14,$14,$24,$24,$24,$2b
        .byte $12,$02
        .byte $00,$00,$06,$04,$06,$14,$16,$24,$26,$34     ; spire
        .byte $06,$06,$04,$04,$16,$16,$14,$14
        .byte $06,$00
