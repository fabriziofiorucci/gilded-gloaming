; ---------------------------------------------------------------------------
;  sound, once a frame.  Voice 1: melody.  Voice 2: waltz bass, or effects
; ---------------------------------------------------------------------------
newsong php                     ; A = frames to add to each step
        sei
        clc
        adc #5
        sta mtemp
        lda #0
        sta mstep
        sta mbar
        lda #1
        sta mtick
        plp
        rts

music   dec mtick
        beq +
        jmp _play
+
        lda mtemp
        sta mtick
        ldx mbar
        lda mstep
        bne +
        ldy leadp,x             ; a new bar
        lda patof,y
        sta mpos
        lda #1
        sta mrem
+       dec mrem
        bne _b
        ldy mpos                ; a new note: length in the top three bits
        inc mpos
        lda pats,y
        pha
        lsr a
        lsr a
        lsr a
        lsr a
        and #14
        sta mrem
        pla
        and #31
        clc
        adc #LOWNOTE
        tay
        lda notelo,y
        sta mlo
        lda notehi,y
        sta mhi
        lda #$10
        sta mg
        lda #1
        sta mblip
_b      lda mstep               ; oom on 0, pah on 4 and 8
        and #3
        bne _st
        lda bassr,x
        and #$7f
        ldy mstep
        beq _bass1
        clc
        adc #7                  ; the fifth
        cpy #4
        beq _bass1
        adc #8                  ; carry is set: the tenth above the root
        ldy bassr,x
        bpl _bass1
        sbc #0                  ; carry is clear: one less, a minor one
_bass1  tay
        lda notelo,y
        sta bl
        lda notehi,y
        sta bh
        ldy mstep
        lda #4
        cpy #0
        bne +
        lda #9
+       sta bt
_st     ldy mstep
        iny
        cpy #12
        bne +
        ldy #0
        inx
        txa
        and #31
        sta mbar
+       sty mstep
_play   lda mon
        beq +
        lda mg
        ldx mblip               ; a frame of silence before each note
        beq +
        dec mblip
        lda #0
+       sta it
        lda mlo
        sta $ff0e
        lda mhi
        ora #4                  ; (the panel's letters come from ROM)
        sta $ff12
        lda xt
        beq _bass
        dec xt
        lda xlo
        sta $ff0f
        clc
        adc xdl
        sta xlo
        lda xhi
        and #3
        sta $ff10
        lda xhi
        adc xdh
        sta xhi
        lda xctl
        jmp _out
_bass   lda bl
        sta $ff0f
        lda bh
        sta $ff10
        lda bt
        beq _out
        dec bt
        lda mon
        beq _out
        lda #$20
_out    ora it
        ora #6
        sta $ff11
        rts

sfx     php                     ; play effect X
        sei
        lda mode
        beq +
        lda fxt,x
        cmp xt                  ; a long one is not cut by a shorter one
        bcc +
        sta xt
        lda fxlo,x
        sta xlo
        lda fxhi,x
        sta xhi
        lda fxdl,x
        sta xdl
        lda fxdh,x
        sta xdh
        lda fxctl,x
        sta xctl
+       plp
        rts
FX_JUMP=0
FX_SPLASH=1
FX_SPARK=2
FX_HIT=3
FX_SPRING=4
FX_MOTE=5
FX_LIFE=6
FX_LIGHT=7
FX_SNUFF=8
FX_POP=9
fxt     .byte 9,40,7,40,16,5,44,22,24,12
fxlo    .byte $80,$f0,$c0,$c0,$00,$a0,$60,$c0,$80,$c0
fxhi    .byte $02,$03,$03,$02,$02,$03,$02,$02,$03,$03
fxdl    .char 20,-16,-30,-12,24,12,9,14,-20,-28
fxdh    .char 0,-1,-1,-1,0,0,0,0,-1,-1
fxctl   .byte $20,$40,$40,$20,$20,$20,$20,$20,$20,$40
        .include "build/tune.inc"
