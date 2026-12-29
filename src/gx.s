# Our pages in an emulator. Its default settings keep the finished picture (XFB) only in the graphics card; a program that writes into
# the memory of the picture gets a purple one. There the pages are drawn into a buffer of their own, 0 = nothing there, and laid over
# the picture of the game as a texture just before it is taken over (GXCopyDisp). A console never comes here: h_vi, straight into the XFB.
# The memory: the part of MEM2 that belongs to IOS on a console; an emulator without a real IOS leaves it alone.
# The cached window of the game ends at 93400000, the uncached one shows all 64 MB
        .set SHADOW,    0xD3800000      # 1280 bytes a line, as in the XFB: Y U Y V
        .set GXTEX,     0xD38C0000      # RGBA8, 640 x TEXH, the first four lines stay empty
        .set TEXH,      580
        .set GXDATA_V,  -4292           # (r13): z test, +4 comparison, +12 z write, as the game set them last
        .set TIPTEX,    0xD3A40000      # 28 x 36, the picture beside the tip of the game's hand
dirty:  .byte   0                       # something has been drawn since the buffer was cleared
tip:    .byte   0                       # the tip of the game's hand is to be covered
        .balign 4
gx_n:   .long   0                       # number of the picture
gx_obj: .space  32
gx_proj: .float 1, 0, 0, 0,  0, 1, 0, 0,  0, 0, 1, -0.5,  0, 0, 0, 1
gx_one: .float  0, 1, 640, 448
gx_all: .float  -1, 1, 1, -1            # left, top, right, bottom; the same in the texture, 1 = 0x8000
        .short  0, 4*32768/TEXH, 0x8000, 0
gx_tip: .float  0.9125, -0.8392857, 1, -1
        .short  0, 0, 0x8000, 0x8000

        .macro  gx a
        lis     12, \a@h
        ori     12, 12, \a@l
        mtctr   12
        bctrl
        .endm
        .macro  arg4 a, b, c, d
        li      3, \a
        li      4, \b
        li      5, \c
        li      6, \d
        .endm

# what menu.s lacks one instruction for: h_vi before and after drawing, marks of the drawing functions, the tip of the hand
vi_in:  li      0, 0
        stw     0, 0x9C(1)
        beq     vi_out
        lis     4, emu@ha
        lbz     0, emu@l(4)
        cmpwi   0, 2
        beq     vi_out
        b       vi_xfb
vi_out: lwz     0, 0x9C(1)
        cmpwi   0, 0
        bne     gx_end
        lwz     0, 0x8C(1)
        b       vi_end
        .macro  mark fn
        lis     8, dirty@ha
        li      0, 1
        stb     0, dirty@l(8)
        lhz     8, scrh-state(30)
        b       \fn
        .endm
rect_in: mark   rect_go
text_in: mark   text_go
sprite_in: mark sprite_go
tip_in: lwz     0, 0x9C(1)
        cmpwi   0, 0
        beq     1f
        lis     4, tip@ha
        stb     0, tip@l(4)
        lis     4, dirty@ha
        stb     0, dirty@l(4)
        b       tip_done
1:      lhz     4, scrh-state(30)
        b       tip_go

# hook on GXCopyDisp, r3 = picture, r4 = clear. Same frame as h_vi, 0x9C(1) = 1
h_copy: lis     12, emu@ha
        lbz     12, emu@l(12)
        cmpwi   12, 2
        beq     1f
        cmpwi   4, 0                    # displaced instruction
        go      0x803A3414
1:      stwu    1, -0xA0(1)
        stw     0, 8(1)
        stmw    3, 12(1)
        mfcr    0
        stw     0, 0x84(1)
        mfctr   0
        stw     0, 0x88(1)
        mflr    0
        stw     0, 0x8C(1)
        li      0, 1
        stw     0, 0x9C(1)
        lis     3, dirty@ha
        lbz     0, dirty@l(3)
        cmpwi   0, 0
        beq     2f
        li      0, 0
        stb     0, dirty@l(3)
        lis     3, SHADOW@h
        lis     4, (576*1280/32)@h
        ori     4, 4, (576*1280/32)@l
        mtctr   4
        addi    3, 3, -4
