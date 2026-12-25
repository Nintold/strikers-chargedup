# Online: tells the opponent which controllers are used here and whether this is a console or an emulator, and shows what the
# opponent's mod tells. Included by menu.s. Own message type: a game without the mod writes "unknown type" to its (switched
# off) log and drops it (8032B3AC), nothing of the match depends on it. 5 bytes: E7 'S' 'C', number of the machine, info:
# (v25) E7 'S' 'B' and the eight balance levels, four bits each: the first machine tells which values of its server count.
# bits 0-1 and 2-3 controller of the first and second player there (0 Wii Remote, 1 Classic Controller, 2 GameCube pad,
# 3 nobody), bits 4-5 0 unknown, 1 console, 2 emulator, bit 6 knows the message about the balance
        .set NET_TYPE,  0xE7
        .set IOS_OPEN,  0x803A7634
        .set IOS_CLOSE, 0x803A7814
        .set NET_SEND,  9260            # network manager: +this table, +76 send(manager, machine, data, length, 1 = safe)
        .set RANKED,    32              # (r13-9356) -> settings of ranked matches, +16 = matches of a series; copied to +4 for the match. Among friends it is +88
        .set NET_OWN,   9255            # number of the own machine (byte)
netlev: .byte   4, 2, 2, 2, 2, 2, 2, 2  # balance of the match online
        .set    LEV0, 0x42222222        # the same as in the message: original values
s_lev:  .long   LEV0                    # what the own server has told
infos:  .long   0, 0                    # per machine: 0x80 + info of the others, 0 = nothing heard (no mod)
nmsg:   .byte   NET_TYPE, 'S', 'C', 0xFF, 0
emu:    .byte   0                       # this machine: 0 not looked yet, 1 console, 2 emulator
ntry:   .byte   0                       # messages left to send
nwait:  .byte   0                       # calls until the next one
knows:  .byte   0                       # the other one knows the message about the length of a series (v27)
nser:   .byte   3                       # matches of a series against this opponent
opp:    .byte   0                       # what the loading screen shows of the opponent: 0x80 + info
        .balign 4
goals:  .short  0, 0                    # as told last: home, away; and as they are
gwait:  .short  0                       # calls until they are told again
gthere: .byte   0, 0                    # a match has been played with this opponent; it is running
devname: .asciz "/dev/dolphin"          # an emulator's own device; a console does not know it
        .balign 4

# called for each reading of the first channel
net_tick: stwu  1, -0x30(1)
        mflr    0
        stw     0, 0x34(1)
        stmw    28, 0x20(1)
        lis     31, infos@ha
        addi    31, 31, infos@l
        lwz     30, MACHINES(13)
        cmpwi   30, 0
        beq     8f
        lwz     29, 0(30)
        cmpwi   29, 1
        ble     8f
        cmpwi   29, 8
        bgt     9f
        lis     3, s_on@ha              # own server: its length of a series for ranked matches, the same on both sides. For one with
        lbz     0, s_on@l(3)            # friends the host has chosen it in the menu, that stays
        cmpwi   0, 0
        beq     2f
        lwz     3, -9356(13)
        lbz     0, nser-infos(31)
        stw     0, RANKED+16(3)
2:      lbz     28, NET_OWN(30)         # own machine: its players and their controllers
        cmplwi  28, 7
        bgt     9f
        bl      goal_tick
        mulli   3, 28, 2312
        add     3, 3, 30
        addi    3, 3, 4
        lwz     4, 4(3)                 # number of players
        lis     5, kind@ha
        addi    5, 5, kind@l
        li      6, 3
        li      7, 3
        cmpwi   4, 1
        blt     3f
        lwz     8, 16(3)
        cmplwi  8, 3
        bgt     1f
        lbzx    6, 5, 8
1:      cmpwi   4, 2
        blt     3f
        lwz     8, 16+576(3)
        cmplwi  8, 3
        bgt     3f
        lbzx    7, 5, 8
3:      rlwimi  6, 7, 2, 28, 29
        ori     6, 6, 0x40
        lbz     0, emu-infos(31)
        rlwimi  6, 0, 4, 26, 27
        lbz     0, nmsg+3-infos(31)
        lbz     3, nmsg+4-infos(31)
        cmpw    0, 28
        bne     4f
        cmpw    3, 6
        beq     5f
4:      stb     28, nmsg+3-infos(31)    # something new to tell
        stb     6, nmsg+4-infos(31)
        lbz     0, ntry-infos(31)
        cmpwi   0, 3
        bge     5f
        li      0, 3
        stb     0, ntry-infos(31)
5:      lbz     3, nwait-infos(31)
        cmpwi   3, 0
        beq     6f
        addi    3, 3, -1
        stb     3, nwait-infos(31)
        b       9f
