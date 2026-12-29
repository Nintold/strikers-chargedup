# Mod menu (Mario Strikers Charged Football, Europe Rev 2): balance settings before a match, button presets in the
# pause menu, context-sensitive buttons. Own text section behind the game's stack; build with tools\Build-Menu.ps1,
# which also generates menu_data.s (letters, strings, value tables).
#
# Game addresses
        .set INPUT_READ,   0x803CC3A4   # WPADRead(channel, record)
        .set CHAN_UPDATE,  0x80373EB8   # input manager: one channel
# VI_BACK = 803C5E94 comes from the linker call
        .set MATCH,        0x806DFDF4
        .set BALL,         0x806DFD20   # +0xC8 = player on the ball
        .set TEAMS,        0x806DFF58   # two teams, +0xA4: four fielders
        .set FE_SCREENS,   0x806E0998   # menu screens outside a match: +4 count, +8 ids
        .set IG_SCREENS,   0x806E09C0   # the same during a match
        .set S_CTRLMAP,    0x68         # pause menu > controller map
        .set S_MII,        0x36         # choice of the Mii before going online
        .set S_MAIN,       1            # main menu
        .set S_TITLE,      0            # title; screen object +222 = 1: faded in, waits for A
        .set S_LOAD,       0x19         # loading screen of a match
        .set S_OPTIONS,    0x1B         # options before a match; screen object +0x15B8 = page
        .set LUTS,         0x80700000   # colour tables, made at the start (memory behind this section)
        .set ROW0, 102                  # balance page: first row, height of a row
        .set ROWH, 30
        .set HANDS,        0x805BDF98   # controller library, 1316 bytes per channel: +0x20 hand x, +0x24 hand y
# Classic Controller buttons (a GameCube pad arrives as one: Z = L, L = ZL)
        .set C_UP, 1
        .set C_LEFT, 2
        .set C_A, 0x10
        .set C_B, 0x40
        .set C_R, 0x200
        .set C_MINUS, 0x1000
        .set C_L, 0x2000
        .set C_ZL, 0x80
        .set C_ZR, 4
        .set LEADER, -6960              # (r13) channel that leads through the menus
        .set C_PLUS, 0x400
        .set C_DOWN, 0x4000
        .set C_RIGHT, 0x8000
        .set ROWS, 9                    # balance rows, the last one resets everything
# Online both consoles calculate the match for themselves and compare (POPUP_NETWORK_SYNC_ERROR): there everything that changes
# the course of a match is as in the original. The game's own test: more than one machine. Uses \reg
        .set MACHINES, -4872            # (r13) -> network manager, +0 number of machines
        .macro  ifnet reg, to
        lwz     \reg, MACHINES(13)
        cmpwi   \reg, 0
        beq     77f
        lwz     \reg, 0(\reg)
        cmpwi   \reg, 1
        bgt     \to
77:
        .endm
        .set ROWS2, 3                   # rows of the second page (options), numbered on from 9

        .text
state:
raw:    .short  0, 0, 0, 0              # physical buttons per channel (also read by qte.s)
prev:   .short  0, 0, 0, 0
preset: .byte   0, 0, 0, 0
latch:  .byte   0, 0, 0, 0              # who had the ball when the last button went down
open:   .byte   0                       # our page of the match options on the screen: 1 balance, 2 options
owner:  .byte   0
sel:    .byte   0
fe:     .byte   0                       # match options are the top screen
board:  .byte   0                       # controller map: our board is loaded instead of the game's picture
anycc:  .byte   0                       # a Classic Controller or GameCube pad is in use
closing: .byte  0                       # frames left while B closes the controller map
page:   .byte   0                       # page the game itself shows (0, 1)
lastdir: .byte  0, 0, 0, 0              # per channel
rep:    .byte   0, 0, 0, 0
level:  .byte   4, 2, 2, 2, 2, 2, 2, 2, 0, 1, 1, 1    # by row; 8 = reset
swallow: .byte  0, 0, 0, 0              # page just closed: hide the buttons until all are released
mine:   .byte   0, 0, 0, 0              # hand is on something of ours: we draw it, the game does not get it
hxy:    .short  0, 0, 0, 0, 0, 0, 0, 0  # hands in pixels of a 640x448 picture
lastxy: .long   0, 0, 0, 0
scrh:   .short  448                     # lines of the finished picture
luts:   .short  0
k320:   .float  320
remkeys: .short 0x1000, C_MINUS, 0x0800, C_A, 0x0400, C_B, 0x0010, C_PLUS, 8, C_UP, 4, C_DOWN, 1, C_LEFT, 2, C_RIGHT
k224:   .float  224
gcf:    .byte   0, 0, 0, 0              # set by src\pad.s (fixed address!): this reading came from a GameCube pad
kind:   .byte   0, 0, 0, 0              # per channel: 0 Wii Remote, 1 Classic Controller, 2 GameCube pad
want:   .byte   0                       # page wanted with a button: 1 next, -1 previous
turn:   .byte   0                       # page change under way, the same
busy:   .byte   0                       # not 0 while the board of the options moves
        .byte   0
seen:   .byte   0, 0, 0, 0              # per channel: frames until a silent controller counts as gone
langoff: .long  0                       # language of the console * TEXTS
turner: .byte   0, 0, 0, 0              # per channel: R 1, L 2 held in a menu
face:   .byte   0, 0, 0, 0              # pictures for the defence (fixed address, read by qte.s): 0 letters, 1 GameCube, 2 place
row:    .byte   0, 0, 0, 0              # controller map: chosen line of that player, 0 layout, 1 pictures

        .section .high, "ax"            # packed, see h_arena. Only what stands above has a fixed address
        .balign 32
high:
# ---------------------------------------------------------------- input
# replaces "bl WPADRead" for controllers with an extension
        .globl  h_read, h_chan, h_vi
h_read: stwu    1, -0x30(1)
        mflr    0
        stw     0, 0x34(1)
        stmw    28, 0x20(1)
        mr      29, 3
        mr      30, 4
        lis     31, state@ha
        addi    31, 31, state@l
        add     5, 31, 29
        li      0, 0
        stb     0, gcf-state(5)
        stb     0, turner-state(5)
        lis     12, INPUT_READ@h
        ori     12, 12, INPUT_READ@l
        mtctr   12
        bctrl
        add     5, 31, 29
        li      4, 60
        lbz     0, 0x29(30)
        cmpwi   0, 0
        bne     2f                      # no reading: keep what we know
        add     5, 31, 29
        li      4, 60
        stb     4, seen-state(5)
        li      4, 0
        lbz     0, 0x28(30)
        cmpwi   0, 2
        bne     1f
        lbz     4, gcf-state(5)
        addi    4, 4, 1
1:      stb     4, kind-state(5)
2:      lbz     0, 0x28(30)
        cmpwi   0, 2
        bne     r_rem
        lbz     0, 0x29(30)
        cmpwi   0, 0
        bne     9f
        li      0, 1
        stb     0, anycc-state(31)
        slwi    5, 29, 1
        add     5, 5, 31
        lhz     28, 0x2A(30)
        lhz     0, 0(5)
        sth     0, prev-state(5)
        sth     28, 0(5)
        bl      input_g
        add     5, 31, 29
        lbz     0, mine-state(5)
        lbz     4, swallow-state(5)
        or      0, 0, 4
        bl      in_cup
        or.     0, 0, 4
        beq     2f
        li      0, 0                    # the menu has the buttons
        bl      keep_home
        addi    4, 30, 0x28
        li      3, 6
        mtctr   3
1:      sthu    0, 2(4)
        bdnz    1b
        b       9f
2:      bl      playing
        cmpwi   3, 0
        beq     3f
        bl      remap
        b       9f
3:      li      4, 0                    # menus: R and L turn pages like plus and minus of the Wii Remote
        andi.   0, 28, C_R|C_ZR
        beq     1f
        ori     4, 4, 1
1:      andi.   0, 28, C_L|C_ZL
        beq     1f
        ori     4, 4, 2
1:      add     5, 31, 29
        stb     4, turner-state(5)
        lbz     4, closing-state(31)    # press A for the user while the hand is on DONE
        addi    4, 4, -11
        cmplwi  4, 11
        bgt     9f
        lbz     0, owner-state(31)
        cmpw    0, 29
        bne     9f
        li      0, 0x0800
        sth     0, 0(30)
        b       9f
# a real Wii Remote only gets our balance page: its buttons in the order of a Classic Controller
r_rem:  add     5, 31, 29
        lbz     0, fe-state(31)
        cmpwi   0, 0
        bne     1f
        lis     3, FE_SCREENS@ha        # and the page for the server on the choice of the Mii
        addi    3, 3, FE_SCREENS@l
        bl      top
        cmpwi   3, S_MII
        beq     1f
        bl      in_cup
        cmpwi   4, 0
        bne     1f
        add     5, 31, 29
        li      0, 0
        stb     0, swallow-state(5)
        b       9f
1:      lhz     6, 0(30)
        li      28, 0
        li      0, 8
        mtctr   0
        lis     7, remkeys@ha
        addi    7, 7, remkeys-2@l
1:      lhzu    8, 2(7)
        lhzu    9, 2(7)
        and.    0, 6, 8
        beq     2f
        or      28, 28, 9
2:      bdnz    1b
        slwi    5, 29, 1
        add     5, 5, 31
        lhz     0, 0(5)
        sth     0, prev-state(5)
        sth     28, 0(5)
        bl      input_g
        add     5, 31, 29
        lbz     0, mine-state(5)
        lbz     4, swallow-state(5)
        or      0, 0, 4
        bl      in_cup
        or.     0, 0, 4
        beq     9f
        li      0, 0
        bl      keep_home
