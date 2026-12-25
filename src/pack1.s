# Package 1: three fixes of the original game (always on), match point, faster start and menus, everything unlocked.
# Behaviour after the CC0 patches of previouslevelgames/recharged (0002, 0004, 0005, 0010, 0035, 0099, 0126).
# All "bl" hooks sit in functions that have saved LR; the others jump there and back.
        .macro  go a
        lis     12, \a@h
        ori     12, 12, \a@l
        mtctr   12
        bctr
        .endm
        .macro  bitem reg, item
        lis     \reg, \item@ha
        lbz     \reg, \item@l(\reg)
        .endm
        .set    o_match, level+9        # options on the second page: 0 off, 1 on
        .set    o_fast, level+10
        .set    o_all, level+11
        .set    o_end, 0

# ---- ball stays solid when a player who can be walked through loses it (Boo glitch)
# replaces "lwz r3,32(r3)" in the release of the ball, r3 = player
h_boo:  ifnet   5, 1f
        lwz     0, 240(3)
        cmpwi   0, 2                    # fielder
        bne     1f
        lbz     0, 1141(3)
        cmpwi   0, 0
        bne     1f
        lwz     5, -10272(13)
        lwz     5, 232(5)
        li      0, 1
        stb     0, 128(5)
        stb     0, 129(5)
1:      lwz     3, 32(3)
        blr

# ---- one shake or press = one hit, also after changing the player
# replace the two calls of the shake detection (r3 = pad, r4 = result), player in r29 / r31
h_hit1: mr      5, 29
        b       hit
h_hit2: mr      5, 31
hit:    ifnet   6, 7f
        b       6f
7:      go      0x80007688
6:      stwu    1, -0x20(1)
        mflr    0
        stw     0, 0x24(1)
        stw     3, 8(1)
        stw     5, 12(1)
        far     0x80007688
        cmpwi   3, 0
        beq     9f
        lwz     4, 8(1)
        lis     5, 0x8056
        ori     5, 5, 0x78E0            # 16 pads, 736 bytes each
        subf    4, 5, 4
        li      0, 736
        divwu   4, 4, 0
        cmplwi  4, 15
        bgt     9f
        slwi    4, 4, 3
        colour  5, spent
        add     5, 5, 4
        lwz     4, 12(1)
        lwz     0, 0(5)
        cmpwi   0, 0
        beq     1f
        cmpw    0, 4
        beq     1f
        li      3, 0                    # this shake already was the hit of another player
        b       9f
1:      stw     4, 0(5)
        li      0, 0
        stw     0, 4(5)
9:      lwz     0, 0x24(1)
        mtlr    0
        addi    1, 1, 0x20
        blr

# replaces "addi r29,r29,1" at the end of the loop over the pads (r29 = number, r30 = pad): is the shake over?
h_still: stwu   1, -0x20(1)
        mflr    0
        stw     0, 0x24(1)
        slwi    4, 29, 3
        colour  5, spent
        add     5, 5, 4
        stw     5, 20(1)
        lwz     0, 0(5)
        cmpwi   0, 0
        beq     9f
        mr      3, 30
        li      4, 5
        addi    5, 1, 8
        far     0x8000777C              # biggest change in the last five steps
        lwz     5, 20(1)
        cmpwi   3, 0
        beq     1f
        lfs     0, 8(1)
        lfs     1, 12(1)
        fmuls   0, 0, 0
        fmadds  0, 1, 1, 0
        lfs     1, 16(1)
        fmadds  0, 1, 1, 0
        lis     4, 0x8056
        lfs     1, 0x78DC(4)            # threshold of a hit
        lis     4, f_half@ha
        lfs     2, f_half@l(4)
        fmuls   1, 1, 2
        fmuls   1, 1, 1
        fcmpo   0, 0, 1
        blt     1f
        li      0, 0
        stw     0, 4(5)
        b       9f
