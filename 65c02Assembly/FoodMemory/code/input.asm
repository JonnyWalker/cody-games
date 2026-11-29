; MARK: EVAL_KEYBOARD
; Checks for WASD keys and move up, left, down, right and space key
; Waits some time for the next key evaluation
EVAL_KEYBOARD
    LDX MOVEMENT_COOLDOWN_CTR   ; if MOVEMENT_COOLDOWN_CTR == 0: check movement
    BEQ _MOVEMENT
    DEC MOVEMENT_COOLDOWN_CTR   ; else: MOVEMENT_COOLDOWN_CTR-- and check keys again next frame
    RTS
_MOVEMENT
    CMP #"W"
    BNE _CHECK_NEXT_MOVE_KEY0
    JSR UP
_CHECK_NEXT_MOVE_KEY0
    CMP #"A"
    BNE _CHECK_NEXT_MOVE_KEY1
    JSR LEFT
_CHECK_NEXT_MOVE_KEY1
    CMP #"D"
    BNE _CHECK_NEXT_MOVE_KEY2
    JSR RIGHT
_CHECK_NEXT_MOVE_KEY2
    CMP #"S"
    BNE _CHECK_NEXT_MOVE_KEY3
    JSR DOWN
_CHECK_NEXT_MOVE_KEY3

    RTS ; no valid key pressed


; MARK: EVAL_ACTION_KEY
EVAL_ACTION_KEY
    LDX ACTION_COOLDOWN_CTR   ; if ACTION_COOLDOWN_CTR == 0: check movement
    BEQ _ACTION
    DEC ACTION_COOLDOWN_CTR   ; else: ACTION_COOLDOWN_CTR-- and check keys again next frame
    RTS
_ACTION
    CMP #" " ; SPACE key
    BNE _NO_SPACE
    JSR FLIP_CARD
_NO_SPACE
    RTS


; MARK: EVAL_JOYSTICK
; Checks for up, left, down, right joystick inputs and fire button
; Waits some time for the next key evaluation
EVAL_JOYSTICK
    LDX MOVEMENT_COOLDOWN_CTR   ; if MOVEMENT_COOLDOWN_CTR == 0: check movement
    BEQ _MOVEMENT
    DEC MOVEMENT_COOLDOWN_CTR   ; else: MOVEMENT_COOLDOWN_CTR-- and check keys again next frame
    RTS
_MOVEMENT
    LDA #6
    STA VIA_IORA
    JSR READ_JOYSTICK_TO_A
    BIT #1
    BNE _CHECK_NEXT_INPUT0
    JSR UP
_CHECK_NEXT_INPUT0
    JSR READ_JOYSTICK_TO_A
    BIT #2
    BNE _CHECK_NEXT_INPUT1
    JSR DOWN
_CHECK_NEXT_INPUT1
    JSR READ_JOYSTICK_TO_A
    BIT #4
    BNE _CHECK_NEXT_INPUT2
    JSR LEFT
_CHECK_NEXT_INPUT2
    JSR READ_JOYSTICK_TO_A
    BIT #8
    BNE _CHECK_NEXT_INPUT3
    JSR RIGHT
_CHECK_NEXT_INPUT3
    RTS


; MARK: EVAL_JOYSTICK_BUTTON
; check for fire button using individual delay time
EVAL_JOYSTICK_BUTTON
    LDX ACTION_COOLDOWN_CTR   ; if ACTION_COOLDOWN_CTR == 0: check movement
    BEQ _ACTION
    DEC ACTION_COOLDOWN_CTR   ; else: ACTION_COOLDOWN_CTR-- and check keys again next frame
    RTS
_ACTION
    JSR READ_JOYSTICK_TO_A
    BIT #16
    BNE _NO_BUTTON
    JSR FLIP_CARD
_NO_BUTTON
    RTS


; MARK: READ_JOYSTICK_TO_A
READ_JOYSTICK_TO_A
    LDA VIA_IORA
    LSR A
    LSR A
    LSR A
    RTS