9:      lwz     3, LEADER(13)           # the game only looks at one controller for that: it gets the R and L of all
        cmpw    3, 29
        bne     1f
        lbz     0, fe-state(31)         # the match options have their own way (want)
        cmpwi   0, 0
        bne     1f
        lwz     4, turner-state(31)
        srwi    5, 4, 16
        or      4, 4, 5
        srwi    5, 4, 8
        or      4, 4, 5
        lhz     5, 0(30)
        rlwinm  3, 4, 4, 27, 27         # added to its own plus and minus
        or      5, 5, 3
        rlwinm  3, 4, 11, 19, 19
        or      5, 5, 3
        sth     5, 0(30)
1:      lmw     28, 0x20(1)
        lwz     0, 0x34(1)
        mtlr    0
        addi    1, 1, 0x30
        blr

# r4 = 1 while the page of the tournament is shown
in_cup: lis     4, s_ovl@ha
        lbz     4, s_ovl@l(4)
        rlwinm  4, 4, 31, 31, 31        # 3: both bits, 2 only the upper one
        lis     3, s_ovl@ha
        lbz     3, s_ovl@l(3)
        and     4, 4, 3
        blr

# replaces "bl CHAN_UPDATE" (r3 = input manager, r4 = channel)
h_chan: stwu    1, -0x20(1)
        mflr    0
        stw     0, 0x24(1)
        mulli   0, 4, 188
        add     0, 3, 0
        stw     0, 8(1)
        stw     4, 20(1)
        mulli   4, 4, 1316
        lis     5, HANDS@ha
        addi    5, 5, HANDS@l
        add     5, 5, 4
        stw     5, 24(1)
        lwz     4, 20(1)
        lis     12, CHAN_UPDATE@h
        ori     12, 12, CHAN_UPDATE@l
        mtctr   12
        bctrl
        lis     5, state@ha
        addi    5, 5, state@l
        lwz     4, 20(1)
        bl      mgr
        add     3, 3, 4
        lbz     0, CONNECTED(3)
        cmpwi   0, 0
        bne     4f
        add     3, 5, 4                 # just pulled out: it is not called again, so nothing of it may stay
        stb     0, mine-state(3)
        stb     0, turner-state(3)
        stb     0, seen-state(3)
        lbz     3, owner-state(5)
        cmpw    3, 4
        bne     2f
        stb     0, closing-state(5)
        b       2f
4:      bl      hands
        lis     5, state@ha
        addi    5, 5, state@l
        lwz     4, 20(1)
        add     4, 4, 5
        lbz     0, mine-state(4)
        lbz     4, swallow-state(4)
        or      0, 0, 4
        bl      in_cup
        or.     0, 0, 4
        beq     1f
        li      0, 0
        lwz     3, 8(1)
        bl      keep_two                # gx.s; two nops, so that nothing moves
        sth     0, 0x2A(3)
        nop
        nop
        stw     0, 0x3C(3)
1:      lbz     6, closing-state(5)
        cmpwi   6, 0
        beq     2f
        lwz     4, 20(1)
        lbz     0, owner-state(5)
        cmpw    0, 4
        bne     2f
        addi    6, 6, -1
        stb     6, closing-state(5)
        lwz     3, 24(1)
        lis     4, c_x@ha               # the DONE button, or what cup.s wants
        lwzu    0, c_x@l(4)
        cmpwi   6, 0
        bne     3f
        lwzu    0, c_back2-c_x(4)
3:
        stw     0, 0x20(3)
        lwz     10, 4(4)
        stw     10, 0x24(3)
        lwz     3, 8(1)                 # A down at 22, held, up at 10
        lwz     9, 20(1)
        add     9, 9, 5
        lbz     9, kind-state(9)
        cmpwi   9, 0                    # a real Wii Remote: the place comes from the record, wherever it points to
        bne     3f
        stw     0, 0x54(3)
        stw     10, 0x58(3)
        li      0, 2
        stb     0, 0x92(3)
3:
        cmpwi   6, 22
        bgt     2f
        cmpwi   6, 10
        blt     2f
        li      0, 0x0800
        bne     3f
        stw     0, 0x3C(3)
        b       2f
3:      sth     0, 0(3)
        stw     0, 0x34(3)
        li      4, C_A                  # the menus look at the pad's own button
        sth     4, 0x2A(3)
        cmpwi   6, 22
        bne     2f
        stw     0, 0x38(3)
2:      lwz     4, 20(1)                # once a frame: with the first controller there is, whatever its number
        bl      mgr
3:      addic.  4, 4, -1
        blt     4f
        add     6, 3, 4
        lbz     0, CONNECTED(6)
        cmpwi   0, 0
        beq     3b
        b       1f
4:      bl      net_tick
        bl      mt_tick
        bl      cup_tick
        bl      srv_tick
        bl      sum_tick
1:
        bl      set_tk2                 # gx.s
        bl      apply
        lwz     0, 0x24(1)
        mtlr    0
        addi    1, 1, 0x20
        blr

# in h_chan's frame: r4 = channel -> r3 = input manager
        .set    CONNECTED, 752          # there: byte per channel
mgr:    mulli   0, 4, 188
        lwz     3, 8(1)
        subf    3, 0, 3
        blr

# r3 = screen list pointer address -> r3 = id of the top screen, -1 if none
top:    lwz     3, 0(3)
        srwi    0, 3, 25
        cmpwi   0, 0x40                 # 80000000..81FFFFFF
        bne     1f
        lwz     4, 4(3)
        addi    4, 4, -1
        cmplwi  4, 30
        bgt     1f
        slwi    4, 4, 2
        add     3, 3, 4
        lwz     3, 8(3)
        blr
1:      li      3, -1
        blr

# in h_chan's frame (shifted by nothing, no frame of its own): position of the hand, and whether it is on our things
hands:  mflr    12
        lis     3, FE_SCREENS@ha
        addi    3, 3, FE_SCREENS@l
        stw     12, 28(1)
        bl      top
        lis     6, state@ha
        addi    6, 6, state@l
        lwz     5, 20(1)                # channel
        add     7, 6, 5
        li      0, 0
        stb     0, mine-state(7)
        cmpwi   3, S_OPTIONS
        beq     1f
        stb     0, fe-state(6)
        stb     0, open-state(6)
        lis     4, s_ovl@ha
        lbz     0, s_ovl@l(4)
        cmpwi   0, 3                    # tournament: as well, but for the hand that is moved for the player
        bne     3f
        lbz     0, closing-state(6)
        cmpwi   0, 0
        beq     4f
        lbz     0, owner-state(6)
        cmpw    0, 5
        beq     9f
        b       4f
3:      cmpwi   3, S_MII                # our page on the choice of the Mii: everything is ours
        bne     2f
        lis     3, s_ovl@ha
        lbz     0, s_ovl@l(3)
        cmpwi   0, 0
        bne     4f
2:
        lis     3, IG_SCREENS@ha        # or on our board of the controller map
        addi    3, 3, IG_SCREENS@l
        bl      top
        cmpwi   3, S_CTRLMAP
        bne     9f
        lbz     0, board-state(6)
        cmpwi   0, 0
        beq     9f
        b       4f
1:      li      0, 1
        stb     0, fe-state(6)
        lis     3, FE_SCREENS@ha
        lwz     3, FE_SCREENS@l(3)
        lwz     4, 4(3)
        slwi    4, 4, 2
        add     3, 3, 4
        lwz     3, 0x84(3)              # screen object
        lwz     0, 0x15B8(3)
        stb     0, page-state(6)
        lwz     3, 0x15FC(3)            # 1 = standing still
        addi    3, 3, -1
        stb     3, busy-state(6)
4:      lwz     3, 24(1)
        lfs     0, 0x20(3)
        lfs     1, k320-state(6)
        fmadds  0, 0, 1, 1
        fctiwz  0, 0
        stfd    0, 12(1)
        lwz     8, 16(1)
        lfs     0, 0x24(3)
        lfs     1, k224-state(6)
        fmadds  0, 0, 1, 1
        fctiwz  0, 0
        stfd    0, 12(1)
        lwz     9, 16(1)
        slwi    0, 5, 2
        add     4, 6, 0
        sth     8, hxy-state(4)
        sth     9, hxy+2-state(4)
        lwz     3, 8(1)
        lbz     0, fe-state(6)
        cmpwi   0, 0
        bne     5f
        lis     4, s_ovl@ha
        lbz     0, s_ovl@l(4)
        cmpwi   0, 0
        bne     3f
        cmpwi   9, 398                  # DONE stays the game's
        bge     9f
        addi    0, 8, -36
        cmplwi  0, 568
        bge     9f
        b       3f
5:
        lbz     0, open-state(6)
        cmpwi   0, 0
        beq     9f
        lbz     0, busy-state(6)
        cmpwi   0, 0
        bne     9f
        cmpwi   9, 372                  # BACK, DONE and the arrows stay the game's
        bge     9f
        addi    0, 8, -100
        cmplwi  0, 430
        bge     9f
        cmpwi   9, 62                   # nor the title
        blt     9f
3:      li      0, 1
        stb     0, mine-state(7)
        lis     0, 0x40A0               # the game's own hand goes to the bottom right corner
        stw     0, 0x54(3)
        stw     0, 0x58(3)
9:      lwz     12, 28(1)
        mtlr    12
        blr