6:      lbz     3, ntry-infos(31)
        cmpwi   3, 0
        beq     9f
        addi    3, 3, -1
        stb     3, ntry-infos(31)
        li      0, 180
        stb     0, nwait-infos(31)
        lbz     0, nmsg-infos(31)       # copy: the game may keep the address for a while
        stb     0, 8(1)
        lwz     0, nmsg+1-infos(31)
        stw     0, 9(1)
        stb     28, 23(1)               # E7 'S' 'V', machine: this one knows the message 'S'
        stw     0, 21(1)
        lbz     0, 8(1)
        stb     0, 20(1)
        li      0, 'V'
        stb     0, 22(1)
        li      29, 0
7:      lwz     0, 0(30)
        cmpw    29, 0
        bge     6f
        cmpw    29, 28
        beq     1f
        mr      3, 30
        mr      4, 29
        addi    5, 1, 20
        li      6, 4
        li      7, 1
        lwz     12, NET_SEND(30)
        lwz     12, 76(12)
        mtctr   12
        bctrl
        mr      3, 30
        mr      4, 29
        addi    5, 1, 8
        li      6, 5
        li      7, 1
        lwz     12, NET_SEND(30)
        lwz     12, 76(12)
        mtctr   12
        bctrl
1:      addi    29, 29, 1
        b       7b
6:      cmpwi   28, 0                   # first machine, the other one knows the message too: its values count for both
        bne     9f
        lbz     0, infos+1-infos(31)
        andi.   0, 0, 0x40
        beq     9f
        lbz     0, knows-infos(31)      # and how many matches a series has
        cmpwi   0, 0
        beq     1f
        lis     3, s_ser@ha
        lbz     0, s_ser@l(3)
        cmpwi   0, 0
        beq     1f
        stb     0, nser-infos(31)
        stb     0, 23(1)
        li      0, 'S'
        stb     0, 22(1)
        mr      3, 30
        li      4, 1
        addi    5, 1, 20
        li      6, 4
        li      7, 1
        lwz     12, NET_SEND(30)
        lwz     12, 76(12)
        mtctr   12
        bctrl
1:      lwz     3, s_lev-infos(31)
        bl      setlev
        li      0, 'B'
        stb     0, 10(1)
        lwz     0, s_lev-infos(31)
        stw     0, 11(1)
        mr      3, 30
        li      4, 1
        addi    5, 1, 8
        li      6, 7
        li      7, 1
        lwz     12, NET_SEND(30)
        lwz     12, 76(12)
        mtctr   12
        bctrl
        b       9f
8:      li      0, 0                    # alone: forget the others
        stw     0, 0(31)
        stw     0, 4(31)
        stb     0, nwait-infos(31)
        stb     0, knows-infos(31)
        stb     0, opp-infos(31)
        stb     0, gthere-infos(31)
        li      0, 3
        stb     0, nser-infos(31)
        lwz     3, -9356(13)
        stw     0, RANKED+16(3)
        li      0, 10
        stb     0, ntry-infos(31)
        li      0, 255
        stb     0, nmsg+3-infos(31)
        lis     3, LEV0@ha
        addi    3, 3, LEV0@l
        bl      setlev
        lbz     0, emu-infos(31)
        cmpwi   0, 0
        bne     9f
        mfmsr   0                       # the question to the system waits for an answer: only with interrupts
        andi.   0, 0, 0x8000
        beq     9f
        li      0, 1
        stb     0, emu-infos(31)
        addi    3, 31, devname-infos
        li      4, 0
        lis     12, IOS_OPEN@h
        ori     12, 12, IOS_OPEN@l
        mtctr   12
        bctrl
        cmpwi   3, 0
        blt     9f
        li      0, 2
        stb     0, emu-infos(31)
        lis     12, IOS_CLOSE@h
        ori     12, 12, IOS_CLOSE@l
        mtctr   12
        bctrl
9:      lmw     28, 0x20(1)
        lwz     0, 0x34(1)
        mtlr    0
        addi    1, 1, 0x30
        blr

# from net_tick (r28 = own machine, r30 = network manager, r31 = infos): on an own server the goals go to the other mod, which drops them.
# The match runs through the server, so it reads them (NetAdmin.cs): E7 "SGL", player, goals at home, away, flags, 0, sum of the program.
# At once when they change, else every 5 s. Flags: 1 this one is at home, 2 the game has found both sides to differ, 4 cheat codes, 8 match runs
        .set SYNC, -4728                # (r13) -> comparison of both sides, +12 = they differ