1:      li      7, 10                   # Wii Remote: 200 ms still; button: two steps, so the next press counts
        lwz     3, 732(30)
        cmpwi   3, 0
        beq     2f
        lwz     3, 0x40(3)
        bl      valid
        bne     2f
        lwz     3, 8(3)
        cmplwi  3, 3
        bgt     2f
        mulli   3, 3, 188
        lis     4, 0x806E
        lwz     4, 0x15D8(4)
        add     3, 3, 4
        bl      valid
        bne     2f
        lbz     0, 0x28(3)
        cmpwi   0, 2
        bne     2f
        li      7, 2
2:      lwz     6, 4(5)
        addi    6, 6, 1
        stw     6, 4(5)
        cmpw    6, 7
        blt     9f
        li      0, 0
        stw     0, 0(5)
9:      addi    29, 29, 1
        lwz     0, 0x24(1)
        mtlr    0
        addi    1, 1, 0x20
        blr

# ---- first item visible again after an ability that covered it while it was still flashing
# replaces "bne 801e89cc" (cr0 = eq: the flash is over), r22 = display of the item
h_item: beq     2f
        lwz     3, 80(22)
        far     0x80300C18              # what the pad shows
        cmpwi   3, 0
        beq     1f
        lwz     11, 64(3)
        addi    3, 13, -23752           # "get pup"
        far     0x802A95A0
        cmpw    3, 11
        beq     1f
        go      0x801E89A0              # something else: the flash ends
1:      go      0x801E89CC
2:      go      0x801E898C

# ---- match point
# r3 = 1 if both teams are one goal from winning a match to a number of goals
mpoint: stwu    1, -0x10(1)
        mflr    0
        stw     0, 0x14(1)
        ifnet   3, 8f
        bitem   3, o_match
        cmpwi   3, 0
        beq     9f
        lwz     3, -9356(13)
        lbz     0, 0x122(3)             # Strikers 101
        cmpwi   0, 0
        bne     8f
        lwz     0, 0x11C(3)             # challenge
        cmpwi   0, 4
        beq     8f
        far     0x800FC5C8
        lwz     0, 4(3)
        cmpwi   0, 1
        bne     8f
        lwz     4, 12(3)
        addi    4, 4, -1
        lis     5, TEAMS@ha
        addi    5, 5, TEAMS@l
        lwz     3, 0(5)
        cmpwi   3, 0
        beq     8f
        lwz     0, 4(3)
        cmpw    0, 4
        bne     8f
        lwz     3, 4(5)
        cmpwi   3, 0
        beq     8f
        lwz     0, 4(3)
        cmpw    0, 4
        bne     8f
        li      3, 1
        b       9f
8:      li      3, 0
9:      lwz     0, 0x14(1)
        mtlr    0
        addi    1, 1, 0x10
        blr
# replaces "bne 8005c0ec" (cr0 = eq: normal play before), r30 = game, r31 = new state
h_init: bne     1f
        cmpwi   31, 6
        beq     3f
1:      cmpwi   31, 1                   # kick-off
        bne     2f
        bl      mpoint
        cmpwi   3, 0
        beq     2f
        lwz     3, -9356(13)            # stadium music off
        far     0x800FC328
        far     0x801B5998
        mr      4, 30
        far     0x800EBD0C
3:      mr      3, 30
        go      0x8005BFD8              # the event of a sudden death: siren, lights, music
2:      go      0x8005C0EC
# replaces "lwz r3,-9356(r13)" where play begins: the stadium music stays off
h_play: bl      mpoint
        cmpwi   3, 0
        lwz     3, -9356(13)
        beq     1f
        go      0x8005C328
1:      go      0x8005C2C4
# replaces "bne 801e7edc" (cr0 = eq: match on time), r31 = match display
h_hud:  bne     1f
        go      0x801E7ED0
1:      lis     3, MATCH@ha
        lwz     3, MATCH@l(3)
        cmpwi   3, 0
        beq     2f
        bl      mpoint
        lwz     4, 412(31)              # SUDDEN DEATH and its shadow
        lbz     0, 142(4)
        cmpw    0, 3
        beq     2f
        stb     3, 142(4)
        lwz     4, 416(31)
        stb     3, 142(4)
        lwz     4, 420(31)              # "First to ..."
        xori    3, 3, 1
        stb     3, 142(4)
