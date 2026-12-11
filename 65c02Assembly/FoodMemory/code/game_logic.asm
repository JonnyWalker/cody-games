; Flips selected card from back to front.
; (stored at CARD_PTR16). If theres two
; open cards already, flips them to their back.
;
; Open cards cannot be flipped back
; (thats cheating).
FLIP_CARD
    ; update and draw score
    SED
    CLC
    LDA SCORE
    ADC #1
    STA SCORE
    CLD

    JSR DRAW_SCORE

    LDA SCORE
    CMP #$99
    BNE _CONTINUE_GAME
    JSR GAME_OVER
_CONTINUE_GAME

    ; set to screen memory
    LDA CARD_PTR16+0
    STA SCREEN_PTR+0
    LDA CARD_PTR16+1
    CLC
    ADC #$C4
    STA SCREEN_PTR+1

    ; check if zero (back of card)
    LDA (SCREEN_PTR)
    BNE _SET_ACTION_COOLDOWN

    ; if two cards are flipped, and we
    ; will now flip the third one, then
    ; flip the last two flipped cards back.
    ; otherwise, skip this code
    DEC FLIPS_UNTIL_TURN_CARDS_BACK
    BNE _skip

    ; preserve card pointer for
    ; the actual card we want to
    ; flip later
    LDA CARD_PTR16
    PHA
    LDA CARD_PTR16 + 1
    PHA

    ; we use SCREEN_PTR because its a
    ; victim variable which is unused
    ; at this point.
    ; we simply check what the displayed
    ; tile in screen memory is, and check
    ; if both tiles at both current open
    ; positions are equal. if so, dont
    ; flip the cards to the back.
    LDA LAST_CARD_FLIPPED_1 + 0
    STA SCREEN_PTR + 0
    LDA LAST_CARD_FLIPPED_1 + 1
    CLC
    ADC #$C4
    STA SCREEN_PTR + 1
    LDA (SCREEN_PTR)
    TAX

    LDA LAST_CARD_FLIPPED_2 + 0
    STA SCREEN_PTR + 0
    LDA LAST_CARD_FLIPPED_2 + 1
    CLC
    ADC #$C4
    STA SCREEN_PTR + 1
    TXA
    CMP (SCREEN_PTR)
    BEQ _dont_flip_cards

    ; flip both last flipped cards to back
    STZ CARD_VALUE ; zero for back of card

    LDA LAST_CARD_FLIPPED_1
    STA CARD_PTR16
    LDA LAST_CARD_FLIPPED_1 + 1
    STA CARD_PTR16 + 1
    JSR DRAW_CARD_AT_CARD_PTR16

    LDA LAST_CARD_FLIPPED_2
    STA CARD_PTR16
    LDA LAST_CARD_FLIPPED_2 + 1
    STA CARD_PTR16 + 1
    JSR DRAW_CARD_AT_CARD_PTR16

_dont_flip_cards
    ; restore card pointer of the
    ; actual card we want to flip
    PLA
    STA CARD_PTR16 + 1
    PLA
    STA CARD_PTR16

    ; we have one card flipped, so we
    ; can flip two more until we need
    ; to flip back
    LDA #2
    STA FLIPS_UNTIL_TURN_CARDS_BACK

_skip
    ; read card value from level
    ; and draw corresponding card
    LDX LEVEL_PTR
    LDA LEVEL, X
    STA CARD_VALUE
    JSR DRAW_CARD_AT_CARD_PTR16

    ; move currently drawn card into last
    ; flipped cards queue and move the
    ; current last card to second to last card
    LDA LAST_CARD_FLIPPED_1
    STA LAST_CARD_FLIPPED_2
    LDA LAST_CARD_FLIPPED_1 + 1
    STA LAST_CARD_FLIPPED_2 + 1

    LDA CARD_PTR16
    STA LAST_CARD_FLIPPED_1
    LDA CARD_PTR16 + 1
    STA LAST_CARD_FLIPPED_1 + 1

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

; wip: game over screen
GAME_OVER
    ; clear with ...
    LDA #$67
    ; replace all characters with empty character
    JSR CLEAR_SCREEN
    STZ SPR0_X
    STZ SPR0_Y

    ; TODO: clean up stack
  _LOOP
    JSR KEY_TO_A        ; A = pressed key
    CMP #"R"
    BNE _LOOP
    JMP SHOW_TITLE_SCREEN