# r3 = 1 during a match, 0 in menus and in the pause menu
playing: mflr   12
        lis     3, IG_SCREENS@ha
        addi    3, 3, IG_SCREENS@l
        bl      top
        mtlr    12
        cmpwi   3, 0
        blt     1f
        cmpwi   3, S_CTRLMAP
        beq     1f
        addi    4, 3, -0x50
        cmplwi  4, 7
        ble     1f
        addi    4, 3, -0x5B
        cmplwi  4, 3
        ble     1f
        li      3, 1
        blr
1:      li      3, 0
        blr

# menu keys: r28 = buttons, r29 = channel, r30 = record, r31 = state
input:  mflr    0
        stw     0, 0x18(1)              # in h_read's frame
        add     7, 31, 29
        cmpwi   28, 0
        bne     1f
        li      0, 0
        stb     0, swallow-state(7)
1:      slwi    5, 29, 1
        add     5, 5, 31
        lhz     6, prev-state(5)
        andc    0, 28, 6
        stw     0, 0x14(1)              # newly pressed
        lbz     0, fe-state(31)
        cmpwi   0, 0
        beq     3f
        lwz     3, 0x14(1)
        lbz     4, open-state(31)
        li      0, 1
        andi.   5, 3, C_PLUS|C_R|C_ZR   # plus, R = next, minus, L = previous page
        bne     1f
        li      0, -1
        andi.   5, 3, C_MINUS|C_L|C_ZL
        bne     1f
        cmpwi   4, 0
        beq     8f
        andi.   5, 3, C_B               # on our pages also B
        beq     menu_on
        li      5, 1
        stb     5, swallow-state(7)     # B would leave the options
1:      stb     0, want-state(31)
        b       8f
# pause menu > controller map: D-pad or C-stick left/right changes the preset of that player
3:      bl      in_cup
        cmpwi   4, 0
        beq     4f
        lwz     3, 0x14(1)
        bl      cup_key
        b       8f
4:      bl      playing
        cmpwi   3, 0
        bne     8f
        lis     3, FE_SCREENS@ha        # the same page on the choice of the Mii: X opens and closes it
        addi    3, 3, FE_SCREENS@l
        bl      top
        cmpwi   3, S_MII
        bne     4f
        lis     6, s_ovl@ha
        addi    6, 6, s_ovl@l
        lwz     7, 0x14(1)
        lbz     0, 0(6)
        cmpwi   0, 2
        beq     5f
        cmpwi   0, 0
        bne     1f
        li      0, 2                    # D-pad: the server
        andi.   3, 7, C_UP|C_DOWN|C_LEFT|C_RIGHT
        bne     2f
        andi.   0, 7, 8
        beq     8f
        li      0, 1
        b       2f
5:      mr      3, 7
        bl      srv_key
        b       8f
1:      andi.   0, 7, 8|C_B
        bne     3f
        andi.   0, 7, C_A               # A on the game's BACK
        beq     5f
        slwi    5, 29, 2
        add     5, 5, 31
        lha     9, hxy+2-state(5)
        cmpwi   9, 396
        blt     1f
3:      li      0, 0
2:      stb     0, 0(6)
        add     5, 31, 29
        li      0, 1
        stb     0, swallow-state(5)
        b       8f
4:      lis     3, IG_SCREENS@ha
        addi    3, 3, IG_SCREENS@l
        bl      top
        cmpwi   3, S_CTRLMAP
        bne     8f
        lwz     7, 0x14(1)
        andi.   0, 7, C_B
        beq     1f
        lis     4, c_x@ha
        li      0, 0
        stwu    0, c_x@l(4)
        stw     0, 8(4)
        lis     0, 0x3F64               # 0.89: the DONE button
        stw     0, 4(4)
        stw     0, 12(4)
        li      0, 40
        stb     0, closing-state(31)
        stb     29, owner-state(31)
        b       8f
1:      andi.   0, 7, C_A               # hand and A: left or right half of the own column, on the number or the preset
        beq     5f
        slwi    5, 29, 2
        add     5, 5, 31
        lha     8, hxy-state(5)
        lha     9, hxy+2-state(5)
        addi    9, 9, -73
        cmplwi  9, 96
        bge     8f
        li      11, 24                  # line under the hand; the number (-1) works for the chosen one
        divwu   11, 9, 11
        addi    11, 11, -1
        nop                             # nothing may move (gx.s)
        nop
        nop
        nop
        li      9, 0                    # columns, columns left of ours
        li      10, 0
        li      6, 0
1:      add     5, 31, 6
        lbz     0, seen-state(5)
        cmpwi   0, 0
        beq     2f
        addi    9, 9, 1
        cmpw    6, 29
        bge     2f
        addi    10, 10, 1
2:      addi    6, 6, 1
        cmpwi   6, 4
        blt     1b
        cmpwi   9, 0
        beq     8f
        li      0, CW
        divwu   9, 0, 9
        mullw   10, 10, 9
        subf    8, 10, 8
        addi    8, 8, -CX
        cmplw   8, 9
        bge     8f
        cmpwi   11, 0
        blt     1f
        add     5, 31, 29
        stb     11, row-state(5)
1:      srwi    9, 9, 1
        li      3, 4
        cmpw    8, 9
        blt     6f
        li      3, 8
        b       6f
5:      lha     7, 0x30(30)
        lha     8, 0x32(30)
        lbz     0, 0x28(30)
        cmpwi   0, 2
        beq     1f
        li      7, 0                    # a Nunchuk has something else there
        li      8, 0
1:      bl      dir
6:      add     5, 31, 29
        andi.   0, 3, 3                 # up, down: the other line
        beq     1f
        lbz     4, row-state(5)
        bl      rnext                   # gx.s
        stb     4, row-state(5)
inp8:   b       8f
1:      andi.   0, 3, 12
        beq     8f
        b       rsel                    # gx.s: line 2, vibration; else r0 = line
rsel_b:
        addi    5, 5, preset-state
        cmpwi   0, 0
        beq     1f
        addi    5, 5, face-preset
1:      lbz     4, 0(5)
        andi.   6, 3, 8
        addi    4, 4, 1
        bne     4f
        addi    4, 4, -2
4:      cmpwi   0, 0                    # four layouts, three kinds of pictures
        beq     4f
        cmpwi   4, 0
        bge     5f
        li      4, 2
5:      cmpwi   4, 3
        blt     4f
        li      4, 0
4:      clrlwi  4, 4, 30
        stb     4, 0(5)
        b       8f

menu_on: lbz    0, busy-state(31)
        cmpwi   0, 0
        bne     8f
        lbz     11, open-state(31)
1:      li      6, 0                    # first row and number of rows of this page
        li      12, ROWS
        cmpwi   11, 2
        bne     1f
        li      6, ROWS
        li      12, ROWS2
1:      stw     6, 0x10(1)
        stw     12, 0x0C(1)
        slwi    5, 29, 2
        add     5, 5, 31
        lhz     8, hxy-state(5)
        lha     9, hxy+2-state(5)
        li      10, -1                  # row under the hand
        addi    0, 8, -124
        cmplwi  0, 392
        bge     1f
        addi    0, 9, -ROW0
        li      10, ROWH
        divwu   10, 0, 10
        cmpwi   0, 0
        blt     3f
        cmpw    10, 12
        blt     2f
3:      li      10, -1
        b       1f
2:      add     10, 10, 6
        lwz     0, hxy-state(5)
        lwz     6, lastxy-state(5)
        cmpw    0, 6
        beq     1f
        stw     0, lastxy-state(5)
        stb     10, sel-state(31)
1:      andi.   0, 3, C_A
        beq     5f
        lbz     0, mine-state(7)
        cmpwi   0, 0
        beq     8f
1:      cmpwi   10, 0
        blt     8f
        stb     10, sel-state(31)
        cmpwi   10, ROWS-1
        beq     6f
        bl      rowmax
        add     5, 10, 31
        lbz     4, level-state(5)
        cmpwi   8, 336
        blt     3f
        cmpwi   8, 434
        bge     2f
        cmpwi   4, 0
        beq     8f
        addi    4, 4, -1
        b       4f
2:      cmpw    4, 12
        bge     8f
        addi    4, 4, 1
        b       4f
3:      addi    4, 4, 1                 # on the name: round and round
        cmpw    4, 12
        ble     4f
        li      4, 0
4:      stb     4, level-state(5)
        b       8f
6:      lis     4, defaults@ha          # everything back to the original values
        addi    4, 4, defaults@l
        lwz     0, 0(4)
        stw     0, level-state(31)
        lwz     0, 4(4)
        stw     0, level+4-state(31)
        b       8f
5:      lha     7, 0x30(30)
        lha     8, 0x32(30)
        lbz     0, 0x28(30)
        cmpwi   0, 2
        beq     1f
        li      7, 0                    # a Nunchuk has something else there
        li      8, 0
1:      bl      dir
        cmpwi   3, 0
        beq     8f
        lwz     6, 0x10(1)
        lwz     12, 0x0C(1)
        lbz     5, sel-state(31)
        subf    5, 6, 5
        andi.   0, 3, 1
        beq     1f
        add     5, 5, 12
        addi    5, 5, -1
1:      andi.   0, 3, 2
        beq     1f
        addi    5, 5, 1
1:      cmpw    5, 12
        blt     1f
        subf    5, 12, 5
1:      add     5, 5, 6
        stb     5, sel-state(31)
        cmpwi   5, ROWS-1
        beq     8f
        mr      10, 5
        bl      rowmax
        add     5, 5, 31
        lbz     4, level-state(5)
        andi.   0, 3, 4
        beq     1f
        cmpwi   4, 0
        beq     1f
        addi    4, 4, -1