3:      stw     0, 4(3)
        stw     0, 8(3)
        stw     0, 12(3)
        stw     0, 16(3)
        stw     0, 20(3)
        stw     0, 24(3)
        stw     0, 28(3)
        stwu    0, 32(3)
        bdnz    3b
2:      lis     31, SHADOW@h
        b       h_draw                  # menu.s; comes back to gx_end

gx_end: lis     3, dirty@ha
        lbz     0, dirty@l(3)
        cmpwi   0, 0
        beq     9f
        bl      gx_conv
        bl      gx_quad
9:      lwz     0, 0x8C(1)
        mtlr    0
        lwz     0, 0x88(1)
        mtctr   0
        lwz     0, 0x84(1)
        mtcr    0
        lwz     0, 8(1)
        lmw     3, 12(1)
        addi    1, 1, 0xA0
        cmpwi   4, 0
        go      0x803A3414

# the buffer -> tiles of 4 x 4 pixels: 32 bytes A R, 32 bytes G B. r3 = source, r4 = target
gx_conv: mflr   0
        stw     0, 0x90(1)
        lis     3, gx_n@ha
        lwz     5, gx_n@l(3)
        addi    5, 5, 1
        stw     5, gx_n@l(3)
        lis     4, GXTEX@h
        li      0, 4*640*4/4            # the empty lines
        mtctr   0
        addi    6, 4, -4
        li      0, 0
1:      stwu    0, 4(6)
        bdnz    1b
        rlwinm  0, 5, 0, 24, 31         # the emulator looks only at samples of a texture to see that it has changed, the first bytes are
        rlwimi  0, 5, 8, 8, 15          # among them. They belong to a line that is not shown (A R A R, so A stays 0). In uncached
        stw     0, 0(4)                 # memory only whole words can be written, single bytes spoil their neighbours
        addis   4, 4, (4*640*4)@ha
        addi    4, 4, (4*640*4)@l
        lis     3, SHADOW@h
        li      26, 0                   # last pair of pixels and what became of it
        li      27, 0                   # A R A R
        li      28, 0                   # G B G B
        lhz     25, scrh-state(30)
        addi    25, 25, 3
        srwi    25, 25, 2               # rows of tiles
2:      li      24, 160
3:      li      23, 4                   # lines of a tile
        mr      5, 3
4:      lwz     6, 0(5)
        cmpw    6, 26
        beq     5f
        bl      gx_pair
5:      stw     27, 0(4)
        stw     28, 32(4)
        lwz     6, 4(5)
        cmpw    6, 26
        beq     5f
        bl      gx_pair
5:      stw     27, 4(4)
        stw     28, 36(4)
        addi    5, 5, 1280
        addi    4, 4, 8
        addic.  23, 23, -1
        bne     4b
        addi    3, 3, 8
        addi    4, 4, 32
        addic.  24, 24, -1
        bne     3b
        addi    3, 3, 1280*3
        addic.  25, 25, -1
        bne     2b
        lwz     0, 0x90(1)
        mtlr    0
        blr
# r6 = Y U Y V -> r26 = r6, r27 = A R A R, r28 = G B G B; Y = 0: nothing there. Uses r7-r12, r29
gx_pair: mr     26, 6
        li      27, 0
        li      28, 0
        cmpwi   6, 0
        beqlr
        rlwinm  7, 6, 16, 24, 31        # U
        addi    7, 7, -128
        clrlwi  8, 6, 24                # V
        addi    8, 8, -128
        mulli   9, 8, 409               # red
        mulli   10, 8, -208             # green
        mulli   0, 7, -100
        add     10, 10, 0
        mulli   11, 7, 516              # blue
        srwi    12, 6, 24
        li      29, 0
