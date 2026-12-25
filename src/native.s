# Our option pages hang on the game's own page arrows and marks; pictures of the real controllers when choosing sides.
# Included by menu.s.
        .set TOGGLE,       0x80234B5C   # options: other page (r3 = scene)
        .set SET_BUTTON,   0x80237C50   # arrows, 1 = right / 0 = left, enabled, visible
        .set CLEAR_BUTTON, 0x80238508
        .set BREADCRUMBS,  0x801CC3A8   # number of pages, page
        .set FIND,         0x803053D8   # component, up to six name hashes -> part
        .set UPD_SCENE,    0x80304BDC
        .set CURSORS,      0x805778D0   # four hands
        .set RES,          0x80702000   # free memory: per channel 32 bytes hand picture, 32 bytes icon; then 8 originals
        .set S_PAGE,       0x15B8
        .set S_CTL,        0x1524

# replaces the call of the arrows' update (r28 = scene): a page wanted with a button counts as a press of the arrow
h_ctl:  stwu    1, -16(1)
        mflr    0
        stw     0, 20(1)
        bctrl
        lis     5, state@ha
        addi    5, 5, state@l
        lbz     6, want-state(5)
        extsb.  6, 6
        li      0, 0
        stb     0, want-state(5)
        beq     2f
        lwz     3, S_CTL(28)
        li      0, 1
        blt     1f
        lwz     4, 384(3)               # right arrow on the screen?
        lbz     4, 142(4)
        cmpwi   4, 0
        beq     2f
        stb     0, 5(3)
        b       2f
1:      lwz     4, 388(3)
        lbz     4, 142(4)
        cmpwi   4, 0
        beq     2f
        stb     0, 6(3)
2:      lwz     0, 20(1)
        mtlr    0
        addi    1, 1, 16
        blr

# replaces "li r0,4": an arrow was pressed, the board starts to move; which one?
h_turn: lwz     3, S_CTL(28)
        lbz     4, 5(3)
        lbz     5, 9(3)
        or.     4, 4, 5
        li      5, 1
        bne     1f
        li      5, -1
1:      lis     4, turn@ha
        stb     5, turn@l(4)
        li      0, 4
        blr

# replaces "bl TOGGLE" when the board is back: pages 0 and 1 are the game's, 2 and 3 ours (on the game's emptied page 1)
h_toggle: stwu  1, -32(1)
        mflr    0
        stw     0, 36(1)
        stmw    29, 20(1)
        mr      31, 3
        lis     30, state@ha
        addi    30, 30, state@l
        lbz     5, turn-state(30)
        extsb.  5, 5
        li      0, 0
        stb     0, turn-state(30)
        stb     0, want-state(30)
        bne     1f
        stb     0, open-state(30)       # the screen has just been opened
        b       4f
1:      lwz     4, S_PAGE(31)
        cmpwi   4, 0
        beq     2f
        lbz     0, open-state(30)
        add     4, 4, 0
2:      add     4, 4, 5
        li      5, 1                    # "from" page for the game: it always goes to the other one
        li      0, 0
        cmpwi   4, 0
        ble     3f
        li      5, 0
        addi    0, 4, -1
3:      stw     5, S_PAGE(31)
        stb     0, open-state(30)
        cmpwi   0, 2
        li      0, 0
        bne     3f
        li      0, ROWS
3:      stb     0, sel-state(30)
4:      mr      3, 31
        far     TOGGLE
        li      29, 0
        lwz     0, S_PAGE(31)
        cmpwi   0, 0
        beq     9f
        lbz     29, open-state(30)
        lwz     3, 20(31)               # our pages: hide what lies on the board
        lwz     3, 4(3)
        cmpwi   3, 0
        beq     7f
        lwz     3, 8(3)
        cmpwi   3, 0
        beq     7f
        lwz     3, 0(3)
        lwz     3, 8(3)
        cmpwi   3, 0
        beq     7f
        subfic  4, 29, 0
        subfe   4, 4, 4                 # 0 if open = 0 ... (carry set), else -1
        addi    4, 4, 1                 # visible: 1 / 0
        mr      5, 3
5:      lwz     5, 0(5)
        lwz     6, 56(5)
        lis     7, hide@ha
        addi    7, 7, hide@l-4
        li      0, 9
        mtctr   0
6:      lwzu    0, 4(7)
        cmpw    0, 6
        bne     8f
        stb     4, 142(5)
8:      bdnz    6b
        cmpw    5, 3
        bne     5b
7:      addi    29, 29, 1
        cmpwi   29, 3
        bge     9f
        lwz     3, S_CTL(31)            # one more page to the right
        li      4, 1
        li      5, 1
        li      6, 1
        far     SET_BUTTON
        lwz     3, S_CTL(31)
        li      4, 1
        far     CLEAR_BUTTON