1:      andi.   0, 3, 8
        beq     1f
        cmpw    4, 12
        bge     1f
        addi    4, 4, 1
1:      stb     4, level-state(5)
        b       8f
8:      lwz     0, 0x18(1)
        mtlr    0
        blr
# r10 = row -> r12 = its highest value
rowmax: li      12, 4
        cmpwi   10, ROWS
        bltlr
        li      12, 1
        blr
# D-pad (r28) or stick (r7, r8) -> r3 = up 1, down 2, left 4, right 8 when newly pressed or repeating, else 0
dir:    li      3, 0
        andi.   0, 28, C_UP
        beq     1f
        li      3, 1
1:      andi.   0, 28, C_DOWN
        beq     1f
        li      3, 2
1:      andi.   0, 28, C_LEFT
        beq     1f
        li      3, 4
1:      andi.   0, 28, C_RIGHT
        beq     1f
        li      3, 8
1:      cmpwi   3, 0
        bne     2f
        cmpwi   8, 250
        blt     1f
        li      3, 1
1:      cmpwi   8, -250
        bgt     1f
        li      3, 2
1:      cmpwi   7, -250
        bgt     1f
        li      3, 4
1:      cmpwi   7, 250
        blt     2f
        li      3, 8
2:      add     5, 31, 29
        lbz     4, lastdir-state(5)
        cmpw    3, 4
        stb     3, lastdir-state(5)
        beq     3f
        li      0, 18                   # frames until it repeats
        stb     0, rep-state(5)
        blr
3:      lbz     4, rep-state(5)
        addi    4, 4, -1
        cmpwi   4, 0
        bgt     4f
        li      4, 6
        stb     4, rep-state(5)
        blr
4:      stb     4, rep-state(5)
        li      3, 0
        blr

# ---------------------------------------------------------------- buttons during a match
# r28 = buttons, r29 = channel, r30 = record, r31 = state
remap:  mflr    0
        stw     0, 0x18(1)
        add     5, 31, 29
        lbz     5, preset-state(5)
        slwi    5, 5, 4
        lis     6, actions@ha
        addi    6, 6, actions@l
        add     6, 6, 5
        lis     7, keys@ha
        addi    7, 7, keys@l
        li      3, 0
        li      0, 8                    # buttons with an action of the preset
        mtctr   0
        addi    6, 6, -2
        addi    7, 7, -2
1:      lhzu    0, 2(7)
        lhzu    8, 2(6)
        and.    0, 0, 28
        beq     2f
        or      3, 3, 8
2:      bdnz    1b
        li      0, 7                    # D-pad, plus, minus, home
        mtctr   0
        lis     8, fixed@ha
        addi    8, 8, fixed-2@l
1:      lhzu    0, 2(7)
        lhzu    9, 2(8)
        and.    0, 0, 28
        beq     2f
        or      3, 3, 9
2:      bdnz    1b
        andi.   0, 28, C_UP|C_DOWN|C_R
        bne     3f
        andi.   0, 28, C_LEFT|C_RIGHT
        bne     3f
        lhz     0, 0(30)                # right stick, as the base patch turned it into the D-pad
        clrlwi  0, 0, 28
        or      3, 3, 0
3:      lhz     0, 0(30)                # HOME on the Wii Remote itself keeps working
        rlwimi  3, 0, 0, 16, 16
        stw     3, 0x14(1)
        slwi    5, 29, 1
        add     5, 5, 31
        lhz     6, prev-state(5)
        andc.   6, 28, 6
        beq     4f                      # the ball only counts at the moment of the press
        bl      ball
        add     5, 31, 29
        stb     3, latch-state(5)
4:      add     5, 31, 29
        lbz     4, latch-state(5)
        lwz     3, 0x14(1)
        andi.   0, 3, 0x20              # trick with the ball, hit without
        beq     5f
        cmpwi   4, 1
        bne     5f
        rlwinm  3, 3, 0, 25, 23         # no hit
        b       6f
5:      andi.   0, 3, 0x10              # sliding tackle while an opponent has the ball
        beq     8f
        cmpwi   4, 2
        bne     8f
6:      lha     5, 0x2C(30)             # in the direction of the left stick
        lha     6, 0x2E(30)
        srawi   7, 5, 31
        xor     8, 5, 7
        subf    8, 7, 8
        srawi   7, 6, 31
        xor     9, 6, 7
        subf    9, 7, 9
        li      7, 2
        cmpw    8, 9
        blt     7f
        cmpwi   5, -60
        bgt     9f
        li      7, 1
        b       9f
7:      cmpwi   9, 60
        blt     9f
        li      7, 8
        cmpwi   6, 0
        bgt     9f
        li      7, 4
9:      or      3, 3, 7
8:      rlwinm  3, 3, 0, 28, 25         # drop the two markers
        sth     3, 0(30)
        lwz     0, 0x18(1)
        mtlr    0
        blr

# r29 = channel -> r3 = 1 this player has the ball, 2 the other team has it, 0 else
ball:   mflr    10
        lis     3, BALL@ha
        lwz     3, BALL@l(3)
        bl      valid
        bne     8f
        lwz     3, 0xC8(3)
        bl      valid
        bne     8f
        mr      11, 3                   # player on the ball
        bl      chanof
        cmpw    3, 29
        li      3, 1
        beq     9f
        lis     8, TEAMS@ha
        addi    8, 8, TEAMS@l-4
        li      9, 2
1:      lwzu    3, 4(8)
        bl      valid
        bne     8f
        mr      7, 3
        addi    6, 3, 0xA0
        li      0, 4
        mtctr   0
2:      lwzu    3, 4(6)
        bl      valid
        bne     3f
        bl      chanof
        cmpw    3, 29
        beq     4f
3:      bdnz    2b
        addic.  9, 9, -1
        bne     1b
        b       8f
4:      lwz     0, 0x314(11)
        cmpw    0, 7
        li      3, 2
        bne     9f
8:      li      3, 0
9:      mtlr    10
        blr

# r3 = player -> r3 = channel of the controller that steers him, -1 if none
chanof: mflr    12
        lwz     3, 0x30C(3)
        bl      valid
        bne     1f
        lwz     3, 0x2DC(3)
        bl      valid
        bne     1f
        lwz     3, 0x40(3)
        bl      valid
        bne     1f
        lwz     3, 8(3)
        mtlr    12
        blr
1:      li      3, -1
        mtlr    12
        blr

# cr0 = eq if r3 is a pointer into the game's memory
valid:  srwi    0, 3, 25
        cmpwi   0, 0x40
        beqlr
        srwi    0, 3, 26
        cmpwi   0, 0x24
        blr

# ---------------------------------------------------------------- balls of a Mega Strike
# replaces "stw r0,164(r30)": r0 = balls the computer aims at (fewest + 0..3), must not exceed the most balls
h_cpu:  lis     11, level@ha
        lbz     11, level@l(11)
        mr      12, 0
        ifnet   3, 7f                   # not r0: that would read address 0
        b       6f
7:      lis     11, netlev@ha
        lbz     11, netlev@l(11)
6:      mr      0, 12
        addi    11, 11, 2
        cmpw    0, 11
        ble     1f
        mr      0, 11
1:      cmpwi   0, 1                    # never aims at no ball at all
        bge     2f
        li      0, 1
2:      stw     0, 164(30)
        lis     11, 0x800B
        ori     11, 11, 0x91A0
        mtctr   11
        bctr
# replaces "lwzx r4,r4,r0": r4 = table of the slides "01".."10", r0 = (balls - 1) * 4, r3 = number next to the meter.
# There is no slide for 0, so slide "10" (never used, 6 is the most) gets the text "0"
h_num:  cmpwi   0, 0
        blt     1f
        lwzx    4, 4, 0
        b       4f
1:      lwz     4, 36(4)
        lwz     7, 12(3)
        lwz     7, 120(7)               # last slide of a ring
        cmpwi   7, 0
        beq     4f
        mr      8, 7
2:      lwz     8, 0(8)
        lwz     9, 64(8)
        cmpwi   9, 0x240                # hash of "10"
        beq     3f
        cmplw   8, 7
        bne     2b
        b       4f
3:      lwz     8, 8(8)                 # its text
        cmpwi   8, 0
        beq     4f
        lis     9, text0@ha
        addi    9, 9, text0@l
        stw     9, 260(8)               # own text ...
        lwz     9, 160(8)
        rlwinm  9, 9, 0, 29, 27         # ... instead of the one from the language file
        stw     9, 160(8)
4:      blr
        .balign 4
text0:  .short  0x30, 0

# replaces "stw r31,820(r30)" at the end of the start of a player's defence (r31 = 0 = first step). With no ball the
# screen would never end, so start where the original is after the last ball: step 6, end 2, waiting time over
h_zero: lwz     11, -10060(13)
        lwz     11, 40(11)
        cmpwi   11, 0
        bne     1f
        stw     11, 848(30)             # 0.0
        bl      nobal
        li      0, 2
        stw     0, 1004(30)
        li      0, 6
        stw     0, 820(30)
        b       2f
1:      stw     31, 820(30)
2:      lis     11, 0x8008
        ori     11, 11, 0xF524
        mtctr   11
        bctr
# replaces "li r3,0" after the computer's goalie has had all balls
h_zcpu: lwz     11, -10060(13)
        lwz     11, 40(11)
        cmpwi   11, 0
        bne     1f
        bl      nobal
