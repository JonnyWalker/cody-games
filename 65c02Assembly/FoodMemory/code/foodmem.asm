; 64tass --mw65c02 --nostart -o foodmem.bin foodmem.asm
; plink -batch -serial \\.\COMX -sercfg "19200,8,1,n,N" < foodmem.bin
; plink -batch -serial "/dev/ttyUSB0" -sercfg "19200,8,1,n,N" < foodmem.bin
.include "codyconstants.asm"

; MARK: - ZP Variables
MEMSPTR   = $20       ; The source pointer for memory-related utility routines (2 bytes)
MEMDPTR   = $22       ; The destination pointer for memory-related utility routines (2 bytes)
MEMSIZE   = $24       ; The size of memory to move for memory-related utility routines (2 bytes)

USED_BY_SID0                = $D0
USED_BY_SID1                = $D1
SCREEN_PTR                  = $D2   ; 16-Bit: used to copy in screen memory
COLOR_MEM_PTR16             = $D4   ; 16-Bit: used to write color data to memory
CARD_COLUMN_INDEX           = $D6   ;  8-Bit: 0-5: used to check if one row of card tiles has been drawn
CHAR_ROM_PTR16              = $DB   ; 16-Bit: used to read tile char data from ROM
CHAR_MEM_PTR16              = $DD   ; 16-Bit: used to write tile char data to memory
COLOR_ROM_PTR               = $DF   ; 16-Bit: used to read tile color data from ROM
FRAME_CTR16                 = $E1   ; 16-Bit: frame counter
MOVEMENT_COOLDOWN_CTR       = $E3   ;  8-Bit: used to slowdown movement
CARD_PTR16                  = $E4   ; 16-Bit: offset into screen memory
LAST_RANDOM_VALUE           = $E6   ;  8-Bit: last used random value
TILE_COUNTER                = $E7   ;  8-Bit: 0-15: used to iterate over tiles in test draw
CARD_VALUE                  = $E8   ;  8-Bit: 0-12 card types, 0 = back of card
LEVEL_PTR                   = $E9   ;  8-Bit: points to card value in level. sync via cursor movement.
ACTION_COOLDOWN_CTR         = $EA   ;  8-Bit: used to slowdown actions
FLIPS_UNTIL_TURN_CARDS_BACK = $EB   ;  8-Bit: how many cards we may open
LAST_CARD_FLIPPED_1         = $EC   ; 16-Bit: last flipped card
LAST_CARD_FLIPPED_2         = $EE   ; 16-Bit: second to last flipped card
SCORE                       = $F0   ;  8-Bit: number of moves, BCD mode (0-99)

; CONSTANTS
CARDS_EACH_ROW = #$06
MOVEMENT_COOLDOWN = #$08        ; how many frames between each movement action
ACTION_COOLDONW = #$14          ; how many frames between each other action
SCRRAM    = $A000               ; Screen memory location
COLRAM    = $D800               ; Color memory location

