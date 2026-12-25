# Tournament of a lobby on an own server (tools\NetCup.cs). In such a lobby our page covers the online menu: the bracket, READY and LOG
# OUT. When the server says that the own match is on, the menus to the search for an opponent are gone through by themselves; the server
# lets the two find only each other. After the match the game comes back to the online menu, and so to this page. Included by menu.s
        .set S_ONLINE,  0x28            # online menu, kind of ranked match, search, "accept?"
        .set S_RANKED,  0x29
        .set S_SEARCH,  0x31
        .set S_ACCEPT,  0x39
        .set C_PHASE,   8               # answer of the server, see AskCup
        .set C_SIZE,    9
        .set C_ME,      11
        .set C_ACT,     12              # 0 not full, 1 may be ready, 2 ready, 3 start, 4 opponent not known yet, 5 out, 6 champion
        .set C_TOK,     13
        .set C_LEFT,    15              # minutes left to be ready, 0 = no limit
        .set C_SLOT,    16
        .set C_NAMES,   32
        .set C_LEN,     128
cup:
c_kind: .byte   0                       # lobby with a tournament
c_have: .byte   0                       # answer there
c_run:  .byte   0                       # 1 on the way to the match, 2 chooses the captain or plays
c_stop: .byte   0                       # on the way back
c_word: .byte   0                       # for the question: number we are ready for, waits on the page, number of the match started last, 0
c_idle: .byte   0
c_last: .byte   0
        .byte   0
c_top:  .long   0                       # screen seen last
c_wait: .short  0                       # frames until the next press
c_time: .short  0                       # frames spent searching
c_sel:  .byte   0                       # 0 READY, 1 LOG OUT
        .balign 4
c_dead: .long   0                       # frames without an answer of the server
        .set C_LOST, 600
c_x:    .float  0                       # where the hand is put for a press (h_chan)
c_y:    .float  0.89
c_back2: .float 0, 0.89                 # and where it goes after it

# every frame, r5 has to be loaded again after it
cup_tick: mflr  12
        lis     10, cup@ha
        addi    10, 10, cup@l
        lis     11, s_ovl@ha
        addi    11, 11, s_ovl@l
        lbz     0, c_kind-cup(10)
        cmpwi   0, 0
        beq     c_off
        lis     3, FE_SCREENS@ha
        addi    3, 3, FE_SCREENS@l
        bl      top
        lwz     0, c_top-cup(10)
        cmpw    0, 3
        beq     1f
        stw     3, c_top-cup(10)
        li      0, 40                   # let it settle
        sth     0, c_wait-cup(10)
1:      lhz     6, c_wait-cup(10)
        cmpwi   6, 0
        beq     1f
        addi    6, 6, -1
        sth     6, c_wait-cup(10)
1:      lbz     7, c_run-cup(10)
        lis     5, C_ST@ha
        addi    5, 5, C_ST@l
        lbz     8, C_ACT(5)
        lbz     9, C_TOK(5)
        cmpwi   3, S_ONLINE
        beq     c_28
        cmpwi   7, 2
        beq     c_off
        cmpwi   3, S_RANKED
        beq     c_29
        cmpwi   3, S_SEARCH
        beq     c_31
        cmpwi   3, S_ACCEPT
        beq     c_39
        addi    0, 3, -2                # captain and team: from here on the game goes its own way
        cmplwi  0, 1
        bgt     c_off
        li      0, 2
        stb     0, c_run-cup(10)
c_off:  lbz     0, 0(11)
        cmpwi   0, 3
        bne     9f
        li      0, 0
        stb     0, 0(11)
        stw     0, c_dead-cup(10)
9:      mtlr    12
        blr
c_on:   li      0, 3
        stb     0, 0(11)
        lbz     5, c_run-cup(10)        # on the way to a match the server is not asked
        cmpwi   5, 0
        li      0, 0
        bne     1f
        lwz     0, c_dead-cup(10)
        addic   0, 0, 1
1:
        stw     0, c_dead-cup(10)
        mtlr    12
        blr
c_28:   li      0, 0
        sth     0, c_time-cup(10)
        cmpwi   7, 1
        beq     2f
        stb     0, c_run-cup(10)
        stb     0, c_stop-cup(10)
        li      0, 1
        stb     0, c_idle-cup(10)
        cmpwi   8, 3                    # our match is on, and this one has not been tried yet
        bne     c_on
        lbz     0, c_last-cup(10)
        cmpw    0, 9
        beq     c_on
        stb     9, c_last-cup(10)
        li      0, 1
        stb     0, c_run-cup(10)
        li      0, 0
        stb     0, c_idle-cup(10)
        b       c_on