1:      li      3, 0
        lis     11, 0x8008
        ori     11, 11, 0xEF4C
        mtctr   11
        bctr
# 0 balls means "no strike running" to the game and it would never leave the defence: count one ball, already over
nobal:  lwz     11, -10060(13)
        li      0, 1
        stw     0, 40(11)
        stw     0, 44(11)
        blr
# replaces "lwz r3,-7040(r13)" where the strike's film starts (r30 = captain). With no ball there is no film and no
# defence: the captain leaves the strike and the other goalie gets the ball, as the game does after a clean sheet
        .macro  far a
        lis     12, \a@h
        ori     12, 12, \a@l
        mtctr   12
        bctrl
        .endm
h_film: lwz     3, -7040(13)
        lwz     0, 912(30)              # number of balls, 0.0 = 0
        cmpwi   0, 0
        beq     1f
        lis     12, 0x8004
        ori     12, 12, 0x929C
        mtctr   12
        bctr
1:      li      4, 100
        far     0x801C54F8              # close the meter
        cmpwi   3, 0
        beq     2f
        li      0, 0
        stb     0, 54(3)                # no film follows: the score comes back with the event below
2:      mr      3, 30
        far     0x8002E060              # leave the strike state (32), as after a tackle
        far     0x801E1D24              # number away, score back
        far     0x80022884              # arc away, clock runs
        lwz     11, -10060(13)
        stw     30, 60(11)              # who had the strike
        li      0, 0
        stw     0, 48(11)               # no goals
        mr      3, 30
        far     0x8004ABAC              # captain runs again
        lwz     3, -10060(13)
        far     0x800581F8              # ball to the goalie
        lis     12, 0x8004
        ori     12, 12, 0x9320
        mtctr   12
        bctr
# ---------------------------------------------------------------- items for shots
# replaces "bl ITEM_METER" after a shot: r3 = player, f1 = 1 for a fully charged shot, else 0.
# The game hands out one item a call at most, so 1.5 and 2 need two calls.
        .set ITEM_METER, 0x80036994
h_shot: stwu    1, -0x20(1)
        mflr    0
        stw     0, 0x24(1)
        stw     31, 0x1C(1)
        mr      31, 3
        lis     5, shotitem@ha
        lfs     0, shotitem@l(5)
        fmuls   1, 1, 0
        stfs    1, 8(1)
1:      lis     5, shotone@ha
        lfs     2, shotone@l(5)
        lfs     1, 8(1)
        lis     12, ITEM_METER@h
        ori     12, 12, ITEM_METER@l
        mtctr   12
        mr      3, 31
        fcmpo   0, 1, 2
        ble     2f
        fsubs   0, 1, 2
        stfs    0, 8(1)
        fmr     1, 2
        bctrl
        b       1b
2:      bctrl
        lwz     31, 0x1C(1)
        lwz     0, 0x24(1)
        mtlr    0
        addi    1, 1, 0x20
        blr
        .ifdef  SHOTLOG                 # test build: every kick with its conditions goes to 80702000
h_log:  lis     12, 0x8070
        ori     12, 12, 0x2400
        lwz     11, 0(12)
        addi    11, 11, 1
        stw     11, 0(12)
        rlwinm  11, 11, 4, 22, 27       # 64 entries of 16 bytes
        add     12, 12, 11
        stw     4, 16(12)               # kind
        stw     7, 20(12)
        lwz     11, 240(3)
        stw     11, 24(12)
        lwz     11, 1148(3)
        lwz     11, 20(11)
        stw     11, 28(12)
        stwu    1, -96(1)
        lis     12, 0x801B
        ori     12, 12, 0x6BCC
        mtctr   12
        bctr
        .endif
shotitem: .float 1
shotone: .float 1

# ---------------------------------------------------------------- balance values
# writes the chosen values; objects read from the ini files only if they hold one of the values from the table
apply:  mflr    12
        bl      unlock
        mtlr    12
        lis     5, tweaks@ha
        addi    5, 5, tweaks@l
        lis     6, level@ha
        addi    6, 6, level@l
        mflr    12
        ifnet   7, 7f
        b       1f
7:      lis     6, netlev@ha            # values of the server, else as in the original
        addi    6, 6, netlev@l
1:      lwz     7, 4(5)
        cmpwi   7, 0
        beq     9f
        lwz     3, 0(5)
        lwz     8, 8(5)
        lbzx    8, 6, 8
        slwi    8, 8, 2
        addi    9, 5, 12
        lwzx    8, 9, 8                 # new value
        cmpwi   3, 0
        beq     5f
        lis     4, MATCH@ha
        lwz     4, MATCH@l(4)
        cmpwi   4, 0
        beq     6f
        lwz     3, 0(3)
        bl      valid
        bne     6f
        lwzx    3, 3, 7
        bl      valid
        bne     6f
        lwz     4, 0(3)
        cmpw    4, 8
        beq     6f
        li      0, 5
        mtctr   0
2:      lwz     0, 0(9)
        cmpw    0, 4
        beq     3f
        addi    9, 9, 4
        bdnz    2b
        b       6f
3:      stw     8, 0(3)
        b       6f
5:      stw     8, 0(7)
6:      addi    5, 5, 32
        b       1b
9:      mtlr    12
        blr

# ---------------------------------------------------------------- drawing, straight into the finished picture
# hook on VISetNextFrameBuffer
h_vi:   stwu    1, -0xA0(1)
        stw     0, 8(1)
        stmw    3, 12(1)
        mfcr    0
        stw     0, 0x84(1)
        mfctr   0
        stw     0, 0x88(1)
        mflr    0
        stw     0, 0x8C(1)
        clrlwi. 31, 3, 2
        b       vi_in                   # gx.s: an emulator has its own way
vi_xfb: oris    31, 31, 0xC000
h_draw: lis     30, state@ha
        addi    30, 30, state@l
        bl      setup_g
        lis     3, IG_SCREENS@ha
        addi    3, 3, IG_SCREENS@l
        bl      top
        cmpwi   3, S_CTRLMAP
        beq     2f
        lis     4, opp@ha
        lbz     0, opp@l(4)
        cmpwi   0, 0
        beq     1f
        lis     4, IG_SCREENS@ha        # the match is put on top of the loading screen (always the first) while that is still to be seen
        lwz     4, IG_SCREENS@l(4)
        srwi    0, 4, 25
        cmpwi   0, 0x40
        bne     1f
        lwz     0, 4(4)
        cmpwi   0, 0
        beq     1f
        lwz     0, 8(4)
        cmpwi   0, S_LOAD
        bne     1f
        lwz     4, 0x88(4)              # the scene: +8 = shown
        lbz     0, 8(4)
        cmpwi   0, 0
        beq     1f
        bl      opp_pic
        b       9f
1:      lis     4, s_ovl@ha
        lbz     0, s_ovl@l(4)
        cmpwi   0, 0
        bne     3f
        lis     3, FE_SCREENS@ha
        addi    3, 3, FE_SCREENS@l
        bl      top
        cmpwi   3, S_MII
        bne     1f
        bl      mii_hint
        b       9f
1:      cmpwi   3, S_TITLE
        bne     1f
        bl      ver_pic
        b       9f
1:      lbz     0, fe-state(30)
        cmpwi   0, 0
        beq     9f
        bl      page_opt
        b       9f
3:      cmpwi   0, 2
        beq     3f
        bgt     4f
        bl      page_mii
        b       9f
3:      bl      page_srv
        b       9f
4:      bl      page_cup
        b       9f
2:      bl      page_ctl
9:      b       vi_out                  # gx.s
vi_end:
        mtlr    0
        lwz     0, 0x88(1)
        mtctr   0
        lwz     0, 0x84(1)
        mtcr    0
        lwz     0, 8(1)
        lmw     3, 12(1)
        addi    1, 1, 0xA0
        stwu    1, -16(1)               # displaced instruction
        b       VI_BACK

# version of the mod on the title: bottom right, on the line of "press A" and as far from the edge as the game keeps its own texts
ver_pic: mflr   0
        stw     0, 0x94(1)
        lis     4, FE_SCREENS@ha
        lwz     4, FE_SCREENS@l(4)
        lwz     5, 4(4)
        slwi    5, 5, 2
        add     4, 4, 5
        lwz     3, 132(4)
        bl      valid
        bne     1f
        lbz     0, 222(3)
        cmpwi   0, 1
        bne     1f
        lis     5, s_ver@ha
        addi    5, 5, s_ver@l
        lhz     3, 0(5)
        subfic  3, 3, 596
        li      4, 403
        lis     6, (LUTS+1024*lut_n)@h
        ori     6, 6, (LUTS+1024*lut_n)@l
        bl      text
1:      lwz     0, 0x94(1)
        mtlr    0
        blr

# r3 = x, r4 = y, r5 = width, r6 = height (pixels, x and width even), r7 = colour (Y U Y V), or the number of a style: from one colour at
# the top to another one below with fine lines, like the boards and buttons of the game; BAR has a golden edge as the game marks a choice
rect:   b       rect_in                 # gx.s
rect_go:
        li      9, 448
        add     6, 6, 4
        mullw   4, 4, 8
        mullw   6, 6, 8
        divwu   4, 4, 9
        divwu   6, 6, 9
        subf    6, 4, 6
        mulli   4, 4, 1280
        slwi    3, 3, 1
        add     4, 4, 3
        add     4, 4, 31
        srwi    5, 5, 1
        cmplwi  7, 16
        blt     5f
1:      mtctr   5
        addi    3, 4, -4