; Program header for Cody Basic's loader (needs to be first)
.WORD ADDR                      ; Starting address (just like KIM-1, Commodore, etc.)
.WORD (ADDR + LAST - MAIN - 1)  ; Ending address (so we know when we're done loading)

; The actual program.
.LOGICAL    ADDR                ; The actual program gets loaded at ADDR

; print text of length at (row, column)
PRINT .macro text, column, row, length
    LDX #0
 _Print_Text
    LDA \text, X
    STA 50176+\column+\row*40, X ; 50176=$C400, 40 characters each row
    INX
    CPX #\length
    BNE _Print_Text
    .endmacro

MAIN                    ; The program starts running from here
    LDA #$E0            ; Set border color (Bits 0-3) to black=0
                        ; and set color memory to $D800 (A000+14*1024=D800), E=14
    STA VID_COLR        ; VID_COLR=$D002 (see codyconstants.asm)
    LDA #$01            ; Store shared colors (black=0 and white=1)
    STA VID_SCRC        ; VID_SCRC=$D005 (see codyconstants.asm)

    LDA #$07            ; Set VIA data direction register A to 00000111 (pins 0-2 outputs, pins 3-7 inputs)
    STA VIA_DDRA        ; This is required for keyboard input

SHOW_TITLE_SCREEN
    STZ FRAME_CTR16+0         ; FRAME_CTR16=0
    STZ FRAME_CTR16+1
    STZ MOVEMENT_COOLDOWN_CTR ; MOVEMENT_COOLDOWN_CTR=0
    STZ CARD_PTR16+0
    STZ CARD_PTR16+1

    LDA #3
    STA FLIPS_UNTIL_TURN_CARDS_BACK
    STZ SCORE

    ; 16 * 12 = 192

    STZ SPR0_X          ; Hide cursor during title screen by setting sprite pos to (0,0)
    STZ SPR0_Y
    JSR SHOW_TITLE
    JSR CODYSID_LOCAL_MAIN

_WAIT_FOR_SPACE_OR_FIRE
    ; exit loop on space key
    JSR KEY_TO_A
    CMP #" "
    BEQ _WAIT_FOR_SPACE_RELEASE
_CHECK_FOR_FIRE_BUTTON
    ; exit loop on fire button
    LDA #6
    STA VIA_IORA
    JSR READ_JOYSTICK_TO_A
    BIT #16
    BEQ _WAIT_FOR_FIRE_RELEASE

    JMP _WAIT_FOR_SPACE_OR_FIRE

_WAIT_FOR_SPACE_RELEASE
    ; wait for space key to be released
    JSR KEY_TO_A
    CMP #" "
    BNE _NEW_GAME_STARTED
    JMP _WAIT_FOR_SPACE_RELEASE
_WAIT_FOR_FIRE_RELEASE
    ; wait for fire button to be released
    LDA #6
    STA VIA_IORA
    JSR READ_JOYSTICK_TO_A
    BIT #16
    BNE _NEW_GAME_STARTED
    JMP _WAIT_FOR_FIRE_RELEASE

_NEW_GAME_STARTED
    ; disable bitmap mode
    JSR WAITBLANK       ; Wait for the next frame
    LDA #$00
    STA VID_CNTL
    LDA #$95            ; Set character memory to $C800 (A000+5*2048=C800)
                        ; and set screen memory location $C400 (A000+9*1024=C400)
    STA VID_BPTR        ; VID_BPTR=$D003 (see codyconstants.asm)
    JSR INIT_SPRITES

    ; clear with white=1 and black=0
    LDA #$10
    ; replace all characters with empty character
    JSR CLEAR_SCREEN

    ; compute random card positions
    PHP                 ; start of critical section, disable interrupts
    SEI
    JSR INIT_RANDOM
    JSR COMPUTE_RANDOM_LEVEL
    ; compute random card images
    JSR COMPUTE_RANDOM_TILE_SET
    PLP                 ; end of critical section, restore interrupt state

    ; load tile set from game ROM to memory
    JSR COPY_ALL_CHAR_TO_MEMORY
    ; draw open cards (only a debug subroutine)
    ;JSR TEST_DRAW
    JSR DRAW_NEW_GAME
    JSR DRAW_SCORE
    ; Show cursor
    LDA #12+8           ; sprite X
    STA SPR0_X          ; SPR0_X=$D080 (see codyconstants.asm)
    LDA #21+25          ; sprite Y
    STA SPR0_Y          ; SPR0_Y=$D081 (see codyconstants.asm)
    STZ CARD_PTR16+0    ; Keep CARD_PTR16 in sync with cursor pos
    STZ CARD_PTR16+1
    STZ LEVEL_PTR
    STZ ACTION_COOLDOWN_CTR

_GAME_LOOP
    JSR WAITBLANK       ; Wait for the next frame

    INC FRAME_CTR16+0       ; FRAME_CTR16++
    BNE _FRAME_CTR_INC_DONE ; If the lower half of the frame counter is zero we had an overflow and...
    INC FRAME_CTR16+1       ; ...we also have to increment the upper half
_FRAME_CTR_INC_DONE
    JSR EVAL_INPUT
    JSR KEY_TO_A        ; A = pressed key
    CMP #"R"
    BEQ _NEW_GAME
    JMP _GAME_LOOP
_NEW_GAME
    JMP SHOW_TITLE_SCREEN

; MARK: Init

.include "init_game.asm"

; MARK: Drawing

.include "graphics.asm"
.include "draw_cards.asm"
.include "title_screen.asm"

; MARK: Music

.include "codysid_local.asm"

; MARK: I/0

.include "key_input.asm"
.include "input.asm"

; MARK: Logic

.include "game_logic.asm"

; MARK: Utilities

.include "math.asm"
.include "random.asm"

; MARK: Data Segment

.include "tile_set0.asm"
.include "tile_set1.asm"
.include "tile_set2.asm"
.include "tile_set3.asm"
.include "sprites.asm"

; TODO: fix naming (missing underscore)
MEMORY_SETS_PIXELS
    .WORD TILE_SET0
    .WORD TILE_SET1
    .WORD TILE_SET2
    .WORD TILE_SET3

MEMORY_SETS_COLORS
    .WORD COLOR_DATA0
    .WORD COLOR_DATA1
    .WORD COLOR_DATA2
    .WORD COLOR_DATA3

LEVEL
    .BYTE 0,0,0,0,0,0  ; level data.
    .BYTE 0,0,0,0,0,0  ;
    .BYTE 0,0,0,0,0,0  ; 0 if no card assigned,
    .BYTE 0,0,0,0,0,0  ; value 1...12 otherwise.

; End of the entire program
LAST
.ENDLOGICAL