2:      lbz     0, c_stop-cup(10)
        cmpwi   0, 0
        bne     3f
        cmpwi   8, 3
        bne     3f
        lis     7, 0x3EA7               # 0.326, 0.4: RANKED MATCH
        lis     8, 0x3ECD
        b       c_press
3:      li      0, 0
        stb     0, c_run-cup(10)
        b       c_on
c_29:   bl      c_back
        beq     c_leave
        lis     7, 0xBCCD               # -0.025, -0.19: ONE PLAYER
        lis     8, 0xBE42
        b       c_press
c_39:   lis     7, 0xBCCD               # -0.025, 0.28: ACCEPT
        lis     8, 0x3E8F
        b       c_press
c_31:   lhz     6, c_time-cup(10)
        addi    6, 6, 1
        sth     6, c_time-cup(10)
        cmpwi   6, 75*60                # nobody comes
        blt     1f
        li      0, 1
        stb     0, c_stop-cup(10)
1:      bl      c_back
        bne     c_on
c_leave: lis    7, 0xBF4D               # -0.8, 0.83: BACK, and LOG OUT in the online menu
        lis     8, 0x3F54
c_press: lhz    0, c_wait-cup(10)       # r7, r8 = place: the leading player's hand goes there and presses A
        cmpwi   0, 0
        bne     c_on
        bl      c_hit
        b       c_on
c_hit:  stw     7, c_x-cup(10)
        stw     8, c_y-cup(10)
        lis     5, state@ha
        addi    5, 5, state@l
        lwz     4, LEADER(13)
        stb     4, owner-state(5)
        mulli   4, 4, 1316
        addis   4, 4, HANDS@ha
        addi    4, 4, HANDS@l
        lwz     0, 0x20(4)
        stw     0, c_back2-cup(10)
        lwz     0, 0x24(4)
        stw     0, c_back2+4-cup(10)
        li      0, 40
        stb     0, closing-state(5)
        li      0, 150
        sth     0, c_wait-cup(10)
        blr
c_back: cmpwi   7, 1                    # cr0 eq: not wanted any more
        bne     1f
        cmpwi   8, 3
        bne     1f
        lbz     0, c_stop-cup(10)
        cmpwi   0, 1
        blr
1:      cmpw    0, 0
        blr

# buttons on the page: r3 = newly pressed, r28 = all, r29 = channel, r31 = state (from "input"). Hand or D-pad
cup_key: mflr   0
        stwu    1, -0x20(1)
        stw     0, 0x24(1)
        stw     3, 8(1)
        lis     10, cup@ha
        addi    10, 10, cup@l
        slwi    5, 29, 2
        add     5, 5, 31
        lha     8, hxy-state(5)
        lha     9, hxy+2-state(5)
        lwz     0, hxy-state(5)
        lwz     4, lastxy-state(5)
        cmpw    0, 4
        beq     1f
        lbz     4, closing-state(31)    # not while it is moved for the player
        cmpwi   4, 0
        bne     1f
        stw     0, lastxy-state(5)
        cmpwi   9, 394
        blt     1f
        li      0, 1
        cmpwi   8, 320
        blt     2f
        li      0, 0
2:      stb     0, c_sel-cup(10)
1:      li      7, 0
        li      8, 0
        bl      dir
        lis     10, cup@ha
        addi    10, 10, cup@l
        andi.   0, 3, 4
        beq     1f
        li      0, 1
        stb     0, c_sel-cup(10)
1:      andi.   0, 3, 8
        beq     1f
        li      0, 0
        stb     0, c_sel-cup(10)
1:      lwz     3, 8(1)
        lbz     7, c_run-cup(10)
        lis     5, C_ST@ha
        addi    5, 5, C_ST@l
        andi.   0, 3, C_PLUS
        bne     3f
        andi.   0, 3, C_B
        bne     4f
        andi.   0, 3, C_A
        beq     9f
        lbz     0, c_sel-cup(10)
        cmpwi   0, 0
        beq     3f
        cmpwi   7, 0
        bne     4f
        lwz     0, c_top-cup(10)        # LOG OUT: the game's own button below our page
        cmpwi   0, S_ONLINE
        bne     9f
        lis     7, 0xBF4D
        lis     8, 0x3F54
        bl      c_hit
        b       9f
3:      cmpwi   7, 0                    # READY or not
        bne     9f
        lbz     4, C_ACT(5)
        addi    4, 4, -1
        cmplwi  4, 1
        bgt     9f
        lbz     4, C_TOK(5)
        lbz     0, c_word-cup(10)
        cmpw    0, 4
        bne     2f
        li      4, 0
2:      stb     4, c_word-cup(10)
        b       9f
4:      li      0, 1                    # B: stop searching, else to LOG OUT
        cmpwi   7, 1
        beq     2f
        stb     0, c_sel-cup(10)
        b       9f