2:      stwu    7, 4(3)
        bdnz    2b
        addi    4, 4, 1280
        addic.  6, 6, -1
        bne     1b
        blr
5:      cmpwi   5, 7, BAR
        lis     8, grads@ha
        addi    8, 8, grads@l
        slwi    7, 7, 3
        lwzux   10, 8, 7
        lwz     11, 4(8)
        mr      12, 6
6:      subf    8, 6, 12                # share of the lower colour in 1/256
        slwi    8, 8, 8
        divwu   8, 8, 12
        subfic  9, 8, 256
        lis     0, 0xFF
        ori     0, 0, 0xFF
        and     3, 10, 0                # U and V
        and     7, 11, 0
        mullw   3, 3, 9
        mullw   7, 7, 8
        add     3, 3, 7
        srwi    3, 3, 8
        and     3, 3, 0
        srwi    7, 10, 8                # twice Y
        and     7, 7, 0
        mullw   9, 7, 9
        srwi    7, 11, 8
        and     7, 7, 0
        mullw   8, 7, 8
        add     8, 8, 9
        andc    8, 8, 0
        or      7, 8, 3
        andi.   0, 6, 2
        beq     7f
        addis   7, 7, -0x400
        addi    7, 7, -0x400
7:      bne     5, 8f
        lis     8, ORANGE@h
        ori     8, 8, ORANGE@l
        subf    0, 6, 12
        cmplwi  0, 2
        blt     7f
        cmplwi  6, 2
        bgt     8f
7:      mr      7, 8
8:      mtctr   5
        addi    3, 4, -4
9:      stwu    7, 4(3)
        bdnz    9b
        bne     5, 9f
        stw     8, 0(3)
        stw     8, 0(4)
9:      addi    4, 4, 1280
        addic.  6, 6, -1
        bne     6b
        blr

# r3 = x, r4 = y, r5 = string, r6 = colour table; keeps r28..r31
text:   b       text_in                 # gx.s
text_go:
        li      9, 448
        mullw   4, 4, 8
        divwu   4, 4, 9
        mulli   4, 4, 1280
        slwi    3, 3, 1
        add     4, 4, 3
        add     4, 4, 31
        addi    5, 5, 1                 # behind the width, see lhz below
1:      lbzu    0, 1(5)
        cmpwi   0, 255
        beqlr
        slwi    0, 0, 3
        lis     7, glyphs@ha
        addi    7, 7, glyphs@l
        add     7, 7, 0
        lhz     8, 0(7)                 # width in pairs of pixels
        lhz     9, 2(7)                 # height
        lwz     7, 4(7)
        cmpwi   9, 0
        beq     4f
        addi    7, 7, -1
        mr      10, 4
2:      mtctr   8
        addi    11, 10, -4
3:      lbzu    0, 1(7)
        slwi.   0, 0, 2
        beq     5f                      # nothing there: what is below stays
        lwzx    0, 6, 0
        stw     0, 4(11)
5:      addi    11, 11, 4
        bdnz    3b
        addi    10, 10, 1280
        addic.  9, 9, -1
        bne     2b
4:      slwi    8, 8, 2
        add     4, 4, 8
        b       1b

# the same, r3 = centre
textc:  lhz     0, 0(5)
        srwi    0, 0, 1
        subf    3, 0, 3
        rlwinm  3, 3, 0, 0, 30
        b       text

        .macro  colour reg, name
        lis     \reg, \name@ha
        addi    \reg, \reg, \name@l
        .endm
        .macro  box x, y, w, h, c
        li      3, \x
        li      4, \y
        li      5, \w
        li      6, \h
        lis     7, \c@h
        ori     7, 7, \c@l
        bl      rect
        .endm
        .macro  lut reg, idx
        lis     \reg, (LUTS+1024*\idx)@h
        ori     \reg, \reg, (LUTS+1024*\idx)@l
        .endm
# our board: metal edge, title r5 on a strip in the colours of fire, the rest turquoise. From a page: its frame, lr in r23
board_bg: mflr  23
        mr      22, 5
        box     28, 24, 584, 376, EDGE
        box     36, 32, 568, 360, NIGHT
        box     40, 36, 560, 32, HEAD
        box     40, 71, 560, 317, BODY
        mr      5, 22
        li      3, 320
        li      4, 43
        lis     6, LUT_T@h
        ori     6, 6, LUT_T@l
        bl      textc
        mtlr    23
        blr
        .set    lut_n, 0                # white on a dark strip, orange on it, both on the chosen strip, number on the hand
        .set    lut_v, 1
        .set    lut_s, 2
        .set    lut_o, 3
        .set    lut_h, 4

# lines of the picture (50 Hz has more), colour tables
setup:  lis     3, 0xCC00
        lhz     4, 0x2000(3)            # VTR: visible lines of a field
        rlwinm  4, 4, 28, 22, 31
        lhz     5, 0x2002(3)            # DCR: interlaced or not
        andi.   0, 5, 4
        bne     1f
        slwi    4, 4, 1
1:      cmpwi   4, 400
        blt     2f
        cmpwi   4, 576
        ble     3f
2:      li      4, 448
3:      sth     4, scrh-state(30)
        lhz     0, luts-state(30)
        cmpwi   0, 0
        bnelr
        li      0, 1
        sth     0, luts-state(30)
        lis     3, LUTS@ha
        addi    3, 3, LUTS@l-4
        lis     4, pals@ha
        addi    4, 4, pals@l            # 8 x 16 colours: Y U V 0
        li      5, 9
4:      li      6, 0
        cmpwi   5, 1
        bne     5f
        lis     3, LUT_T@ha
        addi    3, 3, LUT_T@l-4
5:      rlwinm  7, 6, 30, 26, 29        # left pixel
        rlwinm  8, 6, 2, 26, 29         # right pixel
        lwzx    7, 4, 7
        lwzx    8, 4, 8
        rlwinm  9, 7, 0, 0, 7           # Y of the left one
        rlwimi  9, 8, 16, 16, 23        # Y of the right one
        rlwinm  10, 7, 16, 24, 31       # U
        rlwinm  11, 8, 16, 24, 31
        add     10, 10, 11
        srwi    10, 10, 1
        rlwimi  9, 10, 16, 8, 15
        rlwinm  10, 7, 24, 24, 31       # V
        rlwinm  11, 8, 24, 24, 31
        add     10, 10, 11
        srwi    10, 10, 1
        rlwimi  9, 10, 0, 24, 31
        stwu    9, 4(3)
        addi    6, 6, 1
        cmpwi   6, 256
        blt     5b
        addi    4, 4, 64
        addic.  5, 5, -1
        bne     4b
        blr
# match options: our page on the game's empty board, the hands that are on it
page_opt: lbz   0, open-state(30)
        cmpwi   0, 0
        beqlr
        lbz     0, busy-state(30)
        cmpwi   0, 0
        bnelr
        mflr    0
        stw     0, 0x94(1)
        bl      setlang
        li      28, 0
        lbz     0, open-state(30)
        cmpwi   0, 2
        bne     1f
        li      28, ROWS
1:      mulli   29, 28, ROWH
        cmpwi   28, ROWS
        blt     2f
        addi    29, 29, -ROWS*ROWH
2:
        addi    29, 29, ROW0+2          # top of the strip
        lbz     0, sel-state(30)
        lis     7, BACK@h
        ori     7, 7, BACK@l
        lut     27, lut_n
        cmpw    0, 28
        bne     2f
        lis     7, BAR@h
        ori     7, 7, BAR@l
        lut     27, lut_s
2:      li      3, 124
        mr      4, 29
        li      5, 392
        li      6, ROWH-4
        bl      rect
        li      3, 134
        addi    4, 29, 3
        colour  5, row_names
        lwz     0, langoff-state(30)
        add     5, 5, 0
        slwi    0, 28, 2
        lwzx    5, 5, 0
        mr      6, 27
        bl      text
        cmpwi   28, ROWS-1
        beq     5f
        add     4, 30, 28
        lbz     26, level-state(4)
        colour  5, row_values
        lwz     0, langoff-state(30)
        add     5, 5, 0
        mulli   0, 28, 20
        add     5, 5, 0
        slwi    0, 26, 2
        lwzx    5, 5, 0
        li      3, 434
        addi    4, 29, 3
        addi    6, 27, 1024             # the orange one
        bl      textc
        cmpwi   26, 0
        beq     4f
        li      3, 346
        addi    4, 29, 3
        colour  5, s_left
        mr      6, 27
        bl      text
4:      mr      10, 28
        bl      rowmax
        cmpw    26, 12
        beq     5f
        li      3, 498
        addi    4, 29, 3
        colour  5, s_right
        mr      6, 27
        bl      text
5:      addi    28, 28, 1
        cmpwi   28, ROWS
        blt     1b
        beq     hand_all
        cmpwi   28, ROWS+ROWS2
        blt     1b

hand_all: lwz   0, mine-state(30)
        cmpwi   0, 0
        beq     3f
        b       tip_in                  # gx.s; cover the tip of the game's hand with what is left of it
tip_go:
        addi    4, 4, -34
        mulli   4, 4, 1280
        add     4, 4, 31
        li      5, 34
1:      li      0, 13
        mtctr   0
        addi    3, 4, 1224              # from x = 614
        addi    6, 4, 1176
2:      lwzu    0, 4(6)
        stwu    0, 4(3)
        bdnz    2b
        addi    4, 4, 1280
        addic.  5, 5, -1
        bne     1b
