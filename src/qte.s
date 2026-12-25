# Quick-time event for defending Mega Strikes (Mario Strikers Charged Football, Europe Rev 2).
# With a Classic Controller (or a GameCube pad, which the base patch presents as one) every incoming ball
# shows A, B, X or Y. Only the first button counts: the right one puts the goalie's grab on that ball, a wrong
# one (or several at once) lets it through.
# A Wii Remote keeps the original pointer controls.
#
# Game addresses
# GET_CONTROLLER = 0x80335870 (passed to the linker)     # (player input*) -> controller object
# ADD_GRAB = 0x801A6D9C (passed to the linker)     # (x, y, scale, rotation) in f1..f4
# DRAW_BAR = 0x801A83F4 (passed to the linker)     # draws the balls in the bar, after the ball targets
# DRAW_SPRITE = 0x801A7190 (passed to the linker)     # (x, y, texture, w f1, h f2, alpha f3, rotation f4)
.set BALLS,          0x805718B0     # 10 ball targets, 140 bytes each
.set INPUT_MGR,      0x806E15D8     # -> input manager: 188 bytes per channel
.set BAR_SHOWN,      0x806E074C
.set RAW_PAD,        0x806F8D40     # start of the menu section
.set FACES,          0x806F8DE0     # "face" in menu.s: kind of pictures per channel
# assign byte per ball: prompt A 0x10, B 0x40, X 0x08, Y 0x20; low 3 bits = frames shown; 0x80 = decided
.set FACE,           0x78
.set INFOS,          0x8070410C     # "infos" in net.s: what the opponent's mod tells
.set GRACE,          4              # a press this soon after a prompt appeared cannot be an answer to it

    .section .text
    .globl h_ctrl, h_press, h_hands, h_place, h_draw, h_test, qte_end

# replaces "bl GET_CONTROLLER" at the top of the defence, every frame: read the face buttons of the defender
h_ctrl:
    stwu    1, -0x10(1)
    mflr    0
    stw     0, 0x14(1)
    bl      GET_CONTROLLER
    lis     11, state@ha
    addi    11, 11, state@l
    stw     24, goalie-state(11)    # the defending goalie (the caller keeps him in r24)
    li      7, 0                    # frames the prompts stay alive
    li      8, 0                    # newly pressed
    li      9, -1                   # nobody here: the opponent defends
    cmpwi   3, 0
    beq     2f
    lwz     9, 4(3)                 # controller channel
2:  stw     9, chan-state(11)
    cmplwi  9, 3
    bgt     1f
    mulli   9, 9, 188
    lis     10, INPUT_MGR@ha
    lwz     10, INPUT_MGR@l(10)
    add     10, 10, 9
    lbz     0, 0x28(10)             # extension type: 2 = Classic Controller
    cmpwi   0, 2
    bne     1f                      # Wii Remote: keep the pointer
    li      7, 6
    lwz     9, chan-state(11)       # physical buttons from menu.s, so the letters are right with every preset
    slwi    9, 9, 1
    addis   9, 9, RAW_PAD@ha
    lhz     9, RAW_PAD@l(9)
    andi.   9, 9, FACE
    lwz     0, prev-state(11)
    stw     9, prev-state(11)
    andc    8, 9, 0
1:  stw     7, live-state(11)
    stw     8, press-state(11)
    lwz     0, 0x14(1)
    mtlr    0
    addi    1, 1, 0x10
    blr

# replaces "bl DRAW_SPRITE" for the open hands: they only follow the pointer, hide them
# (nor does the opponent's hand move if he defends with buttons)
h_hands:
    lis     11, state@ha
    addi    11, 11, state@l
    lwz     0, live-state(11)
    cmpwi   0, 0
    bgtlr
    lwz     0, chan-state(11)
    cmplwi  0, 3
    ble     1f                      # own defence with the Wii Remote
    lis     10, INFOS@ha
    lhz     0, INFOS@l(10)          # two machines, the own one is 0
    andi.   0, 0, 0x0303            # controller of the first player there: 0 Wii Remote
    bnelr