1:      cmpwi   12, 0
        beq     8f
        addi    12, 12, -16
        mulli   12, 12, 298
        addi    12, 12, 128
        oris    27, 27, 0xFF00
        add     8, 12, 9
        srawi   8, 8, 8
        cmpwi   8, 0
        bge     2f
        li      8, 0
2:      cmpwi   8, 255
        ble     2f
        li      8, 255
2:      slwi    8, 8, 16
        or      27, 27, 8
        add     8, 12, 10
        srawi   8, 8, 8
        cmpwi   8, 0
        bge     2f
        li      8, 0
2:      cmpwi   8, 255
        ble     2f
        li      8, 255
2:      slwi    8, 8, 24
        or      28, 28, 8
        add     8, 12, 11
        srawi   8, 8, 8
        cmpwi   8, 0
        bge     2f
        li      8, 0
2:      cmpwi   8, 255
        ble     2f
        li      8, 255
2:      slwi    8, 8, 16
        or      28, 28, 8
8:      cmpwi   29, 0                   # the right pixel: the left one goes to the other half and back at the end
        rotlwi  27, 27, 16
        rotlwi  28, 28, 16
        bnelr
        li      29, 1
        rlwinm  12, 6, 24, 24, 31
        b       1b

# lays the texture over the whole picture. The game keeps in mind what it told the graphics chip: so its own functions (gx...) wherever
# there is one, and the z test, which also decides about clearing the picture, is put back
gx_quad: mflr   0
        stw     0, 0x90(1)
        li      3, 0
        gx      0x8036B6BC              # gxSetNumChans
        li      3, 1
        gx      0x8036B75C              # gxSetNumTexGens
        li      3, 1
        gx      0x8036B708              # gxSetNumTevStages
        li      3, 0
        gx      0x803A4ED8              # GXSetNumIndStages
        li      3, 0
        gx      0x803A4EF8              # GXSetTevDirect
        arg4    0, 0, 0, 255
        gx      0x8036B7B0              # gxSetTevOrder
        arg4    0, 15, 15, 15
        li      7, 8
        gx      0x8036B150              # gxSetTevColourIn: the texture
        arg4    0, 7, 7, 7
        li      7, 4
        gx      0x8036B1AC              # gxSetTevAlphaIn
        arg4    0, 0, 0, 0
        li      7, 1
        li      8, 0
        gx      0x8036B7B4              # gxSetTevColourOp
        arg4    0, 0, 0, 0
        li      7, 1
        li      8, 0
        gx      0x8036B7BC              # gxSetTevAlphaOp
        arg4    0, 1, 4, 60
        gx      0x8036B7C4              # gxSetTexCoordGen
        li      3, 7
        li      4, 0
        gx      0x8036B3F0              # gxSetAlphaCompare
        lbz     23, GXDATA_V(13)
        lwz     24, GXDATA_V+4(13)
        lbz     25, GXDATA_V+12(13)
        li      3, 0
        li      4, 7
        li      5, 0
        gx      0x8036B338              # gxSetZMode
        li      3, 0
        gx      0x8036B620              # gxSetCullMode
        mr      26, 3
        li      3, 60                   # the unit matrix
        li      4, 1
        gx      0x8036B668              # gxSetCurrentMtx
        mr      27, 3
        lis     28, gx_one@ha
        addi    28, 28, gx_one@l
        lfs     1, 0(28)
        lfs     2, 0(28)
        lfs     3, 8(28)
        lfs     4, 12(28)
        lfs     5, 0(28)
        lfs     6, 4(28)
        gx      0x803A6308              # GXSetViewport
        arg4    0, 0, 640, 448
        gx      0x803A6384              # GXSetScissor
        lis     3, gx_proj@ha
        addi    3, 3, gx_proj@l
        li      4, 1
        gx      0x803A600C              # GXSetProjection
        gx      0x803A15FC              # GXClearVtxDesc
        li      3, 9
        li      4, 1
        gx      0x803A11BC              # GXSetVtxDesc: position
        li      3, 13
        li      4, 1
        gx      0x803A11BC              # place in the texture
        arg4    6, 9, 0, 4
        li      7, 0
        gx      0x803A1630              # GXSetVtxAttrFmt
        arg4    6, 13, 1, 2
        li      7, 15
        gx      0x803A1630
        lis     3, tip@ha
        lbz     0, tip@l(3)
        cmpwi   0, 0
        beq     1f
        li      0, 0
        stb     0, tip@l(3)
        arg4    584, 412, 28, 36
        gx      0x803A2CDC              # GXSetTexCopySrc
        arg4    28, 36, 6, 0
        gx      0x803A2D40              # GXSetTexCopyDst
        lis     3, TIPTEX@h
        li      4, 0
        gx      0x803A354C              # GXCopyTex
        arg4    0, 1, 0, 0
        gx      0x8036B550              # no blending
        lis     4, TIPTEX@h
        li      5, 28
        li      6, 36
        lis     29, gx_tip@ha
        addi    29, 29, gx_tip@l
        bl      gx_rect