tip_done:
3:      li      28, 0
1:      add     4, 30, 28
        lbz     0, mine-state(4)
        cmpwi   0, 0
        beq     2f
        bl      hand
2:      addi    28, 28, 1
        cmpwi   28, 4
        blt     1b
        lwz     0, 0x94(1)
        mtlr    0
        blr

# r28 = channel: the hand with its number; the finger tip is 10 pixels right of the picture's corner
hand:   mflr    0
        stw     0, 0x90(1)
        slwi    5, 28, 2
        add     5, 5, 30
        lha     26, hxy-state(5)
        lha     27, hxy+2-state(5)
        addi    26, 26, -10
        clrrwi  26, 26, 1
        cmpwi   26, 0
        bge     1f
        li      26, 0
1:      cmpwi   26, 640-HAND_W
        ble     1f
        li      26, 640-HAND_W
1:      cmpwi   27, 0
        bge     1f
        li      27, 0
1:      cmpwi   27, 440-HAND_H
        ble     1f
        li      27, 440-HAND_H
1:      mr      3, 26
        mr      4, 27
        colour  7, hand_pic-1
        colour  12, hand_pal
        slwi    0, 28, 4
        add     12, 12, 0
        li      5, HAND_W/2
        li      9, HAND_H
        bl      sprite
        addi    3, 26, 10
        addi    4, 27, 21
        colour  5, digits
        slwi    0, 28, 2
        lwzx    5, 5, 0
        lut     6, lut_h
        slwi    0, 28, 10
        add     6, 6, 0
        bl      text
        lwz     0, 0x90(1)
        mtlr    0
        blr
# r3 = x, r4 = y, r7 = picture - 1 (four bits a pixel, 0 = nothing there), r12 = its colours, r5 = width / 2, r9 = height
sprite: b       sprite_in                 # gx.s
sprite_go:
        mullw   4, 4, 8
        li      6, 448
        divwu   4, 4, 6
        mulli   4, 4, 1280
        slwi    3, 3, 1
        add     4, 4, 3
        add     4, 4, 31
        mr      8, 5
2:      mtctr   8
        addi    11, 4, -4
3:      lbzu    0, 1(7)
        lwzu    10, 4(11)
        rlwinm. 5, 0, 30, 26, 29        # left pixel, 0 = nothing there
        beq     4f
        lwzx    5, 12, 5
        rlwimi  10, 5, 0, 0, 15         # Y, U
        rlwimi  10, 5, 24, 24, 31       # V
4:      rlwinm. 5, 0, 2, 26, 29
        beq     5f
        lwzx    5, 12, 5
        rlwimi  10, 5, 16, 16, 23
        rlwimi  10, 5, 0, 8, 15
        rlwimi  10, 5, 24, 24, 31
5:      stw     10, 0(11)
        bdnz    3b
        addi    4, 4, 1280
        addic.  9, 9, -1
        bne     2b
        blr
# controller map: on our board (picture from the disc) a row for each action, a column for each connected player
        .set    CX, 212                 # columns: from x, together this wide
        .set    CW, 372
page_ctl: lbz   0, board-state(30)
        cmpwi   0, 0
        beqlr
        lis     3, IG_SCREENS@ha
        lwz     3, IG_SCREENS@l(3)
        lwz     4, 4(3)
        slwi    4, 4, 2
        add     3, 3, 4
        lwz     3, 0x84(3)
        lbz     0, 230(3)               # picture there
        cmpwi   0, 0
        beqlr
page_in: li     24, 0                   # number of columns
        addi    3, 30, seen-state-1
        li      0, 4
        mtctr   0
1:      lbzu    4, 1(3)
        cmpwi   4, 0
        beq     2f
        addi    4, 4, -1                # until the next reading sets it again
        stb     4, 0(3)
        cmpwi   4, 0
        beq     2f
        addi    24, 24, 1
2:      bdnz    1b
        cmpwi   24, 0
        beqlr
        mflr    0
        stw     0, 0x94(1)
        bl      setlang
        li      28, 0                   # names of the rows
1:      bl      rowy
        li      3, 60
        mr      4, 29
        li      5, 520
        li      6, 22
        lis     7, BACK@h
        ori     7, 7, BACK@l
        bl      rect
        li      3, 70
        addi    4, 29, 1
        colour  5, act_names
        lwz     0, langoff-state(30)
        add     5, 5, 0
        slwi    0, 28, 2
        bl      rname                   # gx.s
        lut     6, lut_n
        bl      text
        addi    28, 28, 1
        cmpwi   28, 12
        blt     1b
        li      0, CW
        divwu   25, 0, 24
        clrrwi  25, 25, 1               # width of a column
        li      26, CX
        li      27, 0                   # channel
3:      add     4, 30, 27
        lbz     0, seen-state(4)
        cmpwi   0, 0
        beq     8f
        lbz     23, kind-state(4)
        lbz     22, preset-state(4)
        colour  21, act_keys            # Wii Remote, then four presets each for Classic Controller and GameCube pad
        cmpwi   23, 0
        bne     2f
        colour  21, rem_keys
        lwz     0, langoff-state(30)
        add     21, 21, 0
        b       1f
2:      slwi    0, 23, 7
        add     21, 21, 0
        addi    21, 21, -128
        slwi    0, 22, 5
        add     21, 21, 0
1:      li      28, 0                   # number of the player in the colour of the hand
        bl      rowy
        mr      3, 26
        mr      4, 29
        addi    5, 25, -4
        li      6, 22
        colour  7, hand_cols
        slwi    0, 27, 2
        lwzx    7, 7, 0
        bl      rect
        colour  5, digits
        slwi    0, 27, 2
        lwzx    5, 5, 0
        lut     6, lut_h
        slwi    0, 27, 10
        add     6, 6, 0
        bl      cell
        cmpwi   23, 0
        beq     4f
        cmpwi   24, 3                   # narrow columns: arrows next to the number
        blt     4f
        lut     19, lut_h
        slwi    0, 27, 10
        add     19, 19, 0
        bl      arrows
4:      li      28, 1                   # layout and pictures for the defence, the chosen line lighter
4:      bl      rowy
        add     8, 30, 27
        lbz     4, row-state(8)
        addi    0, 4, 1                 # not from r0: it counts as 0 there
        lis     7, BACK@h
        ori     7, 7, BACK@l
        lut     19, lut_n
        cmpwi   23, 0
        beq     5f
        cmpw    0, 28
        bne     5f
        lis     7, BAR@h
        ori     7, 7, BAR@l
        lut     19, lut_s
5:      mr      3, 26
        mr      4, 29
        addi    5, 25, -4
        li      6, 22
        bl      rect
        cmpwi   28, 1
        bne     5f
        colour  5, preset_names
        lwz     0, langoff-state(30)
        add     5, 5, 0
        cmpwi   23, 0
        beq     6f
        addi    0, 22, 1
        slwi    0, 0, 2
        add     5, 5, 0
        b       6f
5:      cmpwi   23, 0
        bne     7f
        colour  5, pointer_key
        lwz     0, langoff-state(30)
        bl      rrem                    # gx.s
        b       6f
7:      colour  5, face_names
        lwz     0, langoff-state(30)
        add     5, 5, 0
        add     8, 30, 27
        lbz     0, face-state(8)
        bl      rval                    # gx.s
        nop
6:      lwz     5, 0(5)
        mr      6, 19
        bl      cell
        cmpwi   23, 0
        beq     5f
        cmpwi   24, 3
        bge     5f
        bl      arrows
5:      addi    28, 28, 1
        cmpwi   28, 4
        blt     4b
        li      28, 4                   # buttons
2:      bl      rowy
        lwz     5, 0(21)
        addi    21, 21, 4
        lut     6, lut_v
        bl      cell
        addi    28, 28, 1
        cmpwi   28, 12
        blt     2b
        add     26, 26, 25
8:      addi    27, 27, 1
        cmpwi   27, 4
        blt     3b
        b       hand_all
# the same on the choice of the Mii, with a board and title of our own
page_mii: mflr  0
        stw     0, 0x98(1)
        box     112, 400, 420, 26, 0x10801080
        bl      setlang
        colour  5, title_names
        lwz     0, langoff-state(30)
        add     5, 5, 0
        lwz     5, 0(5)
        bl      board_bg
        bl      page_in
        lwz     0, 0x98(1)
        mtlr    0
        blr
# r19 = colours: arrows at both ends of the column in line r29
arrows: mflr    18
        addi    3, 26, 2
        addi    4, 29, 1
        colour  5, s_left
        mr      6, 19
        bl      text
        add     3, 26, 25
        addi    3, 3, -20
        addi    4, 29, 1
        colour  5, s_right
        mr      6, 19
        bl      text
        mtlr    18
        blr
# r28 = row -> r29 = its top; a gap below the settings
rowy:   mulli   29, 28, 24
        addi    29, 29, 73
        cmpwi   28, 4
        bltlr
        add     29, 29, 28
        blr
# r5 = string, r6 = colours: into the middle of the column
cell:   addi    3, 25, -4
        srwi    3, 3, 1
        add     3, 3, 26
        addi    4, 29, 1
        b       textc

# where the file of the controller map is named: ours if a Classic Controller or GameCube pad is there. r3, r5 stay
h_cfile: lis    4, state@ha
        addi    4, 4, state@l
        lbz     0, anycc-state(4)
        stb     0, board-state(4)
        cmpwi   0, 0
        lis     4, 0x8052
        addi    4, 4, -24224
        beqlr
        lis     4, f_map@ha
        addi    4, 4, f_map@l
        blr