2:      go      0x801E7EDC

# ---- the start: notes, logo, film and title pass by themselves, once
# replaces "lwz r0,40(r31)", r31 = screen with the notes, returns its step
h_boot: bitem   3, pending
        cmpwi   3, 0
        lwz     0, 40(31)
        beqlr
        cmpwi   0, 4
        beqlr
        stwu    1, -0x10(1)
        mflr    0
        stw     0, 0x14(1)
        li      0, 4
        stw     0, 40(31)
        lis     0, 0xBF80               # -1.0
        stw     0, 28(31)
        mr      3, 31
        far     0x80262C34
        lwz     0, 0x14(1)
        mtlr    0
        addi    1, 1, 0x10
        lwz     0, 40(31)
        blr
# replaces "lbz r0,-9078(r13)": sounds of the logo are loaded -> unload them, as its end would
h_bank: stwu    1, -0x10(1)
        mflr    0
        stw     0, 0x14(1)
        lbz     0, -9078(13)
        cmpwi   0, 0
        beq     1f
        bitem   3, pending
        cmpwi   3, 0
        beq     1f
        lis     5, banked@ha
        lbz     0, banked@l(5)
        cmpwi   0, 0
        bne     1f
        li      0, 1
        stb     0, banked@l(5)
        li      4, 23
        lwz     3, -5060(13)
        lwz     3, 204(3)
        lwz     3, 20(3)
        far     0x802EA770
1:      lwz     0, 0x14(1)
        mtlr    0
        addi    1, 1, 0x10
        lbz     0, -9078(13)
        blr
# replaces "lwz r3,-5032(r13)" at the start of "stop the film?"
h_film0: bitem  3, pending
        cmpwi   3, 0
        bnelr
        lwz     3, -5032(13)
        go      0x801D8CBC
# replaces "fadds f1,f1,f30": time the title is there, f0 = 1.5
h_title: fadds  1, 1, 30
        bitem   3, pending
        cmpwi   3, 0
        beqlr
        fcmpo   0, 1, 0
        bgelr
        fmr     1, 0
        blr
# replaces the question whether A was pressed on the title
h_press: lis    11, pending@ha
        lbz     0, pending@l(11)
        cmpwi   0, 0
        beq     1f
        li      0, 0
        stb     0, pending@l(11)
        li      3, 1
        blr
1:      go      0x802F9968

# ---- fast menus
# replaces "fmr f1,f31" once a frame; r3 = script of the menu cameras
h_fe:   stwu    1, -0x20(1)
        mflr    0
        stw     0, 0x24(1)
        stw     3, 8(1)
        colour  9, fast
        li      0, 0
        stw     0, resets-fast(9)
        stb     0, 0(9)
        stb     0, trans-fast(9)
        ifnet   4, 9f
        bitem   4, o_fast
        cmpwi   4, 0
        beq     9f
        lbz     0, pending-fast(9)
        cmpwi   0, 0
        bne     9f
        li      4, 1
        lwz     0, -10060(13)
        cmpwi   0, 0
        beq     1f
        lbz     0, -7124(13)            # in a match only the pause menu and the screens after the end
        lbz     5, -7123(13)
        or.     0, 0, 5
        beq     9f
        stb     4, 0(9)
        b       9f
1:      stb     4, 0(9)
        far     0x801FE588              # script running?
        colour  9, fast
        cmpwi   3, 0
        beq     9f
        li      4, 1
        stb     4, trans-fast(9)
        lwz     3, 8(1)
        lfs     0, 168(3)               # it waits for a time
        lfs     1, k_zero-fast(9)
        fcmpo   0, 0, 1
        ble     9f
        stfs    1, 168(3)
9:      lwz     3, 8(1)
        fmr     1, 31
        lwz     0, 0x24(1)
        mtlr    0
        addi    1, 1, 0x20
        blr