1:      arg4    1, 1, 5, 0
        gx      0x8036B550              # gxSetBlendMode: ours + what is left of the picture
        lhz     5, scrh-state(30)
        addi    5, 5, 4
        slwi    5, 5, 15
        li      0, TEXH
        divwu   5, 5, 0                 # lower edge
        lis     29, gx_all@ha
        addi    29, 29, gx_all@l
        sth     5, 22(29)
        lis     4, GXTEX@h
        ori     4, 4, GXTEX@l
        li      5, 640
        li      6, TEXH
        bl      gx_rect
        mr      3, 23
        mr      4, 24
        mr      5, 25
        gx      0x8036B338
        mr      3, 26
        gx      0x8036B620
        mr      3, 27
        li      4, 1
        gx      0x8036B668
        lwz     0, 0x90(1)
        mtlr    0
        blr

# r4 = texture (RGBA8), r5, r6 = its size, r29 = where to
gx_rect: mflr   0
        stw     0, 0x94(1)
        lis     3, gx_obj@ha
        addi    3, 3, gx_obj@l
        li      7, 6
        li      8, 0
        li      9, 0
        li      10, 0
        gx      0x803A3DF4              # GXInitTexObj
        gx      0x803A4514              # GXInvalidateTexAll
        lis     3, gx_obj@ha
        addi    3, 3, gx_obj@l
        li      4, 0
        gx      0x803A4330              # GXLoadTexObj
        li      3, 0x80
        li      4, 6
        li      5, 4
        gx      0x803A2840              # GXBegin
        lis     3, 0xCC01
        lfs     0, 0(29)
        lfs     1, 4(29)
        lfs     2, 8(29)
        lfs     3, 12(29)
        lhz     5, 16(29)
        lhz     6, 18(29)
        lhz     7, 20(29)
        lhz     8, 22(29)
        stfs    0, -0x8000(3)
        stfs    1, -0x8000(3)
        sth     5, -0x8000(3)
        sth     6, -0x8000(3)
        stfs    2, -0x8000(3)
        stfs    1, -0x8000(3)
        sth     7, -0x8000(3)
        sth     6, -0x8000(3)
        stfs    2, -0x8000(3)
        stfs    3, -0x8000(3)
        sth     7, -0x8000(3)
        sth     8, -0x8000(3)
        stfs    0, -0x8000(3)
        stfs    3, -0x8000(3)
        sth     5, -0x8000(3)
        sth     8, -0x8000(3)
        lwz     0, 0x94(1)
        mtlr    0
        blr

# captain order (h_draft in srv.s): only where the game sorts by it. The other way of playing (0) goes by the sides and shows the field as it is
draft_in: li    28, 0
        lwz     3, -9356(13)
        lbz     0, 292(3)
        cmpwi   0, 0
        beqlr
        b       h_draft+4