2:      stb     0, c_stop-cup(10)
9:      lwz     0, 0x24(1)
        mtlr    0
        addi    1, 1, 0x20
        blr

# ---- picture. From h_vi (r30 = state, r31 = picture), ends like the other pages with the hands
        .set CELL, 126                  # width of a name
page_cup: mflr  0
        stw     0, 0x94(1)
        box     0, 0, 640, 448, HALL
        bl      setlang
        mulli   0, 5, 4*CUPS
        lis     27, cup_tx@ha
        addi    27, 27, cup_tx@l
        add     27, 27, 0
        lwz     5, 0(27)
        bl      board_bg
        box     60, 348, 520, 28, BACK
        lis     28, cup@ha
        addi    28, 28, cup@l
        lis     26, C_ST@ha
        addi    26, 26, C_ST@l
        lbz     0, c_have-cup(28)
        cmpwi   0, 0
        beq     p_dead
        lbz     25, C_SIZE(26)          # r24 names in this round, r23 first slot of it, r22 height, r21 x, r20 to the next round
        li      0, 256
        divwu   22, 0, 25
        li      21, 56
        li      20, 134
        cmpwi   25, 8
        beq     1f
        li      20, 200
1:      mr      24, 25
        li      23, 0
p_round: li     19, 0                   # which one
p_cell: mullw   29, 19, 22
        srwi    0, 22, 1
        add     29, 29, 0
        addi    29, 29, 72              # middle of it
        add     5, 23, 19
        addi    4, 26, C_SLOT
        lbzx    18, 4, 5                # seat, 255 nobody
        li      17, 255                 # who has won here
        slwi    6, 25, 1
        addi    6, 6, -2
        cmpw    5, 6
        bge     2f
        srwi    5, 5, 1
        add     5, 5, 25
        lbzx    17, 4, 5
        b       3f
2:      mr      17, 18                  # the champion
3:      lis     7, BACK@h
        ori     7, 7, BACK@l
        lut     16, lut_n
        cmpwi   18, 255
        beq     2f
        cmpw    17, 18
        bne     2f
        lis     7, BAR@h
        ori     7, 7, BAR@l
        lut     16, lut_s
2:      mr      3, 21
        addi    4, 29, -13
        li      5, CELL
        li      6, 26
        bl      rect
        cmpwi   18, 255
        beq     5f
        lbz     0, C_ME(26)
        cmpw    0, 18
        bne     2f
        addi    16, 16, 1024            # oneself in orange
2:      mulli   15, 18, 12
        add     15, 15, 26
        addi    5, 15, C_NAMES
        li      6, 10
        li      7, CELL-18
        lbz     0, C_NAMES+10(15)
        cmpwi   0, 0
        beq     1f
        li      7, CELL-40              # room for the goals
1:      bl      s_dyn
        addi    3, 21, 6
        addi    4, 29, -10
        mr      6, 16
        bl      text
        lbz     3, C_NAMES+10(15)       # live goals + 1
        addic.  3, 3, -1
        blt     1f
        li      5, 0
        bl      p_num
        subf    3, 3, 21
        addi    3, 3, CELL-16
        clrrwi  3, 3, 1
        addi    4, 29, -10
        lut     6, lut_v
        bl      text
1:      cmpwi   17, 255                 # still in: ready, plays, not here
        bne     5f
        lbz     0, C_NAMES+11(15)
        lis     7, ORANGE@h
        ori     7, 7, ORANGE@l
        andi.   4, 0, 4
        bne     4f
        lis     7, GREEN@h
        ori     7, 7, GREEN@l
        andi.   4, 0, 2
        bne     4f
        lis     7, RED@h
        ori     7, 7, RED@l
        andi.   4, 0, 1
        bne     5f
4:      addi    3, 21, CELL-10
        addi    4, 29, -9
        li      5, 6
        li      6, 18
        bl      rect
5:      cmpwi   24, 1                   # lines to the next round
        beq     6f
        lis     14, LINE@h
        ori     14, 14, LINE@l
        addi    18, 20, -CELL
        srwi    17, 18, 1
        clrrwi  17, 17, 1
        addi    3, 21, CELL
        addi    4, 29, -1
        mr      5, 17
        li      6, 2
        mr      7, 14
        bl      rect
        addi    16, 21, CELL-2
        add     16, 16, 17
        srwi    6, 22, 1
        andi.   0, 19, 1
        mr      4, 29
        beq     2f
        subf    4, 6, 29
2:      mr      3, 16
        li      5, 2
        mr      7, 14
        bl      rect
        andi.   0, 19, 1
        bne     6f
        mr      3, 16
        srwi    4, 22, 1
        add     4, 4, 29
        subf    5, 17, 18
        addi    5, 5, 2
        li      6, 2
        mr      7, 14
        bl      rect