1:  b       DRAW_SPRITE
# replaces "bl DRAW_BAR": pick a button for every ball and draw the prompts on top
h_draw:
    stwu    1, -0x30(1)
    mflr    0
    stw     0, 0x34(1)
    stw     28, 0x20(1)
    stw     29, 0x24(1)
    stw     30, 0x28(1)
    stw     31, 0x2C(1)
    bl      DRAW_BAR
    lis     31, state@ha
    addi    31, 31, state@l
    addi    29, 31, assign-state
    li      0, 0
    stw     0, fly-state(31)
    lwz     3, live-state(31)
    cmpwi   3, 0
    ble     1f
    addi    3, 3, -1
    stw     3, live-state(31)
    lis     4, BAR_SHOWN@ha
    lbz     0, BAR_SHOWN@l(4)       # still 0 during the intro of every defence
    cmpwi   0, 0
    bne     10f
1:  li      0, 0                    # no balls yet: new buttons for the next defence
    stb     0, 0(29)
    b       9f
10:
    lbz     0, 0(29)
    cmpwi   0, 0
    bne     4f

    mftb    4                       # defence starts: random buttons, never the same twice in a row
    li      5, -1
    addi    6, 29, -1
    li      0, 10
    mtctr   0
2:  mulli   4, 4, 20021
    addi    4, 4, 4711
    rlwinm  3, 4, 16, 30, 31
    cmpw    3, 5
    bne     3f
    addi    3, 3, 1
    rlwinm  3, 3, 0, 30, 31
3:  mr      5, 3
    li      0, 8
    slw     0, 0, 3
    stbu    0, 1(6)
    bdnz    2b

4:  lis     30, BALLS@ha
    addi    30, 30, BALLS@l
    li      28, 0
5:  lbz     6, 0(29)
    andi.   0, 6, FACE
    beq     8f                      # this ball is done
    lbz     0, 0x29(30)
    lbz     3, 0x48(30)
    and.    0, 0, 3
    beq     6f
    andi.   0, 6, 7                 # its window is running: count the frames (up to 7), prompt on the ball
    cmpwi   0, 7
    beq     11f
    addi    6, 6, 1
    stb     6, 0(29)
11: mr      7, 30
    lfs     1, c_size-state(31)
    b       7f
6:  lwz     9, goalie-state(31)     # on its way (started, not there yet, not over): show the button early and small
    lbz     0, 0x29(30)
    cmpwi   0, 0
    bne     12f
    lwz     0, 1020(9)              # bit per started ball
    srw     0, 0, 28
    andi.   0, 0, 1
    beq     12f
    slwi    8, 28, 2
    add     8, 8, 9
    lwz     0, 1232(8)              # 1 = saved or let in
    cmpwi   0, 0
    bne     12f
    stw     31, fly-state(31)
    mr      7, 30
    lfs     1, c_pre-state(31)
    b       7f
12: andi.   0, 6, 7
    beq     8f                      # still to come
    li      0, 0x80                 # its window is over
    stb     0, 0(29)
    b       8f
7:  cntlzw  4, 6                    # 8,10,20,40 -> 0..3
    subfic  4, 4, 28
    rlwinm  4, 4, 2, 0, 29
    lwz     5, chan-state(31)       # the pictures this player has chosen (controller map)
    addis   5, 5, FACES@ha
    lbz     5, FACES@l(5)
    rlwimi  4, 5, 4, 26, 27
    addi    5, 31, tex-state
    lwzx    5, 5, 4
    lfs     0, 0(7)
    fctiwz  0, 0
    stfd    0, 8(1)
    lwz     3, 12(1)
    lfs     0, 4(7)
    fctiwz  0, 0
    stfd    0, 8(1)
    lwz     4, 12(1)
    fmr     2, 1
    lfs     3, c_one-state(31)
    lfs     4, c_zero-state(31)
    bl      DRAW_SPRITE
8:  addi    30, 30, 140
    addi    29, 29, 1
    addi    28, 28, 1
    cmpwi   28, 10
    blt     5b
9:  lwz     28, 0x20(1)
    lwz     29, 0x24(1)
    lwz     30, 0x28(1)
    lwz     31, 0x2C(1)
    lwz     0, 0x34(1)
    mtlr    0
    addi    1, 1, 0x30
    blr
    .balign 4