# on the game's sorting function 80382344 (behind the part with the check sum): when the players of a match have been put in order by h_draft,
# they get their real points back at once, as the page copies them only one time right after it
        .set SORT, 0x80382344
        .set DRAFT_CMP, 0x8012B3CC      # compares the players
        .set DRAFT_MGR, -8816           # (r13): +44 players, 416 bytes each; +3388 the message, 128 bytes each. Points at +24
sort_go: stwu   1, -64(1)               # the instruction replaced
        lis     12, (SORT+4)@h
        ori     12, 12, (SORT+4)@l
        mtctr   12
        bctr
h_sort: lis     12, DRAFT_CMP@h
        ori     12, 12, DRAFT_CMP@l
        cmplw   6, 12
        bne     sort_go
        mflr    0
        stwu    1, -0x10(1)
        stw     0, 0x14(1)
        bl      sort_go
        lwz     3, DRAFT_MGR(13)
        addi    5, 3, 3388+24
        li      7, 128
        bl      2f
        addi    5, 3, 44+24
        li      7, 416
        bl      2f
        lwz     0, 0x14(1)
        mtlr    0
        addi    1, 1, 0x10
        blr
2:      li      6, 8                    # r5 = first points, r7 = from one to the next
        mtctr   6
3:      lwz     4, 0(5)
        srwi    0, 4, 30
        cmpwi   0, 1
        bne     5f
        andis.  0, 4, 0x2000
        beq     4f
        xoris   4, 4, 0x0FFF
        xori    4, 4, 0xFFFE
4:      rlwinm  4, 4, 31, 5, 31         # bits 1-27
        stw     4, 0(5)
5:      add     5, 5, 7
        bdnz    3b
        blr

# The HOME menu lies above everything: while it is there our pages are neither drawn nor do they get any buttons. At the very end, so that no
# hook moves and the check sum of the game's program (Get-Sum.ps1) stays the same
        .set HOME_MENU, -6920           # (r13): +145 = it is on the screen
setup_g: lwz    3, HOME_MENU(13)
        cmpwi   3, 0
        beq     1f
        lbz     3, 145(3)
        cmpwi   3, 0
        bne     vi_out
1:      b       setup
input_g: lwz    12, HOME_MENU(13)
        cmpwi   12, 0
        beq     1f
        lbz     12, 145(12)
        cmpwi   12, 0
        bnelr
1:      b       input
# the buttons belong to our page: the game gets none of them but HOME. r30 = record, r0 stays 0
keep_home: lhz  3, 0(30)
        rlwinm  3, 3, 0, 16, 16
        sth     3, 0(30)
        blr
# the same for what the game has made of it, r3 = its channel: buttons, held, new. r0 stays 0
keep_two: lhz   4, 0(3)
        rlwinm  4, 4, 0, 16, 16
        sth     4, 0(3)
        lwz     4, 0x34(3)
        rlwinm  4, 4, 0, 16, 16
        stw     4, 0x34(3)
        lwz     4, 0x38(3)
        rlwinm  4, 4, 0, 16, 16
        stw     4, 0x38(3)
        blr

# ---- vibration of GameCube pads: line on the controller map (page_in and input in menu.s jump here, so that nothing before moves), kept as the
# second byte of s_on in the file, a bit for each player who has it switched off. pad.s takes it from RUM_OFF
        .set RUM_OFF, 0x80005C50
# what is done every frame with the first controller there is: set_tick, then ours
set_tk2: mflr   0
        stwu    1, -0x10(1)
        stw     0, 0x14(1)
        stw     31, 8(1)
        bl      set_tick
        lis     31, srv@ha
        addi    31, 31, srv@l
        lbz     0, s_got-srv(31)
        cmpwi   0, 0
        beq     8f
        lis     5, rum_sav@ha
        lbz     6, rum_sav@l(5)
        cmpwi   6, 255
        bne     2f
        lis     4, SRV_BUF@ha           # just read, or there is none
        addi    4, 4, SRV_BUF@l
        lwz     0, 0(4)
        lwz     3, s_id-srv(31)
        li      6, 0
        cmpw    0, 3
        bne     1f
        lbz     6, s_on+1-srv(4)
        clrlwi  6, 6, 28
