; Flips to back of card tile graphics
; at CARD_PTR16 position
FLIP_CARD
_ACTION
    ; set to screen memory
    LDA CARD_PTR16+0
    STA SCREEN_PTR+0
    LDA CARD_PTR16+1
    CLC
    ADC #$C4
    STA SCREEN_PTR+1

    ; check if zero (back of card)
    LDA (SCREEN_PTR)
    BEQ _FLIP_TO_FRONT
_FLIP_TO_BACK
    LDA #$00 ; back of card
    STA CARD_VALUE
    JSR DRAW_CARD_AT_CARD_PTR16
    JMP _SET_ACTION_COOLDOWN
_FLIP_TO_FRONT
    ;read card value from level
    LDX LEVEL_PTR
    LDA LEVEL, X
    STA CARD_VALUE
    JSR DRAW_CARD_AT_CARD_PTR16
    JMP _SET_ACTION_COOLDOWN
_SET_ACTION_COOLDOWN
    LDA ACTION_COOLDONW       ; MOVEMENT_COOLDOWN_CTR = ACTION_COOLDONW
    STA ACTION_COOLDOWN_CTR
    RTS


; Moves cursor up and updates game state
; Exit subroutine after move delay
UP
    LDA SPR0_Y
    CMP #21+25 
    BNE _MOVE_UP
    RTS
_MOVE_UP
    SEC
    SBC #32 
    STA SPR0_Y

    LDA CARD_PTR16+0 ; CARD_PTR16-= 40*4 (four rows)
    SEC
    SBC #(40*4)
    STA CARD_PTR16+0
    LDA CARD_PTR16+1
    SBC #0
    STA CARD_PTR16+1

    LDA LEVEL_PTR    ; LEVEL_PTR-= 6
    SEC
    SBC #$06
    STA LEVEL_PTR

    JMP SET_MOVEMENT_COOLDOWN


; Moves cursor down and updates game state
; Exit subroutine after move delay
DOWN
    LDA SPR0_Y
    CMP #21+25+(32*3)
    BNE _MOVE_DOWN
    RTS
_MOVE_DOWN
    CLC
    ADC #32 
    STA SPR0_Y

    LDA CARD_PTR16+0 ; CARD_PTR16+= 40*4 (four rows)
    CLC
    ADC #(40*4)
    STA CARD_PTR16+0
    LDA CARD_PTR16+1
    ADC #0
    STA CARD_PTR16+1

    LDA LEVEL_PTR    ; LEVEL_PTR+= 6
    CLC
    ADC #$06
    STA LEVEL_PTR

    JMP SET_MOVEMENT_COOLDOWN


; Moves cursor left and updates game state
; Exit subroutine after move delay
LEFT
    LDA SPR0_X
    CMP #12+8
    BNE _MOVE_LEFT
    RTS
_MOVE_LEFT
    SEC
    SBC #16 
    STA SPR0_X

    LDA CARD_PTR16+0 ; CARD_PTR16-= 4 (four columns)
    SEC
    SBC #4
    STA CARD_PTR16+0
    LDA CARD_PTR16+1
    SBC #0
    STA CARD_PTR16+1

    DEC LEVEL_PTR   ; LEVEL_PTR-= 1

    JMP SET_MOVEMENT_COOLDOWN

; Moves cursor right and updates game state
; Exit subroutine after move delay
RIGHT
    LDA SPR0_X
    CMP #12+8+(16*5)
    BNE _MOVE_RIGHT
    RTS
_MOVE_RIGHT
    CLC
    ADC #16 
    STA SPR0_X

    LDA CARD_PTR16+0 ; CARD_PTR16+= 4 (four columns)
    CLC
    ADC #4
    STA CARD_PTR16+0
    LDA CARD_PTR16+1
    ADC #0
    STA CARD_PTR16+1

    INC LEVEL_PTR    ; LEVEL_PTR+= 1

    JMP SET_MOVEMENT_COOLDOWN


; Set delay to enable a more smooth movement
; Exit subroutine 
SET_MOVEMENT_COOLDOWN
    LDA MOVEMENT_COOLDOWN       ; MOVEMENT_COOLDOWN_CTR = MOVEMENT_COOLDOWN
    STA MOVEMENT_COOLDOWN_CTR
    RTS