state:
chan:   .long 0
press:  .long 0
prev:   .long 0
live:   .long 0
assign: .space 12
tex:    .long TEX_X, TEX_A, TEX_Y, TEX_B          # letters
        .long CUBE_X, CUBE_A, CUBE_Y, CUBE_B     # buttons of a GameCube pad
        .long POS_U, POS_R, POS_L, POS_D         # place of the button: X above, A right, Y left, B below (Classic Controller)
c_away: .float -2000
c_dx:   .float 25
c_dy:   .float 20
c_zero: .float 0
c_one:  .float 1
c_size: .float 84
c_pre:  .float 56
goalie: .long 0
fly:    .long 0                  # not 0: a button is shown for a ball that is still on its way
qte_end:

# second part, in the zero padding of the first section behind pad.s
    .section .text2, "ax"
# replaces the "grab pressed?" call (r3 = controller, r12/ctr = original function)
h_press:
    lis     11, state@ha
    addi    11, 11, state@l
    lwz     0, live-state(11)
    cmpwi   0, 0
    beqctr
    lwz     3, press-state(11)
    cmpwi   3, 0
    beqlr
    lis     9, BALLS@ha
    addi    9, 9, BALLS@l
    addi    8, 11, assign-state
    li      10, 0
    li      0, 10
    mtctr   0
1:  lbz     0, 0x29(9)
    lbz     7, 0x48(9)
    and.    0, 0, 7
    beq     2f
    lbz     0, 0(8)
    andi.   7, 0, FACE
    beq     2f
    andi.   7, 0, 7
    cmpwi   7, GRACE
    bgelr                           # an open ball is waiting for its answer
    li      10, 1
2:  addi    9, 9, 140
    addi    8, 8, 1
    bdnz    1b
    lwz     0, fly-state(11)        # too early for a ball on its way: costs nothing
    or.     10, 10, 0
    beqlr                           # no open ball: a wasted grab, as in the original
    li      3, 0                    # only a brand-new prompt: ignore the press
    blr

# replaces "bl ADD_GRAB": choose the position from the pressed button instead of the pointer
h_place:
    lis     11, state@ha
    addi    11, 11, state@l
    lwz     10, press-state(11)
    cmpwi   10, 0
    beq     6f
    lis     9, BALLS@ha
    addi    9, 9, BALLS@l
    addi    8, 11, assign-state
    li      7, 0                    # first open ball
    li      0, 10
    mtctr   0
2:  lbz     0, 0x29(9)              # ball in use
    cmpwi   0, 0
    beq     3f
    lbz     0, 0x48(9)              # its time window is running
    cmpwi   0, 0
    beq     3f
    lbz     6, 0(8)
    andi.   0, 6, 7
    cmpwi   0, GRACE
    blt     3f
    andi.   0, 6, FACE
    beq     3f
    cmpw    0, 10                   # exactly this one button
    beq     4f
    cmpwi   7, 0
    bne     3f
    mr      7, 8
3:  addi    9, 9, 140
    addi    8, 8, 1
    bdnz    2b
    cmpwi   7, 0
    beq     1f
    li      0, 0x80                 # wrong button: this ball gets through, hide its prompt
    stb     0, 0(7)
1:  lfs     1, c_away-state(11)     # grab next to everything
    fmr     2, 1
    b       5f
4:  li      0, 0x80                 # done with this ball, hide its prompt
    stb     0, 0(8)
    lfs     1, 0(9)
    lfs     2, 4(9)
    lfs     0, c_dx-state(11)       # the game tests two hands beside the cursor: put one on the ball
    fadds   1, 1, 0
    lfs     0, c_dy-state(11)
    fsubs   2, 2, 0
5:  lfs     4, c_zero-state(11)
6:  b       ADD_GRAB

# replaces "bl HAND_ON_BALL" for the ball in the hint before the first shot: A is enough, there is no pointer
h_test:
    lis     11, state@ha
    addi    11, 11, state@l
    lwz     0, live-state(11)
    cmpwi   0, 0
    beq     1f
    lfs     1, c_one-state(11)
    blr
1:  b       HAND_ON_BALL