goal_tick: stwu 1, -0x30(1)
        mflr    0
        stw     0, 0x34(1)
        lis     3, srv@ha
        addi    3, 3, srv@l
        lbz     0, s_on-srv(3)
        cmpwi   0, 0
        beq     9f
        lbz     0, s_ser-srv(3)
        cmpwi   0, 0
        beq     9f
        bl      playing
        stb     3, gthere+1-infos(31)
        cmpwi   3, 0
        beq     1f
        lis     4, 0x806DFF58@ha
        lwz     5, 0x806DFF58@l(4)      # teams, +4 goals
        lwz     6, 0x806DFF5C@l(4)
        srwi    0, 5, 25
        cmpwi   0, 0x40
        bne     1f
        srwi    0, 6, 25
        cmpwi   0, 0x40
        bne     1f
        lwz     5, 4(5)
        lwz     6, 4(6)
        cmplwi  5, 99
        bgt     1f
        cmplwi  6, 99
        bgt     1f
        rlwimi  6, 5, 8, 16, 23
        sth     6, goals+2-infos(31)
        li      0, 1
        stb     0, gthere-infos(31)
1:      lbz     0, gthere-infos(31)
        cmpwi   0, 0
        beq     9f
        lhz     5, goals-infos(31)
        lhz     6, goals+2-infos(31)
        lhz     4, gwait-infos(31)
        cmpw    5, 6
        bne     2f
        addi    4, 4, -1
        sth     4, gwait-infos(31)
        extsh.  4, 4
        bgt     9f
2:      li      0, 300
        sth     0, gwait-infos(31)
        sth     6, goals-infos(31)
        sth     6, 16(1)
        lis     3, 0xE753
        ori     3, 3, 0x474C
        stw     3, 8(1)
        lwz     3, SAVES(13)
        lwz     0, SLOT(13)
        mulli   0, 0, 2832
        add     3, 3, 0
        lwz     0, 808+28(3)
        stw     0, 12(1)
        lwz     3, SAVES(13)
        slwi    4, 28, 2                # side of the first player here, 0 = at home
        far     0x800FC358
        extsh   3, 3
        cntlzw  3, 3
        srwi    3, 3, 5
        lwz     4, SYNC(13)
        cmpwi   4, 0
        beq     1f
        lbz     0, 12(4)
        cmpwi   0, 0
        beq     1f
        ori     3, 3, 2
1:      lis     5, sum@ha
        addi    5, 5, sum@l
        lbz     0, sum_cod-sum(5)
        or      3, 3, 0
        lbz     0, gthere+1-infos(31)
        rlwimi  3, 0, 3, 28, 28
        stb     3, 18(1)
        li      0, 0
        stb     0, 19(1)
        lwz     0, 0(5)
        stw     0, 20(1)
        mr      3, 30
        subfic  4, 28, 1
        cmplwi  4, 1
        bgt     9f
        addi    5, 1, 8
        li      6, 16
        li      7, 1
        lwz     12, NET_SEND(30)
        lwz     12, 76(12)
        mtctr   12
        bctrl
9:      lwz     0, 0x34(1)
        mtlr    0
        addi    1, 1, 0x30
        blr

# replaces "lis r4,-32685" where the game drops a message of unknown type: r5 = type, 16(1) = what follows it
h_msg:  cmpwi   5, NET_TYPE
        bne     9f
        lwz     3, 16(1)
        lbz     0, 0(3)
        cmpwi   0, 'S'
        bne     9f
        lbz     0, 1(3)
        cmpwi   0, 'B'
        beq     8f
        cmpwi   0, 'V'
        beq     6f
        cmpwi   0, 'S'
        beq     7f
        cmpwi   0, 'C'
        bne     9f
        lbz     4, 2(3)
        cmplwi  4, 7
        bgt     9f
        lbz     3, 3(3)
        ori     3, 3, 0x80
        lis     6, infos@ha
        addi    6, 6, infos@l
        lbzx    0, 6, 4
        stbx    3, 6, 4
        cmpwi   0, 0
        bne     9f
        lbz     0, ntry-infos(6)        # first word from there: make sure they hear us as well
        cmpwi   0, 2
        bge     9f
        li      0, 2
        stb     0, ntry-infos(6)
        b       9f
6:      li      0, 1
        lis     6, knows@ha
        stb     0, knows@l(6)
        b       9f
7:      lwz     4, MACHINES(13)
        lbz     0, NET_OWN(4)
        cmpwi   0, 0
        beq     9f
        lbz     3, 2(3)
        andi.   0, 3, 0xF1              # 1, 3, 5, 7, 9 (up to 15)
        cmpwi   0, 1
        bne     9f
        lis     6, nser@ha
        stb     3, nser@l(6)
        b       9f