6:      addi    19, 19, 1
        cmpw    19, 24
        blt     p_cell
        add     23, 23, 24
        srwi.   24, 24, 1
        slwi    22, 22, 1
        add     21, 21, 20
        bne     p_round
        lwz     0, c_dead-cup(28)       # what is going on
        cmplwi  0, C_LOST
        bge     p_lost
        lbz     3, C_ACT(26)
        lbz     0, c_run-cup(28)
        cmpwi   0, 1
        beq     2f
        cmpwi   3, 1                    # just pressed, the server does not know yet
        bne     1f
        lbz     0, c_word-cup(28)
        lbz     4, C_TOK(26)
        cmpw    0, 4
        bne     1f
        li      3, 2
        b       1f
2:      li      3, 3
1:      cmpwi   3, 5
        bne     1f
        lbz     0, C_PHASE(26)
        cmpwi   0, 2
        bne     1f
        li      3, 7
1:      mr      29, 3
        cmplwi  3, 7
        bgt     p_keys
        slwi    3, 3, 2
        add     3, 3, 27
        lwz     5, 4(3)
        li      3, 320
        li      4, 351
        lut     6, lut_n
        bl      textc
        lbz     3, C_LEFT(26)           # minutes until the server decides
        addi    0, 3, -1
        cmplwi  0, 98
        bgt     1f
        li      5, 1
        bl      p_num
        subfic  3, 3, 572
        clrrwi  3, 3, 1
        li      4, 351
        lut     6, lut_v
        bl      text
1:
        addi    0, 29, -1
        cmplwi  0, 1
        bgt     p_keys
        li      24, 0
        bl      p_key
p_keys: li      24, 1
        bl      p_key
        b       hand_all
p_dead: lwz     0, c_dead-cup(28)
        cmplwi  0, C_LOST
        blt     p_keys
p_lost: lwz     5, 44(27)               # kicked, or the server is gone
        li      3, 320
        li      4, 351
        lut     6, lut_n
        bl      textc
        li      29, 0
        b       p_keys
# r3 = number up to 99, r5 = 1: minutes -> r5 = string for "text", r3 = its width
p_num:  li      0, 10
        divwu   4, 3, 0
        mullw   0, 4, 0
        subf    3, 0, 3
        addi    3, 3, '0'
        addi    6, 1, 0x97
        cmpwi   4, 0
        beq     1f
        addi    4, 4, '0'
        stbu    4, 1(6)
1:      stbu    3, 1(6)
        li      0, 0
        cmpwi   5, 0
        beq     1f
        lis     0, 0x204D               # " MIN"
        ori     0, 0, 0x494E
        stwu    0, 1(6)
        li      0, 0
        stbu    0, 4(6)
1:      stb     0, 1(6)
        addi    5, 1, 0x98
        li      6, 7
        li      7, 100
        b       s_dyn
# r24 = 0 READY, 1 LOG OUT, r27 = texts, r29 = 2: is ready
p_key:  mflr    23
        lis     7, BACK@h
        ori     7, 7, BACK@l
        lut     22, lut_n
        lis     28, cup@ha
        addi    28, 28, cup@l
        lbz     0, c_sel-cup(28)
        cmpw    0, 24
        bne     1f
        lis     7, BAR@h
        ori     7, 7, BAR@l
        lut     22, lut_s
1:      li      21, 390
        cmpwi   24, 0
        beq     1f
        li      21, 60
1:      mr      3, 21
        li      4, 406
        li      5, 190
        li      6, 28
        bl      rect
        cmpwi   24, 0
        bne     1f
        cmpwi   29, 2
        bne     1f
        addi    22, 22, 1024
        addi    3, 21, 180
        li      4, 411
        li      5, 6
        li      6, 18
        lis     7, GREEN@h
        ori     7, 7, GREEN@l
        bl      rect
1:      slwi    0, 24, 2
        add     5, 27, 0
        lwz     5, 36(5)
        addi    3, 21, 95
        li      4, 409
        mr      6, 22
        bl      textc
        mtlr    23
        blr

# replaces the random number 0 to 3FFF for the own UDP port, C000 and up: Windows keeps parts of that range for itself, and the login in
# an emulator failed with 67010 when it hit one. On an own server A000 to BFFF
h_port: lis     4, srv@ha
        addi    4, 4, srv@l
        lbz     0, s_on-srv(4)
        lis     12, 0x80488A04@ha
        addi    12, 12, 0x80488A04@l
        mtctr   12
        cmpwi   0, 0
        beqctr
        mflr    0
        stwu    1, -0x10(1)
        stw     0, 0x14(1)
        li      3, 0x2000
        bctrl
        addi    3, 3, -0x2000
        lwz     0, 0x14(1)
        mtlr    0
        addi    1, 1, 0x10
        blr