1:      stb     6, s_on+1-srv(31)
        stb     6, rum_sav@l(5)
        b       8f
2:      lbz     7, s_on+1-srv(31)
        cmpw    7, 6
        beq     8f
        lbz     0, s_ovl-srv(31)        # changed: written when the page is closed
        cmpwi   0, 0
        bne     8f
        lis     3, IG_SCREENS@ha
        addi    3, 3, IG_SCREENS@l
        bl      top
        cmpwi   3, S_CTRLMAP
        beq     8f
        lbz     7, s_on+1-srv(31)
        lis     5, rum_sav@ha
        stb     7, rum_sav@l(5)
        bl      srv_save
8:      lbz     7, s_on+1-srv(31)
        lwz     3, HOME_MENU(13)        # nothing shakes under the HOME menu
        cmpwi   3, 0
        beq     1f
        lbz     0, 145(3)
        cmpwi   0, 0
        beq     1f
        li      7, 15
1:      lis     5, RUM_OFF@ha
        stb     7, RUM_OFF@l(5)
        lwz     31, 8(1)
        lwz     0, 0x14(1)
        mtlr    0
        addi    1, 1, 0x10
        blr
# r3 = 1 up, 2 down, r4 = line 0..2 -> r4
rnext:  addi    4, 4, 1
        andi.   0, 3, 1
        beq     1f
        addi    4, 4, -2
1:      cmpwi   4, 0
        bge     1f
        li      4, 2
1:      cmpwi   4, 3
        bltlr
        li      4, 0
        blr
# left, right in line 2 of player r29 (r5 = state + player)
rsel:   lbz     0, row-state(5)
        cmpwi   0, 2
        beq     1f
        b       rsel_b                  # too far for a branch with a condition
1:
        lbz     4, kind-state(5)
        cmpwi   4, 0
        beq     1f
        lis     6, (s_on+1)@ha
        li      3, 1
        slw     3, 3, 29
        lbz     4, (s_on+1)@l(6)
        xor     4, 4, 3
        stb     4, (s_on+1)@l(6)
1:      b       inp8
# r5 = names of the lines, r0 = r28 * 4 -> r5 = name of line r28, 3 is ours
rname:  cmpwi   28, 3
        beq     2f
        blt     1f
        addic   0, 0, -4
1:      lwzx    5, 5, 0
        blr
2:      lwz     0, langoff-state(30)
        li      5, TEXTS
        divwu   0, 0, 5
        slwi    0, 0, 2
        lis     5, rum_names@ha
        addi    5, 5, rum_names@l
        lwzx    5, 5, 0
        blr
# r5 + r0 * 4 -> r5 = where the text for the pictures stands, in line 3 for on or off of player r27
rval:   slwi    0, 0, 2
        add     5, 5, 0
        cmpwi   28, 3
        bnelr
        lis     5, (s_on+1)@ha
        lbz     5, (s_on+1)@l(5)
        srw     5, 5, 27
        not     5, 5
1:      clrlwi  5, 5, 31                # 1 on
        lwz     0, langoff-state(30)
        li      8, TEXTS
        divwu   0, 0, 8
        slwi    0, 0, 1
        add     5, 5, 0
        slwi    5, 5, 2
        lis     8, rum_vals@ha
        addi    8, 8, rum_vals@l
        add     5, 5, 8
        blr
# the same for a Wii Remote: there the setting of the console counts
rrem:   add     5, 5, 0
        cmpwi   28, 3
        bnelr
        lwz     5, -2024(13)
        neg     0, 5
        or      5, 0, 5
        srwi    5, 5, 31
        b       1b
rum_sav: .byte  255                     # as in the file, 255 not read yet
        .balign 4
        .include "menu_data2.s"
        .balign 4