8:      lwz     4, MACHINES(13)         # only from the first machine
        lbz     0, NET_OWN(4)
        cmpwi   0, 0
        beq     9f
        lwz     3, 2(3)
        bl      setlev
9:      lis     4, -32685
        lis     12, 0x8033
        addi    12, 12, 0xB410-0x10000
        mtctr   12
        bctr

# r3 = eight levels of four bits -> netlev; keeps all but r0, r3-r6
setlev: mfctr   6
        lis     4, (netlev-1)@ha
        addi    4, 4, (netlev-1)@l
        li      0, 8
        mtctr   0
1:      rotlwi  3, 3, 4
        clrlwi  5, 3, 28
        cmpwi   5, 4
        ble     2f
        li      5, 2
2:      stbu    5, 1(4)
        bdnz    1b
        mtctr   6
        blr

# replaces "addi r3,r1,8" after the loading screen (r31 = scene) has filled or
# hidden its four texts for the statistics: the first of them, 44(r31), shows what the opponent's mod has told
h_load: stwu    1, -0x20(1)
        mflr    0
        stw     0, 0x24(1)
        stw     29, 0x1C(1)
        stw     30, 0x18(1)
        lwz     4, MACHINES(13)
        cmpwi   4, 0
        beq     9f
        lwz     0, 0(4)
        cmpwi   0, 1
        ble     9f
        lis     5, infos@ha
        addi    5, 5, infos@l
        li      6, 0
1:      lbzx    29, 5, 6
        cmpwi   29, 0
        bne     2f
        addi    6, 6, 1
        cmpwi   6, 8
        blt     1b
        b       9f
2:      bl      setlang
        slwi    0, 5, 3
        lis     5, infos@ha
        addi    5, 5, infos@l
        lis     30, net_names@ha
        addi    30, 30, net_names@l
        add     30, 30, 0
        lis     6, net_all@ha
        addi    6, 6, net_all@l
        lis     7, wide@ha
        addi    7, 7, wide@l-2
        ori     0, 29, 0x80             # the controllers are drawn below it as pictures (opp_pic)
        stb     0, opp-infos(5)
        lwz     5, 0(30)                # OPPONENT:
        bl      add_w
        rlwinm. 8, 29, 28, 30, 31
        beq     3f
        lwz     5, 0(6)                 # WII
        cmpwi   8, 1
        beq     4f
        lwz     5, 4(30)                # EMULATOR
4:      bl      add_w
3:      lwz     3, 44(31)
        lis     4, wide@ha
        addi    4, 4, wide@l
        far     0x80301534              # sets the text
        lwz     3, 44(31)
        li      0, 0                    # from the left half to the middle, as large as the lines around it
        stw     0, 60(3)
        lis     0, 0x3F33
        ori     0, 0, 0x3333
        stw     0, 84(3)
        stw     0, 88(3)
        li      0, 1
        stb     0, 142(3)
9:      lwz     30, 0x18(1)
        lwz     29, 0x1C(1)
        lwz     0, 0x24(1)
        mtlr    0
        addi    1, 1, 0x20
        addi    3, 1, 8
        blr
add_w:  addi    5, 5, -2                # r5 = string, r7 = last letter written
1:      lhzu    0, 2(5)
        sthu    0, 2(7)
        cmpwi   0, 0
        bne     1b
        addi    7, 7, -2
        blr
wide:   .space  120
        .balign 4

# from h_vi during the loading screen (r30 = state, r31 = picture): the controllers of the opponent
opp_pic: mflr   0
        stw     0, 0x94(1)
        lis     5, opp@ha
        lbz     29, opp@l(5)
        rlwinm  28, 29, 0, 30, 31       # first player, second one
        rlwinm  29, 29, 30, 30, 31
        li      26, 320-PAD_W/2
        cmpwi   28, 3
        beq     2f
        cmpwi   29, 3
        beq     1f
        li      26, 320-PAD_W-6
1:      mr      0, 28
        bl      3f
2:      cmpwi   29, 3
        beq     4f
        addi    26, 26, PAD_W+12
        mr      0, 29
        bl      3f
4:      lwz     0, 0x94(1)
        mtlr    0
        blr
3:      mflr    11                      # controller r0 at x = r26
        stw     11, 0x90(1)
        lis     5, pad_pics@ha
        addi    5, 5, pad_pics@l
        slwi    0, 0, 3
        add     5, 5, 0
        lwz     12, 0(5)
        lwz     7, 4(5)
        addi    7, 7, -1
        mr      3, 26
        li      4, PAD_Y
        li      5, PAD_W/2
        li      9, PAD_H
        bl      sprite
        lwz     11, 0x90(1)
        mtlr    11
        blr
        .set    PAD_Y, 321