f_map:  .asciz  "art/fe/ctrlmod.res"
f_tex:  .asciz  "art/ctrlmod.rlt"
        .balign 4
# in place of the call that loads art/global.rlt (r3 name, r4 manager): our file of pictures after it
h_tex:  stwu    1, -0x10(1)
        mflr    0
        stw     0, 0x14(1)
        stw     4, 8(1)
        far     0x802C6CE0
        lwz     4, 8(1)
        stw     3, 8(1)
        lis     3, f_tex@ha
        addi    3, 3, f_tex@l
        far     0x802C6CE0
        lwz     3, 8(1)
        lwz     0, 0x14(1)
        mtlr    0
        addi    1, 1, 0x10
        blr

# replaces "lwz r3,-4952(r13)" where the controller map chooses its picture by language (r30 = scene)
h_map:  lis     4, state@ha
        addi    4, 4, state@l
        lbz     0, board-state(4)
        cmpwi   0, 0
        bne     1f
        lwz     3, -4952(13)
        lis     12, 0x801F
        ori     12, 12, 0x9E64
        mtctr   12
        bctr
1:      bl      setlang                 # -> r5 = language
        addi    3, 30, 232
        lis     4, boardname@ha
        addi    4, 4, boardname@l
        addi    5, 5, '0'
        stb     5, boardend-boardname(4)
        li      5, 0
        far     0x801BE7AC
        lis     12, 0x801F
        ori     12, 12, 0x9EFC
        mtctr   12
        bctr
boardname: .ascii "ctrlmod/board"
boardend: .asciz "0"
        .balign 4
# language the game runs in: [r13-4952]+12 = 1, 7 French, 2 German, 3, 8 Spanish, 4 Italian, else English -> r5 = 0 English,
# 1 German, 2 French, 3 Spanish, 4 Italian, and langoff; uses r0, r3-r5
setlang: li     5, 0
        lwz     3, -4952(13)
        cmpwi   3, 0
        beq     1f
        lwz     3, 12(3)
        cmplwi  3, 8
        bgt     1f
        lis     4, langs@ha
        addi    4, 4, langs@l
        lbzx    5, 4, 3
1:      mulli   0, 5, TEXTS
        lis     4, langoff@ha
        stw     0, langoff@l(4)
        blr
langs:  .byte   0, 2, 1, 3, 4, 0, 0, 2, 3
        .balign 4
        .include "native.s"
        .include "pack1.s"
        .balign 4
defaults: .byte 4, 2, 2, 2, 2, 2, 2, 2
# A, B, X, Y, ZL (GameCube L), L (GameCube Z), R, ZR; then up, down, left, right, plus, minus, home
keys:   .short  0x10, 0x40, 8, 0x20, 0x80, 0x2000, 0x200, 4, 1, 0x4000, 2, 0x8000, 0x400, 0x1000, 0x800
fixed:  .short  8, 4, 1, 2, 0x200, 0x200, 0x8000
# what the game sees: pass 0800, shoot 0400, item 4000, hit 0080, swap items 0040, chip 2000, slide/trick 0002;
# markers: 0010 slide if an opponent has the ball, 0020 trick instead of a hit with the ball
        .balign 2
actions: .short 0x0800, 0x0410, 0x4000, 0x00A0, 0x2000, 0x0040, 0x0002, 0x0410      # standard
        .short  0x0800, 0x0400, 0x4000, 0x0080, 0x2000, 0x0040, 0x0002, 0x0400      # simple
        .short  0x0800, 0x2010, 0x0400, 0x4000, 0x0002, 0x0040, 0x00A0, 0x0400      # football game
        .short  0x0800, 0x0410, 0x2000, 0x0002, 0x4000, 0x0040, 0x00A0, 0x0410      # shoulder buttons
        .balign 4
        .text
# The disc loader takes no more than this section; the rest (section .high: texts, letters, online) lies packed at its end and is
# unpacked into the memory behind it when the program starts.
# Jumped to instead of "lwz r3,12556(r4)" in OSInit: also moves the start of the free memory behind all that
h_arena: stwu   1, -0x50(1)             # packed by tools\Pack.cs, the numbers of the models are explained there
        stmw    18, 0x10(1)
        lis     31, FREE@ha             # the models: memory nobody uses yet
        addi    31, 31, FREE@l
        addi    3, 31, -2
        li      0, 1024
        li      4, 1600
        mtctr   4
1:      sthu    0, 2(3)
        bdnz    1b
        lis     30, (packed-1)@ha
        addi    30, 30, (packed-1)@l
        lis     27, high@ha
        addi    27, 27, high@l
        lis     26, high_end@ha
        addi    26, 26, high_end@l
        li      29, -1                  # range
        li      0, 5
        mtctr   0
1:      lbzu    0, 1(30)
        slwi    28, 28, 8
        or      28, 28, 0
        bdnz    1b
        li      25, 0                   # the last was a copy
2:      cmplw   27, 26
        bge     9f
        addi    4, 25, 1024
        bl      u_bit
        mr.     25, 3
        bne     4f
        li      23, 1                   # a byte
3:      clrlslwi 4, 27, 30, 8
        add     4, 4, 23
        bl      u_bit
        slwi    23, 23, 1
        or      23, 23, 3
        cmplwi  23, 256
        blt     3b
        stb     23, 0(27)
        addi    27, 27, 1
        b       2b
4:      li      4, 1026                 # a copy
        bl      u_bit
        cmpwi   3, 0
        bne     5f
        li      22, 1312
        bl      u_num
        mr      24, 3
5:      li      22, 1040
        bl      u_num
        addi    3, 3, 1
        mtctr   3
        subf    5, 24, 27
6:      lbz     0, 0(5)
        addi    5, 5, 1
        stb     0, 0(27)
        addi    27, 27, 1
        bdnz    6b
        b       2b
u_num:  mflr    21                      # r22 = models, r3 = number
        li      23, 1
1:      add     4, 22, 23
        bl      u_bit
        slwi    23, 23, 1
        or      23, 23, 3
        cmplwi  23, 16
        blt     1b
        addi    20, 23, -16
        slwi    19, 20, 4
        add     19, 19, 22
        addi    19, 19, 16
        li      23, 1
2:      cmpwi   20, 0
        beq     3f
        addi    20, 20, -1
        add     4, 19, 20
        bl      u_bit
        slwi    23, 23, 1
        or      23, 23, 3
        b       2b
3:      mr      3, 23
        mtlr    21
        blr
u_bit:  slwi    4, 4, 1                 # r4 = model, r3 = bit
        lhzx    5, 31, 4
        srwi    6, 29, 11
        mullw   6, 6, 5
        cmplw   28, 6
        bge     1f
        mr      29, 6
        subfic  7, 5, 2048
        srwi    7, 7, 5
        add     5, 5, 7
        li      3, 0
        b       2f
1:      subf    28, 6, 28
        subf    29, 6, 29
        srwi    7, 5, 5
        subf    5, 7, 5
        li      3, 1
2:      sthx    5, 31, 4
        srwi.   0, 29, 24
        bnelr
        lbzu    0, 1(30)
        slwi    29, 29, 8
        slwi    28, 28, 8
        or      28, 28, 0
        blr
9:      mr      6, 26
        lmw     18, 0x10(1)
        addi    1, 1, 0x50
        lis     4, (0x806E7000-4)@ha    # the hooks (Build-Patched.ps1, Build-Qte.ps1) from where they were loaded
        addi    4, 4, (0x806E7000-4)@l
        lis     5, (0x80702900-4)@ha
        addi    5, 5, (0x80702900-4)@l
        li      0, 0x1800/4
        mtctr   0
1:      lwzu    0, 4(4)
        stwu    0, 4(5)
        bdnz    1b
        lis     5, 0x80702900@ha        # it is code as well
        addi    5, 5, 0x80702900@l
1:      dcbst   0, 5
        sync
        icbi    0, 5
        addi    5, 5, 32
        cmplw   5, 6
        ble     1b
        sync
        isync
        lis     3, FREE@ha              # behind that: memory that needs no values at the start
        addi    3, 3, FREE@l
        lis     12, 0x803B
        ori     12, 12, 0x1F8C
        mtctr   12
        bctr
packed: .incbin "packed.bin"
        .balign 4

        .section .high, "ax"
        .balign 32
        .include "net.s"
        .include "srv.s"
        .include "cup.s"
        .balign 4
        .include "menu_data.s"
        .balign 4
        .include "host.s"
        .balign 32
s_pkt:  .space  64                      # question to the server, address (32), list for SOPoll (40)
        .include "gx.s"                 # stands at the end and is entered by branches: so nothing before it moves, and the check sum
                                        # of the game, which contains the branches to our code, stays the one the servers know
        .balign 32
high_end:
        .set    ANSW, high_end          # its answer
        .set    SRV_BUF, ANSW+1024      # the file, S_LEN bytes
        .set    SRV_FD, SRV_BUF+256     # the open file
        .set    LOC_ORG, SRV_FD+192     # places of the game's texts, then ours in its letters (srv.s)
        .set    LOC_BUF, LOC_ORG+4*LOC_N
        .set    KEEP2, LOC_BUF+LOC_LEN  # two keys as they are on the disc (srv.s)
        .set    ERR_BUF, KEEP2+64       # text of a window with an error number (srv.s)
        .set    C_ST, ERR_BUF+ERR_LEN          # what the server says about the tournament (cup.s)
        .set    LUT_T, C_ST+C_LEN       # ninth colour table: titles
        .set    FREE, LUT_T+1024