# replaces "fmuls f1,f1,f0" (time of a task), r31 = task; the one that moves the cameras runs 30 times faster
h_task: fmuls   1, 1, 0
        colour  9, fast
        lbz     0, trans-fast(9)
        cmpwi   0, 0
        beqlr
        lis     3, 0x8057
        addi    3, 3, 0x8056ECD0@l
        cmpw    3, 31
        bnelr
        lfs     0, k_30-fast(9)
        fmuls   1, 1, 0
        blr
# replaces "b 800eecc8": cameras that go round and round keep their speed; r3 = camera, f1 = time
h_cam:  colour  9, fast
        lbz     0, trans-fast(9)
        cmpwi   0, 0
        beq     1f
        lbz     0, 32(3)
        cmpwi   0, 0
        beq     1f
        lfs     0, k_30-fast(9)
        fdivs   1, 1, 0
1:      go      0x800EECC8
# replaces "lfs f0,24(r3)": r3 = slide, f31 = time. Short slides that play once go to their end
h_slide: colour 9, fast
        lbz     0, 0(9)
        cmpwi   0, 0
        beq     9f
        lbz     0, 68(3)                # stands still
        cmpwi   0, 0
        bne     9f
        lwz     6, resets-fast(9)
        addi    7, 9, resets-fast
        lfs     1, k_zero-fast(9)
        fcmpo   0, 31, 1
        blt     9f
        bgt     1f
        cmplwi  6, 64                   # time 0 = put back to its start: it keeps its first picture this frame
        bge     9f
        addi    6, 6, 1
        stw     6, 0(7)
        slwi    6, 6, 2
        stwx    3, 7, 6
        b       9f
1:      lwz     0, 28(3)
        cmpwi   0, 1                    # endless
        beq     9f
        lfs     0, 20(3)
        lfs     1, k_3-fast(9)
        fcmpo   0, 0, 1
        bgt     9f
        cmpwi   6, 0
        beq     3f
        mtctr   6
2:      lwzu    0, 4(7)
        cmpw    0, 3
        beq     9f
        bdnz    2b
3:      lfs     1, 16(3)
        fadds   0, 0, 1
        fsubs   0, 0, 31
        stfs    0, 24(3)
9:      lfs     0, 24(3)
        blr
# replaces "lfs f0,8(r3)": r3 = screen, r4 = its slide, f1 = time
h_pres: colour  9, fast
        lbz     0, 0(9)
        cmpwi   0, 0
        beq     9f
        lfs     0, k_zero-fast(9)
        fcmpo   0, 1, 0
        ble     9f
        lwz     0, 28(4)
        cmpwi   0, 1
        beq     9f
        lfs     0, 20(4)
        lfs     2, k_6-fast(9)
        fcmpo   0, 0, 2
        bgt     9f
        lfs     2, 16(4)
        fadds   0, 0, 2
        fsubs   0, 0, 1
        stfs    0, 8(3)
9:      lfs     0, 8(3)
        go      0x802FA730
# replaces "lbz r0,3140(r31)" after a question window got its layout (r31): show its text again
h_pop:  colour  9, fast
        lbz     0, 0(9)
        cmpwi   0, 0
        beq     1f
        li      0, 0
        stb     0, 2461(31)
1:      lbz     0, 3140(31)
        blr
# replaces the call that lets its black box grow: full size at once
h_box:  colour  9, fast
        lbz     0, 0(9)
        cmpwi   0, 0
        beq     1f
        lfs     1, 3152(31)
        lfs     2, 3156(31)
1:      go      0x80300E3C
# replaces the call that makes the screen black after quitting a match (r30 = pause menu): no more waiting
h_quit: colour  9, fast
        lbz     0, 0(9)
        cmpwi   0, 0
        beq     1f
        li      0, 0
        stw     0, 32(30)
1:      go      0x8036B948

# ---- everything unlocked: the game's own switch, not saved; written only when the option changes
unlock: colour  9, fast
        bitem   4, o_all
        lbz     0, unl-fast(9)
        cmpw    0, 4
        beqlr
        stb     4, unl-fast(9)
        stb     4, -9288(13)
        blr

        .balign 4