9:      li      3, 4
        mr      4, 29
        far     BREADCRUMBS
        lmw     29, 20(1)
        lwz     0, 36(1)
        mtlr    0
        addi    1, 1, 32
        blr
        .balign 4
hide:   .long   0xD27700B3, 0xD27700B4, 0xD27700B5, 0x56579DBB, 0xE48A739D, 0x841BAEB9, 0x58E61E77, 0x58E61E78, 0x58E61E79

# replaces "bl UPD_SCENE" in the update of "choose sides" (r3 = scene)
h_sides: stwu   1, -80(1)
        mflr    0
        stw     0, 84(1)
        stfd    1, 8(1)
        stmw    23, 32(1)
        mr      31, 3
        lbz     0, 28(31)               # parts known
        cmpwi   0, 0
        beq     9f
        li      30, 0
1:      lis     29, state@ha
        addi    29, 29, state@l
        add     29, 29, 30
        lbz     29, kind-state(29)
        lis     27, texs@ha             # pictures: Classic: icon, four hands; GameCube the same
        addi    27, 27, texs@l
        cmpwi   29, 2
        bne     2f
        addi    27, 27, 20
2:      lis     28, RES@h
        ori     28, 28, RES@l
        slwi    0, 30, 6
        add     28, 28, 0               # +0 hand, +32 icon
        slwi    26, 30, 2
        lis     3, CURSORS@ha
        addi    3, 3, CURSORS@l
        lwzx    25, 3, 26
        add     5, 27, 26
        lwz     24, 4(5)
        lis     23, 0x642E              # slide "holding"
        ori     23, 23, 0x70E4
3:      cmpwi   25, 0
        beq     4f
        mr      3, 25
        mr      4, 23
        lis     5, curs@ha
        addi    5, 5, curs@l
        lwzx    5, 5, 26
        li      6, 0
        li      7, 0
        bl      find
        mr      4, 28
        bl      put
        lis     0, 0x0A51               # slide "holding_with_A"
        ori     0, 0, 0xE6BF
        cmpw    0, 23
        mr      23, 0
        bne     3b
4:      addi    28, 28, 32
        lwz     24, 0(27)
        li      25, 0
5:      add     3, 31, 25
        lwz     3, 972(3)               # box: home, away
        cmpwi   3, 0
        beq     6f
        lis     4, 0x9003
        ori     4, 4, 0xA456            # slide "controllers"
        lis     5, grps@ha
        addi    5, 5, grps@l
        lwzx    5, 5, 25
        lis     6, 0x9003
        ori     6, 6, 0xA413            # "controller0"
        add     6, 6, 30
        lis     7, 0x9080
        ori     7, 7, 0xBAAB            # "wii_controller"
        bl      find
        mr      4, 28
        bl      put
6:      addi    25, 25, 4
        cmpwi   25, 8
        blt     5b
        addi    30, 30, 1
        cmpwi   30, 4
        blt     1b
9:      mr      3, 31
        lfd     1, 8(1)
        lmw     23, 32(1)
        lwz     0, 84(1)
        mtlr    0
        addi    1, 1, 80
        lis     12, UPD_SCENE@h
        ori     12, 12, UPD_SCENE@l
        mtctr   12
        bctr

find:   li      8, 0
        li      9, 0
        lis     12, FIND@h
        ori     12, 12, FIND@l
        mtctr   12
        bctr

# r3 = picture part or 0, r4 = our picture resource, r24 = texture, r29 = kind of controller (0 = the original picture)
put:    cmpwi   3, 0
        beqlr
        lwz     5, 144(3)
        cmpwi   5, 0
        beqlr
        srwi    6, 4, 3                 # where the original is remembered
        rlwinm  6, 6, 0, 27, 29
        lis     7, (RES+256)@h
        ori     7, 7, (RES+256)@l
        add     7, 7, 6
        cmpw    5, 4
        beq     2f
        cmpwi   29, 0
        beqlr
        stw     5, 0(7)
        li      0, 8                    # ours is a copy with another texture
        mtctr   0
        addi    8, 4, -4
        addi    5, 5, -4
1:      lwzu    0, 4(5)
        stwu    0, 4(8)
        bdnz    1b
        stw     4, 144(3)
2:      stw     24, 24(4)
        cmpwi   29, 0
        bnelr
        lwz     5, 0(7)
        stw     5, 144(3)
        blr
        .balign 4
curs:   .long   0xF6847DB1, CUR1, CUR2, CUR3
grps:   .long   0x7CC73614, AWAYG
texs:   .long   T_IC, T_HC0, T_HC1, T_HC2, T_HC3, T_IG, T_HG0, T_HG1, T_HG2, T_HG3