fast:   .byte   0                       # menus are up
trans:  .byte   0                       # their cameras are on the way
pending: .byte  1                       # title not passed yet
unl:    .byte   0
banked: .byte   0
        .balign 4
k_zero: .float  0
k_3:    .float  3
k_6:    .float  6
k_30:   .float  30
f_half: .float  0.5
resets: .long   0
        .space  256
spent:  .space  128                     # per pad: player whose hit used the shake, steps without movement

# ---- "UP" of the mod's name on the logo
# replaces the call for each part inside a component (r3 = r29 = part, r4 = matrix, f1 = time). The game collects the pictures from
# front to back: what comes first lies on top. "UP" has to lie on the logo's lightning, so it comes just before that. It hangs on a
# copy of the logo's own part made for each picture, a group without a picture: so it moves and fades with the logo wherever the game
# shows it, and the scene stays as it is
h_logo: stwu    1, -48(1)
        mflr    0
        stw     0, 52(1)
        stw     4, 8(1)
        stfs    1, 12(1)
        lwz     5, 56(29)
        lis     6, 0xFB2D9803@h         # "lightning"
        ori     6, 6, 0xFB2D9803@l
        cmpw    5, 6
        bne     9f
        lis     6, 0x831C9E56@h         # "SMC_mainlogo_UK" beside it
        ori     6, 6, 0x831C9E56@l
        mr      7, 29
1:      lwz     7, 0(7)
        cmpw    7, 29
        beq     9f
        lwz     5, 56(7)
        cmpw    5, 6
        bne     1b
        lis     3, up_group@ha
        addi    3, 3, up_group@l
        addi    8, 3, -4
        addi    7, 7, -4
        li      0, 36
        mtctr   0
2:      lwzu    0, 4(7)
        stwu    0, 4(8)
        bdnz    2b
        stw     3, 0(3)
        stw     3, 4(3)
        lis     5, up_part@ha
        addi    5, 5, up_part@l
        stw     5, 8(3)
        li      0, 5
        stw     0, 136(3)
        lis     5, 0x8057F360@ha        # colour so far, for the parts that follow
        addi    5, 5, 0x8057F360@l
        lwz     6, 0(5)
        lwz     7, 4(5)
        lwz     8, 8(5)
        lwz     9, 12(5)
        stw     6, 16(1)
        stw     7, 20(1)
        stw     8, 24(1)
        stw     9, 28(1)
        far     0x802FAA68
        lis     5, 0x8057F360@ha
        addi    5, 5, 0x8057F360@l
        lwz     6, 16(1)
        lwz     7, 20(1)
        lwz     8, 24(1)
        lwz     9, 28(1)
        stw     6, 0(5)
        stw     7, 4(5)
        stw     8, 8(5)
        stw     9, 12(5)
9:      mr      3, 29
        lwz     4, 8(1)
        lfs     1, 12(1)
        far     0x802FAA68
        lwz     0, 52(1)
        mtlr    0
        addi    1, 1, 48
        blr
        .balign 4
# the part, all values its own (+132); the logo is 100 x 100 around 0,0 (up is +), its picture 512 x 512, "UP" lies at 293.4, 287.5 with 122.75 x 97.03
up_part: .long  up_part, up_part, 0, up_def
        .float  -1000000, 1000000000
        .space  36
        .float  19.284, -15.622, 0      # +60 place, in hundredths
        .float  0, 0, 0                 # +72 turned
        .float  0.24748, 0.19562, 1     # +84 size: the picture has an empty edge of 2 of 128 points
        .float  0, 0, 0                 # +96 middle
        .byte   0, 255, 255, 255, 255, 0, 0, 0
        .float  0, 0, 1, 1              # +116 part of the picture
        .long   0x3DF, 2                # +132 values of its own, +136 a picture
        .byte   0, 0, 1, 0              # +142 visible
        .long   up_res, 1               # +144
        .space  32
up_def: .space  56
        .byte   1, 0, 0, 0
        .space  68
up_res: .long   0, 0, 0, T_UP
        .long   0x01000000, 0, T_UP
        .short  128, 128
up_group: .space 176
