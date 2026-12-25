# Online with an own server. On the screen where the Mii is chosen (0x36, before anything is sent) the line for the page number shows
# the server; the D-pad opens our page to choose it: Wiimmfi or an own server with its address (digits or a name, looked up when the
# player logs in) and lobby, on a keyboard for the hand or the D-pad. The last four servers can be taken from a list. The names in the
# program are replaced by the address then; the ones from the disc are kept to come back.
# Kept in the file "mscserver" next to the saved game. Included by menu.s
        .set SRV_KEEP,  0x80702200      # the names as they are on the disc: SRV_N x 40 bytes (SRV_N, srv_tab: Build-Menu.ps1)
        .set s_wide,    0x80702700      # the line, 256 letters at most
        .set SET_TEXT,  0x80301534
        .set GETHOST,   0x80414BB4      # SOGetHostByName
        .set SIGN,      0x8050B6E8      # 32 bytes: key of the ranking entries
        .set CIPHER,    0x806DBA18      # six letters: key of the search answers
        .set S_NAME,    32              # longest name with its 0
        .set S_REC,     S_NAME+4        # an entry of the list: name, lobby
        .set S_RECS,    4
srv:                                    # -> file
s_id:   .ascii  "SRV4"                  # up to v26 SRV1, 2, 3: other order, see srv_load
s_on:   .byte   0, 0, 0, 0              # 0 Wiimmfi, 1 own server
s_set:  .long   0, 0                    # layouts and pictures of the four players (preset, face) as in the file
s_net:  .space  S_NAME                  # address or name of the server, zeros behind it
s_code: .space  4                       # lobby on this server, 0 = none
s_rec:  .space  S_REC*S_RECS
        .balign 32
        .set    S_LEN, . - srv
s_obj:  .long   0                       # text on the open screen
s_rest: .long   -1                      # minutes until the ranking starts again as told at the login, -1 never
s_ltb:  .long   0                       # upper half of the clock at that time
s_new:  .byte   0                       # changed, not in the file yet
s_got:  .byte   0                       # file read, names kept
s_ovl:  .byte   0                       # our page open on this screen: 1 controllers, 2 server
s_sel:  .byte   2                       # server page: chosen thing, line that is written in (0 address, 1 lobby)
s_fld:  .byte   0
s_ser:  .byte   0                       # matches of a series as told by the server, 0 = an older one that says nothing
s_hold: .byte   0                       # readings DELETE has been held down
s_loc:  .byte   0                       # online since the choice of the Mii (loc_tick)
l_want: .byte   0                       # as the texts are now: 1 ours
        .balign 4
l_ent:  .long   0                       # table of the game that was done, where its first one of ours stands and what it says
l_at:   .long   0
l_val:  .long   0
s_rd:   .space  12                      # address of the server in digits
s_name: .asciz  "mscserver"
s_ip:   .space  16                      # "192.168.178.20"
s_pre:  .asciz  "SERVER: "
s_lob:  .asciz  "   LOBBY-CODE: "
s_wii:  .asciz  "WIIMMFI"
s_http: .asciz  "http://"
s_k1:   .asciz  "/ac"
        .space  12
s_k2:   .asciz  "/"
s_k3:   .asciz  "/games/"
# things on the page: x / 4, y / 2, width / 4, what: a letter, or 1 Wiimmfi, 2 own server, 3 address, 4 lobby, 5 delete, 6 done, 8.. list
        .macro  keyrow y, a:vararg
        .set    kx, 15
        .irp    c, \a
        .byte   kx, \y, 13, \c
        .set    kx, kx+13
        .endr
        .endm
s_keys: .byte   15, 37, 65, 1, 80, 37, 65, 2, 15, 52, 130, 3, 15, 67, 130, 4
        keyrow  83, '1', '2', '3', '4', '5', '6', '7', '8', '9', '0'
        keyrow  98, 'Q', 'W', 'E', 'R', 'T', 'Y', 'U', 'I', 'O', 'P'
        keyrow  113, 'A', 'S', 'D', 'F', 'G', 'H', 'J', 'K', 'L', '-'
        keyrow  128, 'Z', 'X', 'C', 'V', 'B', 'N', 'M', '.'
        .set    K_DEL, (. - s_keys) / 4
        .byte   119, 128, 26, 5
        .byte   15, 146, 65, 8, 80, 146, 65, 9, 15, 160, 65, 10, 80, 160, 65, 11, 55, 177, 50, 6
        .set    KEYS, (. - s_keys) / 4
        .balign 4
# replaces "bl SET_TEXT" for the page number: r3 = text
h_srv:  stwu    1, -0x20(1)
        mflr    0
        stw     0, 0x24(1)
        stw     31, 0x1C(1)
        lis     31, srv@ha
        addi    31, 31, srv@l
        stw     3, s_obj-srv(31)
        lbz     0, s_got-srv(31)
        cmpwi   0, 0
        bne     1f
        bl      srv_load
        bl      srv_set
1:      bl      srv_show
        lwz     31, 0x1C(1)
        lwz     0, 0x24(1)
        mtlr    0
        addi    1, 1, 0x20
        blr

# r31 = srv: writes the line
srv_show: mflr  0
        stwu    1, -0x10(1)
        stw     0, 0x14(1)
        lis     7, (s_wide-2)@ha
        addi    7, 7, (s_wide-2)@l
        addi    5, 31, s_pre-srv-1
        bl      5f
        lbz     0, s_on-srv(31)
        cmpwi   0, 0
        addi    5, 31, s_wii-srv-1
        beq     1f
        addi    5, 31, s_net-srv-1
        bl      5f
        lbz     0, s_code-srv(31)
        cmpwi   0, 0
        beq     2f
        addi    5, 31, s_lob-srv-1
        bl      5f
        addi    5, 31, s_code-srv-1
        li      9, 4
3:      lbzu    0, 1(5)
        cmpwi   0, 0
        beq     2f
        sthu    0, 2(7)
        addic.  9, 9, -1
        bne     3b
        b       2f
1:      bl      5f
2:      li      0, 0
        sthu    0, 2(7)
        lwz     3, s_obj-srv(31)
        lis     0, 0x4339               # x = 185: ends at the right edge of the board
        stw     0, 60(3)
        lis     0, 0xC2D0               # y = -104: up to two lines fit above the hint
        stw     0, 64(3)
        lis     4, s_wide@ha
        addi    4, 4, s_wide@l
        far     SET_TEXT
        lwz     0, 0x14(1)
        mtlr    0
        addi    1, 1, 0x10
        blr
5:      lbzu    0, 1(5)                 # bytes at r5+1 -> letters behind r7
        cmpwi   0, 0
        beqlr
        sthu    0, 2(7)
        b       5b

# from h_vi (r30, r31 as there): below that line D-pad: server, X: controller page (with one that has an X)
mii_hint: mflr  0
        stw     0, 0x94(1)
        box     132, 350, 380, 24, BACK
        bl      setlang
        slwi    5, 5, 3
        lbz     0, anycc-state(30)
        cmpwi   0, 0
        beq     1f
        addi    5, 5, 4
1:      lis     6, srv_hint@ha
        addi    6, 6, srv_hint@l
        lwzx    5, 6, 5
        li      3, 322
        li      4, 352
        lut     6, lut_n
        bl      textc
        lwz     0, 0x94(1)
        mtlr    0
        blr

# from h_chan: closes our page when its screen is gone, keeps what was changed
srv_tick: mflr  0
        stwu    1, -0x20(1)
        stw     0, 0x24(1)
        stw     31, 0x1C(1)
        lis     31, srv@ha
        addi    31, 31, srv@l
        lwz     0, s_obj-srv(31)
        cmpwi   0, 0
        beq     9f
        lis     3, FE_SCREENS@ha
        addi    3, 3, FE_SCREENS@l
        bl      top
        cmpwi   3, S_MII
        beq     9f
        cmpwi   3, S_MII+1              # its question "use this Mii?" lies on top
        beq     8f
        li      0, 0
        stw     0, s_obj-srv(31)
        stb     0, s_ovl-srv(31)
8:      lbz     0, s_new-srv(31)
        cmpwi   0, 0
        beq     9f
        bl      srv_save
9:      lwz     31, 0x1C(1)
        lwz     0, 0x24(1)
        mtlr    0
        addi    1, 1, 0x20
        blr

# ---- the page: buttons. r3 = newly pressed, r28 = all, r29 = channel, r31 = state (from "input")
srv_key: stwu   1, -0x40(1)
        mflr    0
        stw     0, 0x44(1)
        stmw    24, 0x18(1)
        mr      26, 3
        lis     27, srv@ha
        addi    27, 27, srv@l
        lis     25, (s_keys-4)@ha
        addi    25, 25, (s_keys-4)@l
        slwi    5, 29, 2                # where the hand has moved to
        add     5, 5, 31
        lha     8, hxy-state(5)
        lha     9, hxy+2-state(5)
        lwz     0, hxy-state(5)
        lwz     4, lastxy-state(5)
        cmpw    0, 4
        beq     3f
        stw     0, lastxy-state(5)
        srawi   8, 8, 2
        srawi   9, 9, 1
        li      6, 0
1:      lbzu    0, 4(25)
        subf    0, 0, 8
        lbz     4, 2(25)
        cmplw   0, 4
        bge     2f
        lbz     0, 1(25)
        subf    0, 0, 9
        cmplwi  0, 13
        bge     2f
        bl      s_vis
        bne     4f
2:      addi    6, 6, 1
        cmpwi   6, KEYS
        blt     1b
        b       3f
4:      stb     6, s_sel-srv(27)
3:      lbz     6, s_sel-srv(27)         # with Wiimmfi most things are gone
        bl      s_vis
        bne     1f
        stb     4, s_sel-srv(27)        # 0, Wiimmfi
1:      andi.   0, 26, C_PLUS
        bne     k_done
        andi.   0, 28, C_B              # B: last letter away, goes on when held. Nothing there: back, with a new press
        beq     5f
        lbz     0, s_on-srv(27)
        cmpwi   0, 0
        beq     2f
        lbz     4, s_fld-srv(27)
        lbz     0, s_net-srv(27)
        cmpwi   4, 0
        beq     1f
        lbz     0, s_code-srv(27)
1:      cmpwi   0, 0
        beq     2f
        andi.   0, 26, C_B
        li      4, 0
        bne     3f
        lbz     4, s_hold-srv(27)
        addi    4, 4, 1
        cmpwi   4, 34
        blt     3f
        li      4, 28
3:      stb     4, s_hold-srv(27)
        cmpwi   4, 0
        beq     k_del
        cmpwi   4, 28
        beq     k_del
        b       k_end
2:      andi.   0, 26, C_B
        bne     k_done
        b       k_end
5:      andi.   0, 26, C_A
        bne     k_act
        li      4, 0                    # DELETE held: one letter after the other
        andi.   0, 28, C_A
        beq     1f
        lbz     0, s_sel-srv(27)
        cmpwi   0, K_DEL
        bne     1f
        lbz     4, s_hold-srv(27)
        addi    4, 4, 1
        cmpwi   4, 34
        blt     1f
        li      4, 28
1:      stb     4, s_hold-srv(27)
        cmpwi   4, 28
        beq     k_act
        li      7, 0
        li      8, 0
        bl      dir                     # 1 up, 2 down, 4 left, 8 right
        cmpwi   3, 0
        beq     k_end
        lis     25, s_keys@ha           # the nearest thing in this direction
        addi    25, 25, s_keys@l
        lbz     24, s_sel-srv(27)
        slwi    4, 24, 2
        add     4, 4, 25
        lbz     8, 0(4)
        lbz     0, 2(4)
        srwi    0, 0, 1
        add     8, 8, 0
        lbz     9, 1(4)
        li      6, 0
        li      12, 9999
1:      bl      s_vis
        beq     5f
        lbz     10, 0(25)
        lbz     0, 2(25)
        srwi    0, 0, 1
        add     10, 10, 0
        subf    10, 8, 10               # to the right
        lbz     11, 1(25)
        subf    11, 9, 11               # down
        andi.   0, 3, 3
        beq     2f
        srawi   5, 10, 31               # up, down: next line first
        xor     10, 10, 5
        subf    10, 5, 10
        andi.   0, 3, 1
        beq     4f
        neg     11, 11
4:      cmpwi   11, 0
        ble     5f
        mulli   11, 11, 8
        add     10, 10, 11
        b       3f
2:      cmpwi   11, 0                   # left, right: in the line
        bne     5f
        andi.   0, 3, 4
        beq     3f
        neg     10, 10
3:      cmpwi   10, 0
        ble     5f
        cmpw    10, 12
        bge     5f
        mr      12, 10
        mr      24, 6
5:      addi    25, 25, 4
        addi    6, 6, 1
        cmpwi   6, KEYS
        blt     1b
        stb     24, s_sel-srv(27)
        b       k_end
k_act:  bl      setlang
        lbz     3, s_sel-srv(27)
        bl      s_char
        li      0, 1
        cmpwi   3, 2
        ble     3f
        cmpwi   3, 4
        ble     4f
        cmpwi   3, 5
        beq     5f
        cmpwi   3, 6
        beq     k_done
        cmpwi   3, 12
        blt     6f
        stb     0, s_on-srv(27)         # a letter
        lbz     0, s_fld-srv(27)
        cmpwi   0, 0
        addi    5, 27, s_net-srv-1
        li      6, S_NAME-1
        beq     1f
        cmpwi   3, '0'                  # the lobby has only letters and digits
        blt     k_end
        addi    5, 27, s_code-srv-1
        li      6, 4
1:      lbzu    0, 1(5)
        cmpwi   0, 0
        beq     2f
        addic.  6, 6, -1
        bne     1b
        b       k_end
2:      stb     3, 0(5)
        b       k_new
3:      addi    3, 3, -1                # Wiimmfi or not
        stb     3, s_on-srv(27)
        b       k_new
4:      stb     0, s_on-srv(27)         # line to write in
        addi    3, 3, -3
        stb     3, s_fld-srv(27)
        b       k_new
5:
k_del:  lbz     0, s_fld-srv(27)        # last letter away
        cmpwi   0, 0
        addi    5, 27, s_net-srv
        li      6, S_NAME-2
        beq     1f
        addi    5, 27, s_code-srv
        li      6, 3
1:      lbzx    0, 5, 6
        cmpwi   0, 0
        bne     2f
        addic.  6, 6, -1
        bge     1b
        b       k_end
2:      li      0, 0
        stbx    0, 5, 6
        b       k_new
6:      addi    4, 3, -8                # from the list
        mulli   4, 4, S_REC
        add     4, 4, 27
        addi    4, 4, s_rec-srv
        lbz     3, 0(4)
        cmpwi   3, 0
        beq     k_end
        stb     0, s_on-srv(27)
        addi    3, 27, s_net-srv
        bl      s_36
k_new:  li      0, 1
        stb     0, s_new-srv(27)
        b       k_end
k_done: li      0, 0
        stb     0, s_ovl-srv(27)
        add     5, 31, 29
        li      0, 1
        stb     0, swallow-state(5)
        lbz     0, s_net-srv(27)
        cmpwi   0, 0
        bne     1f
        stb     0, s_on-srv(27)
1:      mr      31, 27
        lbz     0, s_on-srv(31)
        cmpwi   0, 0
        beq     2f
        bl      s_push
2:      bl      srv_set
        bl      srv_show
k_end:  lmw     24, 0x18(1)
        lwz     0, 0x44(1)
        mtlr    0
        addi    1, 1, 0x40
        blr
# r6 = number of a thing, r27 = srv -> r4 and flag "ne": it is there. With Wiimmfi only the choice and "done"
s_vis:  lbz     4, s_on-srv(27)
        cmpwi   4, 0
        bnelr
        cmpwi   6, 2
        blt     1f
        cmpwi   6, KEYS-1
        beq     1f
        cmpwi   4, 0
        blr
1:      li      4, 1
        cmpwi   4, 0
        blr
# r3 = number of a thing, r5 = language -> r3 = what it is; a German keyboard has Z and Y the other way round. Uses r0, r4
s_char: slwi    3, 3, 2
        lis     4, (s_keys+3)@ha
        addi    4, 4, (s_keys+3)@l
        lbzx    3, 4, 3
        cmpwi   5, 1
        bnelr
        addi    0, 3, -'Y'
        cmplwi  0, 1
        bgtlr
        subfic  3, 3, 'Y'+'Z'
        blr
# r4 -> r3: an entry of the list; keeps all but r0, r5, r6
s_36:   li      5, S_REC-4
1:      lwzx    6, 4, 5
        stwx    6, 3, 5
        addic.  5, 5, -4
        bge     1b
        blr
# r31 = srv: the server to the top of the list
s_push: mflr    12
        lbz     0, s_net-srv(31)
        cmpwi   0, 0
        beqlr
        li      7, 0                    # where it is now, else the last one
        addi    8, 31, s_rec-srv
1:      li      5, S_REC-4
        addi    9, 31, s_net-srv
2:      lwzx    0, 9, 5
        lwzx    6, 8, 5
        cmpw    0, 6
        bne     3f
        addic.  5, 5, -4
        bge     2b
        b       4f
3:      cmpwi   7, S_RECS-1
        beq     4f
        addi    7, 7, 1
        addi    8, 8, S_REC
        b       1b
4:      cmpwi   7, 0                    # those before it move down
        beq     5f
        mr      3, 8
        addi    4, 8, -S_REC
        bl      s_36
        addi    8, 8, -S_REC
        addi    7, 7, -1
        b       4b
5:      mr      3, 8
        addi    4, 31, s_net-srv
        bl      s_36
        mtlr    12
        blr

# ---- the page: picture. From h_vi (r30 = state, r31 = picture), ends like the other pages with the hands
page_srv: mflr  0
        stw     0, 0x94(1)
        bl      setlang
        mr      21, 5
        mulli   0, 5, 40
        lis     26, srv_tx@ha           # title, own server, address, lobby, delete, done, four lines about Wiimmfi
        addi    26, 26, srv_tx@l
        add     26, 26, 0
        lis     27, srv@ha
        addi    27, 27, srv@l
        box     112, 400, 420, 26, 0x10801080        # the lower edge of the game's board
        lwz     5, 0(26)
        bl      board_bg
        lbz     0, s_on-srv(27)
        cmpwi   0, 0
        bne     2f
        li      3, 60
        li      4, 126
        li      5, 516
        li      6, 146
        lis     7, BACK@h
        ori     7, 7, BACK@l
        bl      rect
        li      28, 0
1:      slwi    0, 28, 2
        add     5, 26, 0
        lwz     5, 24(5)
        mulli   4, 28, 32
        addi    4, 4, 142
        li      3, 318
        lut     6, lut_n
        bl      textc
        addi    28, 28, 1
        cmpwi   28, 4
        blt     1b
2:      li      28, 0
1:      mr      6, 28
        bl      s_vis
        beq     s_next
        lis     5, s_keys@ha
        addi    5, 5, s_keys@l
        slwi    0, 28, 2
        add     5, 5, 0
        lbz     25, 0(5)                # x, y, width
        slwi    25, 25, 2
        lbz     29, 1(5)
        slwi    29, 29, 1
        lbz     24, 2(5)
        slwi    24, 24, 2
        mr      3, 28
        mr      5, 21
        bl      s_char
        mr      23, 3
        lis     7, BACK@h
        ori     7, 7, BACK@l
        lut     22, lut_n
        lbz     0, s_sel-srv(27)
        cmpw    0, 28
        bne     2f
        lis     7, BAR@h
        ori     7, 7, BAR@l
        lut     22, lut_s
2:      mr      3, 25
        mr      4, 29
        addi    5, 24, -4
        li      6, 26
        bl      rect
        lbz     3, s_on-srv(27)
        cmpwi   23, 2
        bgt     3f
        addi    0, 23, -1               # Wiimmfi, own server: the one that counts is orange
        cmpw    0, 3
        bne     2f
        addi    22, 22, 1024
2:      lwz     5, 4(26)
        cmpwi   23, 1
        bne     s_mid
        lis     5, s_tw@ha
        addi    5, 5, s_tw@l
        b       s_mid
3:      cmpwi   23, 4
        bgt     3f
        slwi    0, 23, 2                # address, lobby: name, what is written, a mark where the next letter goes
        add     5, 26, 0
        lwz     5, -4(5)
        addi    3, 25, 10
        addi    4, 29, 3
        mr      6, 22
        bl      text
        addi    5, 27, s_net-srv
        li      6, S_NAME-1
        cmpwi   23, 3
        beq     2f
        addi    5, 27, s_code-srv
        li      6, 4
2:      li      7, 360
        bl      s_dyn
        mr      20, 3
        addi    3, 25, 150
        addi    4, 29, 3
        addi    6, 22, 1024
        bl      text
        lbz     3, s_on-srv(27)
        lbz     4, s_fld-srv(27)
        addi    0, 23, -3
        cmpwi   3, 0
        beq     s_next
        cmpw    0, 4
        bne     s_next
        addi    3, 20, 152
        add     3, 3, 25
        addi    4, 29, 4
        li      5, 4
        li      6, 18
        lis     7, MARK@h
        ori     7, 7, MARK@l
        bl      rect
        b       s_next
3:      cmpwi   23, 7
        bge     3f
        lwz     5, 16(26)
        cmpwi   23, 5
        beq     s_mid
        lwz     5, 20(26)
        b       s_mid
3:      cmpwi   23, 12
        blt     3f
        stb     23, 8+0x90(1)           # a letter
        addi    5, 1, 0x98
        li      6, 1
        li      7, 60
        bl      s_dyn
s_mid:  srwi    3, 24, 1                # r5 = string, into the middle
        add     3, 3, 25
        addi    3, 3, -2
        addi    4, 29, 3
        mr      6, 22
        bl      textc
        b       s_next
3:      addi    0, 23, -8               # from the list: address, and on the right the lobby
        mulli   0, 0, S_REC
        add     20, 27, 0
        addi    20, 20, s_rec-srv
        mr      5, 20
        li      6, S_NAME-1
        li      7, 180
        bl      s_dyn
        addi    3, 25, 8
        addi    4, 29, 3
        mr      6, 22
        bl      text
        addi    5, 20, S_NAME
        li      6, 4
        li      7, 80
        bl      s_dyn
        add     3, 25, 24
        addi    3, 3, -68
        addi    4, 29, 3
        addi    6, 22, 1024
        bl      text
s_next: addi    28, 28, 1
        cmpwi   28, KEYS
        blt     1b
        b       hand_all
# r5 = letters up to a 0, r6 = at most so many, r7 = at most so wide -> r5 = string for "text", r3 = its width. Uses r0, r3-r12
s_dyn:  lis     8, s_str@ha
        addi    8, 8, s_str@l
        addi    9, 8, 1
        li      3, 0
        addi    5, 5, -1
1:      addic.  6, 6, -1
        blt     2f
        lbzu    10, 1(5)
        cmpwi   10, 0
        beq     2f
        lis     11, (abc_gl-' ')@ha
        addi    11, 11, (abc_gl-' ')@l
        lbzx    10, 11, 10
        lis     11, glyphs@ha
        addi    11, 11, glyphs@l
        slwi    0, 10, 3
        lhzx    0, 11, 0
        add     3, 3, 0
        add     3, 3, 0
        cmpw    3, 7
        bgt     3f
        stbu    10, 1(9)
        b       1b
3:      subf    3, 0, 3
        subf    3, 0, 3
2:      li      0, 255
        stb     0, 1(9)
        sth     3, 0(8)
        mr      5, 8
        blr
s_str:  .space  40
        .balign 4

# r31 = srv: puts the names of the chosen server into the program
srv_set: mflr   12
        addi    7, 31, s_ip-srv-1       # address without leading zeros
        li      6, 0
        addi    5, 31, s_rd-srv-1
1:      lbzu    8, 1(5)
        lbzu    9, 1(5)
        lbzu    10, 1(5)
        cmpwi   8, 0
        beq     2f
        addi    0, 8, '0'
        stbu    0, 1(7)
        b       3f
2:      cmpwi   9, 0
        beq     4f
3:      addi    0, 9, '0'
        stbu    0, 1(7)
4:      addi    0, 10, '0'
        stbu    0, 1(7)
        addi    6, 6, 1
        cmpwi   6, 4
        li      0, '.'
        blt     5f
        li      0, 0
5:      stbu    0, 1(7)
        blt     1b
        lis     11, srv_tab@ha
        addi    11, 11, srv_tab@l-4
        lis     10, SRV_KEEP@h
        ori     10, 10, SRV_KEEP@l
        li      9, SRV_N
1:      lwzu    8, 4(11)
        clrlwi  6, 8, 30                # kind
        rlwinm  7, 8, 0, 0, 29
        addi    7, 7, -1
        lbz     0, s_on-srv(31)
        cmpwi   0, 0
        bne     2f
        addi    5, 10, -1
        bl      s_copy
        b       7f
2:      cmpwi   6, 0
        beq     3f
        addi    5, 31, s_http-srv-1
        bl      s_copy
3:      addi    5, 31, s_ip-srv-1
        bl      s_copy
        cmpwi   6, 0
        beq     7f
        addi    5, 31, s_k1-srv-1
        cmpwi   6, 1
        beq     4f
        addi    5, 31, s_k2-srv-1
        cmpwi   6, 2
        beq     4f
        addi    5, 31, s_k3-srv-1
4:      bl      s_copy
7:      addi    10, 10, 40
        addic.  9, 9, -1
        bne     1b
        b       s_more                  # host.s, 0 in r0 then
s_back:                                 # the game puts its name in front of these three, which no number can have:
        stw     0, -1028(13)            # forget the addresses found before, name the server directly
        stw     0, -1024(13)
        stw     0, -1020(13)
        lbz     3, s_on-srv(31)
        cmpwi   3, 0
        beq     1f
        addi    0, 31, s_ip-srv
1:      stw     0, -992(13)
        stw     0, -996(13)
        stw     0, -1000(13)
        lis     5, (KEEP2-4)@ha         # what the ranking is signed with and the search enciphered: on an own server words of our own,
        addi    5, 5, (KEEP2-4)@l       # so that a server needs nothing out of the game
        beq     1f
        lis     5, (s_keys2-4)@ha
        addi    5, 5, (s_keys2-4)@l
1:      lis     7, (SIGN-4)@ha
        addi    7, 7, (SIGN-4)@l
        li      6, 8
        bl      s_words
        lis     7, (CIPHER-4)@ha
        addi    7, 7, (CIPHER-4)@l
        li      6, 2
        bl      s_words
        mtlr    12
        blr
s_words: mtctr  6                       # so many words from r5+4 to r7+4
1:      lwzu    0, 4(5)
        stwu    0, 4(7)
        bdnz    1b
        blr
        .balign 4
s_keys2: .ascii "strikers controller mod: ranking", "OWNSRV\0\0"
s_copy: lbzu    0, 1(5)                 # copies a string behind r7, r7 stays before the 0
        stbu    0, 1(7)
        cmpwi   0, 0
        bne     s_copy
        addi    7, 7, -1
        blr

# replaces "bl DWCi_Auth_StartAuthentication": looks up the name of the server. And the Mii keeps the player number of the first
# server it was used with, and the game gives up if another server names another one. The own server gets it with the address:
# http://1.2.3.4/0123ABCD/ac
h_auth: mflr    0
        stwu    1, -0x90(1)
        stw     0, 0x94(1)
        stmw    3, 8(1)
        lis     31, srv@ha
        addi    31, 31, srv@l
        lbz     0, s_on-srv(31)
        cmpwi   0, 0
        lis     3, LEV0@ha
        addi    3, 3, LEV0@l
        lis     4, s_lev@ha
        stw     3, s_lev@l(4)
        li      0, 0
        stb     0, s_ser-srv(31)
        lis     4, cup@ha               # no tournament, nothing done in one
        stwu    0, cup@l(4)
        stw     0, c_word-cup(4)
        lis     4, s_first@ha
        stb     0, s_first@l(4)
        li      0, -1
        stw     0, s_rest-srv(31)
        li      4, 0
        li      3, 0                    # nobody of the last lobby in the list of friends
        bl      mt_set
        lbz     0, s_on-srv(31)
        cmpwi   0, 0
        beq     9f
        addi    5, 31, s_net-srv-1      # four numbers with dots, or a name to look up
        li      8, 0
        li      6, 4
1:      li      7, 0
        li      9, 0
2:      lbzu    4, 1(5)
        addi    0, 4, -'0'
        cmplwi  0, 9
        bgt     3f
        mulli   7, 7, 10
        add     7, 7, 0
        addi    9, 9, 1
        cmpwi   7, 255
        ble     2b
        b       4f
3:      cmpwi   9, 0
        beq     4f
        slwi    8, 8, 8
        or      8, 8, 7
        addic.  6, 6, -1
        beq     3f
        cmpwi   4, '.'
        beq     1b
        b       4f
3:      cmpwi   4, 0
        beq     1f
4:      addi    3, 31, s_net-srv
        far     GETHOST
        li      8, 0                    # not found: 0.0.0.0
        cmpwi   3, 0
        beq     1f
        lwz     4, 12(3)
        lwz     4, 0(4)
        cmpwi   4, 0
        beq     1f
        lwz     8, 0(4)
1:      addi    7, 31, s_rd-srv-1
        li      6, 4
        li      11, 100
        li      12, 10
1:      rotlwi  8, 8, 8
        clrlwi  9, 8, 24
        divwu   0, 9, 11
        stbu    0, 1(7)
        mullw   0, 0, 11
        subf    9, 0, 9
        divwu   0, 9, 12
        stbu    0, 1(7)
        mullw   0, 0, 12
        subf    9, 0, 9
        stbu    9, 1(7)
        addic.  6, 6, -1
        bne     1b
        bl      srv_set
        lwz     3, -1304(13)            # login -> user data -> number
        lwz     3, 28(3)
        lwz     3, 28(3)
        bl      ask
        mr      30, 3
        lis     4, e_ans@ha             # a ticket is below zero
        srwi    0, 3, 31
        stb     0, e_ans@l(4)
        lbz     0, s_ser-srv(31)        # a server that knows it: who else is in the lobby
        cmpwi   0, 0
        beq     1f
        cmpwi   3, 0
        bge     1f
        bl      mates
        cmpwi   3, 0
        beq     1f
        li      4, 0
        bl      mt_set
1:      mr.     4, 30
        addi    7, 31, s_k1-srv
        beq     3f
        li      5, 8
        mtctr   5
1:      rotlwi  4, 4, 4
        clrlwi  5, 4, 28
        cmpwi   5, 10
        addi    5, 5, '0'
        blt     2f
        addi    5, 5, 'A'-'0'-10
2:      stbu    5, 1(7)
        bdnz    1b
        li      0, '/'
        stbu    0, 1(7)
3:      li      0, 'a'
        stb     0, 1(7)
        li      0, 'c'
        stb     0, 2(7)
        li      0, 0
        stb     0, 3(7)
        bl      srv_set
9:      lmw     3, 8(1)
        lwz     0, 0x94(1)
        mtlr    0
        addi    1, 1, 0x90
        lis     12, 0x8049E554@ha
        addi    12, 12, 0x8049E554@l
        mtctr   12
        bctr

# ---- check of the program in memory for own servers (tools\Get-Sum.ps1, NetAdmin.cs): adds up the game's own part, 7 KB a frame, again and
# again. Behind it are the libraries, where disc loaders put their patches. Cheat codes: list of the usual code handler with codes in it
        .set SUM_A, 0x80007400
        .set SUM_E, 0x80382000
sum:    .long   0                       # last whole sum, 0 = none yet
sum_at: .long   SUM_A, 0                # so far
sum_cod: .byte  0                       # 4 codes are there
e_ans:  .byte   0                       # the server has answered the question (h_err)
s_first: .byte  0                       # captain first: 0 fewer points, 1 more points, 2 by chance
        .balign 4
sum_tick: lis   7, sum@ha
        addi    7, 7, sum@l
        lwz     4, sum_at-sum(7)
        lwz     5, sum_at+4-sum(7)
        li      0, 1792
        mtctr   0
        addi    4, 4, -4
1:      lwzu    6, 4(4)
        rotlwi  5, 5, 5
        add     5, 5, 6
        bdnz    1b
        addi    4, 4, 4
        lis     0, SUM_E@h
        ori     0, 0, SUM_E@l
        cmplw   4, 0
        blt     5f
        stw     5, 0(7)
        lis     4, 0x8000
        ori     4, 4, 0x1800-4
        li      0, 0x1800/4-2
        mtctr   0
        lis     8, 0x00D0
        ori     8, 8, 0xC0DE
        li      9, 0
2:      lwzu    6, 4(4)
        cmpw    6, 8
        bne     3f
        lwz     0, 4(4)
        cmpw    0, 8
        bne     3f
        lwz     0, 8(4)                 # first code, F0 = end of the list
        rlwinm. 0, 0, 0, 4, 31
        beq     3f
        li      9, 4
3:      bdnz    2b
        stb     9, sum_cod-sum(7)
        lis     4, SUM_A@h
        ori     4, 4, SUM_A@l
        li      5, 0
5:      stw     4, sum_at-sum(7)
        stw     5, sum_at+4-sum(7)
        blr

# replaces "li r28,0" where the host has the players together for the choice of the captain (message at 520(r1), +9 how many, from +20 on
# 128 bytes each, +4 what they are put in order by, the smallest first). By the rule of the lobby; if they are even, by chance
# The field also holds the points the game shows: so they stay in it, in bits 1-27. Bit 30 = not yet put back (h_sort, gx.s), bit 29 =
# turned round for "more points first", bit 28 and 0 = chance. Exactly as long as before, or else the check sum changes (see gx.s)
h_draft: b      draft_in                # li 28, 0 (gx.s)
        lis     3, srv@ha
        addi    3, 3, srv@l
        lbz     0, s_on-srv(3)
        cmpwi   0, 0
        beqlr
        lbz     0, s_ser-srv(3)
        cmpwi   0, 0
        beqlr
        lis     3, s_first@ha
        lbz     3, s_first@l(3)
        mftb    6
        rlwinm  6, 6, 25, 31, 31
        lbz     7, 529(1)
        cmpwi   7, 0
        beqlr
        mtctr   7
        addi    5, 1, 520+20+4-128
1:      lwzu    8, 128(5)
        clrlslwi 8, 8, 5, 1
        cmpwi   3, 1
        blt     3f
        bgt     2f
        xoris   8, 8, 0x2FFF
        xori    8, 8, 0xFFFE
        b       3f
2:      rlwimi  8, 6, 28, 3, 3
3:      or      8, 8, 6
        oris    8, 8, 0x4000
        stw     8, 0(5)
        xori    6, 6, 1
        bdnz    1b
        blr

# r31 = srv, r3 = number of the player: asks the server for the lobby -> r3 = ticket for the login, which stands for both
# (without an answer, from an older server, the number itself). Question: "SLB1", number, lobby, clock. Answer: FE FD "L1",
# clock, ticket, balance; from v27 on: matches of a series (byte, 0, 0, 0), minutes until the ranking starts again or -1
        .set SOSOCKET,  0x80413AE8
        .set SOCLOSE,   0x80413BBC
        .set SORECV,    0x80414148
        .set SOSENDTO,  0x8041416C
        .set SOPOLL,    0x8041439C
        .set SOATON,    0x804144F8
ask:    mflr    0
        stwu    1, -0x10(1)
        stw     0, 0x14(1)
        stw     3, 8(1)
1:      bl      sum_tick                # the check has to be done once
        lis     3, sum@ha
        lwz     0, sum@l(3)
        cmpwi   0, 0
        beq     1b
        lwz     3, 8(1)
        li      4, '1'
        lwz     5, s_code-srv(31)
        li      6, 5
        bl      talk
        lis     8, s_pkt@ha
        addi    8, 8, s_pkt@l
        cmpwi   3, 16
        blt     8f
        lwz     0, 8(4)
        stw     0, 4(8)
        lwz     0, 12(4)
        lis     5, s_lev@ha
        stw     0, s_lev@l(5)
        cmpwi   3, 24
        blt     8f
        lbz     0, 16(4)
        stb     0, s_ser-srv(31)
        lbz     0, 17(4)
        lis     5, c_kind@ha
        stb     0, c_kind@l(5)
        lbz     0, 18(4)
        lis     5, s_first@ha
        stb     0, s_first@l(5)
        lwz     0, 20(4)
        stw     0, s_rest-srv(31)
        mftbu   0
        stw     0, s_ltb-srv(31)
8:      lwz     3, 4(8)
        lwz     0, 0x14(1)
        mtlr    0
        addi    1, 1, 0x10
        blr
# r3 = ticket or, when logged in, number of the player: who else is in the lobby? "SLB2", ticket, 0, clock -> r3 = answer or 0:
# FE FD "L2", clock, how many, for each the number and the name (10 letters)
mates:  mflr    0
        stwu    1, -0x10(1)
        stw     0, 0x14(1)
        li      4, '2'
        li      5, 0
        li      6, 3
        bl      talk
        cmpwi   3, 12
        li      3, 0
        blt     8f
        mr      3, 4
8:      lwz     0, 0x14(1)
        mtlr    0
        addi    1, 1, 0x10
        blr
# question of kind r4 with the words r3 and r5, r6 tries of 0.4 s -> r3 = length of the answer or 0, r4 = the answer
talk:   mflr    0
        stwu    1, -0x20(1)
        stw     0, 0x24(1)
        stmw    28, 0x10(1)
        mr      29, 6
        bl      t_open
        cmpwi   3, 0
        blt     8f
1:      bl      t_send
        li      3, 0x173                # 0.4 s
        bl      t_get
        cmpwi   3, 0
        bne     2f
        addic.  29, 29, -1
        bne     1b
        li      3, 0
2:      mr      28, 3
        bl      t_close
        mr      3, 28
        b       9f
8:      li      3, 0
9:      lis     4, ANSW@ha
        addi    4, 4, ANSW@l
        lmw     28, 0x10(1)
        lwz     0, 0x24(1)
        mtlr    0
        addi    1, 1, 0x20
        blr
# r3, r4, r5 as for talk: fills in the question, opens the socket -> r3 = socket, < 0 none
t_open: mflr    0
        stwu    1, -0x10(1)
        stw     0, 0x14(1)
        stw     30, 8(1)
        lis     30, s_pkt@ha
        addi    30, 30, s_pkt@l
        lis     0, 0x534C
        ori     0, 0, 0x4200
        or      0, 0, 4
        stw     0, 0(30)
        stw     3, 4(30)
        stw     5, 8(30)
        mftb    0
        stw     0, 12(30)
        lis     5, sum@ha
        addi    5, 5, sum@l
        lis     0, 0x2300               # number of the mod, only ever grows: 35 = 1.0.0, flags: 4 cheat codes
        lbz     4, sum_cod-sum(5)
        rlwimi  0, 4, 16, 8, 15
        stw     0, 16(30)
        lwz     0, 0(5)
        stw     0, 20(30)
        lis     4, 0x0802
        ori     4, 4, 27900
        stw     4, 32(30)
        lis     3, s_ip@ha
        addi    3, 3, s_ip@l
        addi    4, 30, 36
        far     SOATON
        li      3, 2
        li      4, 2
        li      5, 0
        far     SOSOCKET
        stw     3, 40(30)
        lwz     30, 8(1)
        lwz     0, 0x14(1)
        mtlr    0
        addi    1, 1, 0x10
        blr
t_send: mflr    0
        stwu    1, -0x10(1)
        stw     0, 0x14(1)
        lis     4, s_pkt@ha
        addi    4, 4, s_pkt@l
        lwz     3, 40(4)
        li      5, 24
        li      6, 0
        addi    7, 4, 32
        far     SOSENDTO
        lwz     0, 0x14(1)
        mtlr    0
        addi    1, 1, 0x10
        blr
# waits r3 * 65536 ticks for the answer that belongs to the question -> r3 = its length or 0
t_get:  mflr    0
        stwu    1, -0x10(1)
        stw     0, 0x14(1)
        stw     30, 8(1)
        lis     30, s_pkt@ha
        addi    30, 30, s_pkt@l
        slwi    6, 3, 16
        li      0, 1                    # something to read? fd, events, result: 4 bytes each
        stw     0, 44(30)
        addi    3, 30, 40
        li      4, 1
        li      5, 0
        far     SOPOLL
        cmpwi   3, 0
        li      3, 0
        ble     9f
        lwz     3, 40(30)
        lis     4, ANSW@ha
        addi    4, 4, ANSW@l
        li      5, 1024
        li      6, 0
        far     SORECV
        cmpwi   3, 12
        blt     8f
        lis     4, ANSW@ha
        lwzu    5, ANSW@l(4)
        addis   5, 5, 0x0103            # FE FD 'L' and the kind of the question
        lbz     0, 3(30)
        ori     0, 0, 0x4C00
        cmpw    0, 5
        bne     8f
        lwz     5, 4(4)
        lwz     0, 12(30)
        cmpw    0, 5
        beq     9f
8:      li      3, 0
9:      lwz     30, 8(1)
        lwz     0, 0x14(1)
        mtlr    0
        addi    1, 1, 0x10
        blr
t_close: lis    3, s_pkt@ha
        addi    3, 3, s_pkt@l
        lwz     3, 40(3)
        lis     12, SOCLOSE@h
        ori     12, 12, SOCLOSE@l
        mtctr   12
        bctr

# ---- the list of friends shows who else is in the lobby. In the game's memory they are friends like others (12 bytes: 0x1800, number,
# 0), but the saved game never gets them (h_keep)
        .set SAVES,     -9356           # (r13) -> all settings and saved games
        .set SLOT,      -4864           # (r13) number of the saved game, 2832 bytes each: friends +872, names +1640, a byte each +3432
        .set FRIENDS,   -8780           # (r13) -> friend manager, +4 = tell the login library that the list has changed
        .set DELFRIEND, 0x80488D64
mt_own: .space  64                      # friend i is one of ours
        .balign 4
mt_at:  .long   0                       # clock when asked last
mt_run: .byte   0, 0, 0, 0              # question on its way
# r3 = answer of mates, 0 = nobody; r4 = 1 logged in
mt_set: mflr    0
        stwu    1, -0x40(1)
        stw     0, 0x44(1)
        stmw    22, 0x18(1)
        mr      29, 3
        mr      28, 4
        lis     27, mt_own@ha
        addi    27, 27, mt_own@l
        lwz     26, SAVES(13)
        lwz     0, SLOT(13)
        mulli   0, 0, 2832
        add     26, 26, 0
        li      25, 0                   # how many
        cmpwi   29, 0
        beq     1f
        lwz     25, 8(29)
        cmplwi  25, 40
        ble     1f
        li      25, 40
1:      li      24, 0                   # ours that are not there any more
2:      lbzx    0, 27, 24
        cmpwi   0, 0
        beq     5f
        mulli   3, 24, 12
        add     3, 3, 26
        addi    3, 3, 872
        lwz     5, 4(3)
        bl      mt_in
        beq     5f
        li      0, 0
        stbx    0, 27, 24
        mulli   4, 24, 28
        add     4, 4, 26
        sth     0, 1640(4)
        add     4, 26, 24
        stb     0, 3432(4)
        cmpwi   28, 0
        bne     3f
        stw     0, 0(3)
        stw     0, 4(3)
        stw     0, 8(3)
        b       5f
3:      far     DELFRIEND
        bl      mt_news
5:      addi    24, 24, 1
        cmpwi   24, 64
        blt     2b
        li      24, 0                   # new ones
        addi    23, 29, 12
1:      cmpw    24, 25
        bge     9f
        lwz     5, 0(23)
        li      22, -1                  # first free place
        li      6, 0
        addi    7, 26, 872
2:      lwz     0, 0(7)
        rlwinm. 0, 0, 21, 30, 31
        bne     3f
        cmpwi   22, 0
        bge     4f
        mr      22, 6
        b       4f
3:      lwz     0, 4(7)
        cmpw    0, 5
        beq     8f
4:      addi    7, 7, 12
        addi    6, 6, 1
        cmpwi   6, 64
        blt     2b
        cmpwi   22, 0
        blt     9f
        mulli   7, 22, 12
        add     7, 7, 26
        li      0, 0x1800
        stw     0, 872(7)
        stw     5, 876(7)
        li      0, 0
        stw     0, 880(7)
        mulli   7, 22, 28
        add     7, 7, 26
        li      6, 0
3:      addi    8, 23, 4
        lhzx    0, 8, 6
        addi    8, 7, 1640
        sthx    0, 8, 6
        addi    6, 6, 2
        cmpwi   6, 20
        blt     3b
        li      0, 0
        sth     0, 1660(7)
        li      0, 1
        stbx    0, 27, 22
        cmpwi   28, 0
        beq     8f
        bl      mt_news
8:      addi    24, 24, 1
        addi    23, 23, 24
        b       1b
9:      lmw     22, 0x18(1)
        lwz     0, 0x44(1)
        mtlr    0
        addi    1, 1, 0x40
        blr
mt_news: lwz    4, FRIENDS(13)
        cmpwi   4, 0
        beqlr
        li      0, 1
        stb     0, 4(4)
        blr
mt_in:  addi    6, 29, 12-24            # is the number r5 in the answer? cr0 eq: yes
        mtctr   25
        cmpwi   25, 0
        bne     1f
        cmpwi   29, -1
        blr
1:      lwzu    0, 24(6)
        cmpw    0, 5
        beqlr
        bdnz    1b
        blr
# every frame while logged in and not in a match: asks again after 4 seconds
mt_tick: mflr   0
        stwu    1, -0x20(1)
        stw     0, 0x24(1)
        stw     31, 0x1C(1)
        lis     31, mt_at@ha
        addi    31, 31, mt_at@l
        lis     3, srv@ha
        addi    3, 3, srv@l
        lbz     0, s_on-srv(3)
        cmpwi   0, 0
        beq     9f
        lbz     0, s_ser-srv(3)
        cmpwi   0, 0
        beq     9f
        mfmsr   0
        andi.   0, 0, 0x8000
        beq     9f
        lwz     3, MACHINES(13)
        cmpwi   3, 0
        beq     9f
        lwz     0, 0(3)
        cmpwi   0, 1
        bgt     7f
        lwzu    12, NET_SEND-4(3)       # 9256: state of the connection, 2 = logged in
        lwz     12, 24(12)
        mtctr   12
        bctrl
        cmpwi   3, 2
        bne     7f
        lbz     0, mt_run-mt_at(31)
        cmpwi   0, 0
        mftb    4
        lwz     3, 0(31)
        subf    4, 3, 4
        bne     2f
        lis     0, 0x0E80               # 4 s
        lis     3, cup@ha
        addi    3, 3, cup@l
        lbz     3, c_kind-cup(3)
        cmpwi   3, 0
        beq     1f
        lis     0, 0x0570               # in a tournament 1.5 s
1:      cmplw   4, 0
        blt     9f
        lwz     3, SAVES(13)            # number of the player
        lwz     0, SLOT(13)
        mulli   0, 0, 2832
        add     3, 3, 0
        lwz     3, 808+28(3)
        cmpwi   3, 0
        beq     9f
        mftb    0
        stw     0, 0(31)
        li      4, '2'
        li      5, 0
        lis     6, cup@ha
        addi    6, 6, cup@l
        lbz     0, c_kind-cup(6)
        cmpwi   0, 0
        beq     1f
        li      4, '3'                  # how the tournament stands
        lwz     5, c_word-cup(6)
1:      bl      t_open
        cmpwi   3, 0
        blt     9f
        li      0, 1
        stb     0, mt_run-mt_at(31)
        bl      t_send
        b       9f
2:      stw     4, 8(1)
        li      3, 0
        bl      t_get
        cmpwi   3, 12
        blt     3f
        lis     5, ANSW@ha
        addi    5, 5, ANSW@l
        lbz     0, 3(5)
        cmpwi   0, '3'
        bne     1f
        cmpwi   3, C_LEN
        blt     7f
        li      0, 1
        lis     6, c_have@ha
        stb     0, c_have@l(6)
        li      0, 0
        lis     6, c_dead@ha
        stw     0, c_dead@l(6)
        addi    5, 5, -4
        lis     7, (C_ST-4)@ha
        addi    7, 7, (C_ST-4)@l
        li      6, C_LEN/4
        bl      s_words
        b       7f
1:      mr      3, 5
        li      4, 1
        bl      mt_set
        b       7f
3:      lwz     4, 8(1)
        lis     0, 0x0740               # 2 s: lost
        cmplw   4, 0
        blt     9f
7:      lbz     0, mt_run-mt_at(31)
        cmpwi   0, 0
        beq     9f
        li      0, 0
        stb     0, mt_run-mt_at(31)
        bl      t_close
9:      lwz     31, 0x1C(1)
        lwz     0, 0x24(1)
        mtlr    0
        addi    1, 1, 0x20
        blr
# replaces "bl 800FC4A4" where the saved games are copied to be written (r3 = settings, r4 = copy): the copy without ours
h_keep: mflr    0
        stwu    1, -0x10(1)
        stw     0, 0x14(1)
        stw     4, 8(1)
        far     0x800FC4A4
        lwz     4, 8(1)
        lwz     0, SLOT(13)
        mulli   0, 0, 2832
        add     4, 4, 0
        lis     5, (mt_own-1)@ha
        addi    5, 5, (mt_own-1)@l
        addi    6, 4, 872-808
        addi    7, 4, 1640-808
        addi    8, 4, 3432-808
        li      9, 64
1:      lbzu    0, 1(5)
        cmpwi   0, 0
        beq     2f
        li      0, 0
        stw     0, 0(6)
        stw     0, 4(6)
        stw     0, 8(6)
        sth     0, 0(7)
        stb     0, 0(8)
2:      addi    6, 6, 12
        addi    7, 7, 28
        addi    8, 8, 1
        addic.  9, 9, -1
        bne     1b
        lwz     0, 0x14(1)
        mtlr    0
        addi    1, 1, 0x10
        blr

# ---- time until the ranking starts again, in the online menu. Replaces "lis r3,-32686" after the game has put days, hours and minutes
# of its own calendar at 36, 32 and 28(r1)
h_left: lis     3, srv@ha
        addi    3, 3, srv@l
        lbz     0, s_ser-srv(3)
        cmpwi   0, 0
        lwz     4, s_rest-srv(3)
        beq     9f
        cmpwi   4, 0
        blt     9f
        mftbu   0
        lwz     5, s_ltb-srv(3)
        subf    0, 5, 0
        mulli   0, 0, 1207              # 70.7 s
        srwi    0, 0, 10
        subf.   4, 0, 4
        bge     1f
        li      4, 0
1:      li      5, 1440
        divwu   6, 4, 5
        stw     6, 36(1)
        mullw   6, 6, 5
        subf    4, 6, 4
        li      5, 60
        divwu   6, 4, 5
        stw     6, 32(1)
        mullw   6, 6, 5
        subf    4, 6, 4
        stw     4, 28(1)
9:      lis     3, -32686
        blr
# replaces "bl SET_TEXT" for this line: a ranking that never starts again has no time left to show
h_ltxt: lis     5, srv@ha
        addi    5, 5, srv@l
        lbz     0, s_ser-srv(5)
        cmpwi   0, 0
        beq     9f
        lwz     0, s_rest-srv(5)
        cmpwi   0, 0
        bge     9f
        lis     4, s_empty@ha
        addi    4, 4, s_empty@l
9:      lis     12, SET_TEXT@h
        ori     12, 12, SET_TEXT@l
        mtctr   12
        bctr
s_empty: .short ' ', 0

# Player list on an own server: nobody needs a code there. "bl 8025ABF4" asks whether somebody is to be invited; that list has no place to
# add a player. Where only the order of the places depends on it (tools\Build-Menu.ps1) the answer is yes
h_flat: lis     3, s_on@ha
        lbz     3, s_on@l(3)
        cmpwi   3, 0
        bnelr
        lwz     3, SAVES(13)
        lbz     3, 294(3)
        blr
# replaces "bl 8023EE38" that writes the line with the own code (r26 = the page, its text +1428)
h_code: stwu    1, -0x10(1)
        mflr    0
        stw     0, 0x14(1)
        far     0x8023EE38
        lis     4, s_on@ha
        lbz     4, s_on@l(4)
        cmpwi   4, 0
        beq     1f
        li      0, 0
        lwz     4, 1428(26)
        stb     0, 142(4)
1:      lwz     0, 0x14(1)
        mtlr    0
        addi    1, 1, 0x10
        blr
# every frame: reads the file when the main menu is there, writes it when a player has changed the buttons and left the page
set_tick: mflr  0
        stwu    1, -0x20(1)
        stw     0, 0x24(1)
        stw     31, 0x1C(1)
        lis     31, srv@ha
        addi    31, 31, srv@l
        bl      loc_tick
        lbz     0, s_got-srv(31)
        cmpwi   0, 0
        bne     1f
        lis     3, FE_SCREENS@ha
        addi    3, 3, FE_SCREENS@l
        bl      top
        cmpwi   3, S_MAIN
        bne     9f
        bl      srv_load
        bl      srv_set
        b       9f
1:      lis     5, state@ha
        addi    5, 5, state@l
        lwz     6, preset-state(5)
        lwz     7, face-state(5)
        lwz     8, s_set-srv(31)
        lwz     9, s_set+4-srv(31)
        cmpw    6, 8
        bne     2f
        cmpw    7, 9
        beq     9f
2:      lbz     0, s_ovl-srv(31)
        cmpwi   0, 0
        bne     9f
        lis     3, IG_SCREENS@ha
        addi    3, 3, IG_SCREENS@l
        bl      top
        cmpwi   3, S_CTRLMAP
        beq     9f
        stw     6, s_set-srv(31)
        stw     7, s_set+4-srv(31)
        bl      srv_save
9:      lwz     31, 0x1C(1)
        lwz     0, 0x24(1)
        mtlr    0
        addi    1, 1, 0x20
        blr

# r31 = srv. Texts of the online part (src\loc.txt): on an own server ours in place of the game's. [r13-4952] = file (+12 how many), table
# (number, place in letters; in order of the numbers), letters. Only the places in the table are changed, and changed back in the main menu
loc_tick: mflr  0
        stwu    1, -0x20(1)
        stw     0, 0x24(1)
        lis     3, FE_SCREENS@ha
        addi    3, 3, FE_SCREENS@l
        bl      top
        li      0, 1
        cmpwi   3, S_MII
        beq     1f
        cmpwi   3, S_MAIN
        bne     2f
        li      0, 0
1:      stb     0, s_loc-srv(31)
2:      lbz     8, s_loc-srv(31)
        lbz     0, s_on-srv(31)
        and     8, 8, 0
        lwz     9, -4952(13)
        cmpwi   9, 0
        beq     9f
        lwz     12, 0(9)
        lwz     10, 4(9)
        lwz     11, 8(9)
        cmpwi   12, 0
        beq     9f
        cmpwi   10, 0
        beq     9f
        lwz     12, 12(12)
        lwz     0, l_ent-srv(31)
        cmpw    0, 10
        bne     3f
        lbz     0, l_want-srv(31)
        cmpw    0, 8
        bne     3f
        lwz     5, l_at-srv(31)
        cmpwi   5, 0
        beq     9f
        lwz     0, 0(5)
        lwz     5, l_val-srv(31)
        cmpw    0, 5
        beq     9f
3:      stw     10, l_ent-srv(31)
        stb     8, l_want-srv(31)
        li      0, 0
        stw     0, l_at-srv(31)
        bl      setlang
        slwi    5, 5, 2
        lis     6, loc_txt@ha
        addi    6, 6, loc_txt@l
        lwzx    6, 6, 5
        addi    6, 6, -1
        lis     7, LOC_BUF@ha
        addi    7, 7, LOC_BUF@l
        lis     3, (loc_tab-4)@ha
        addi    3, 3, (loc_tab-4)@l
        stw     7, 8(1)
4:      lwzu    4, 4(3)
        cmpwi   4, 0
        beq     9f
        mr      9, 7                    # our text in the letters of the game
5:      lbzu    0, 1(6)
        sth     0, 0(7)
        addi    7, 7, 2
        cmpwi   0, 0
        bne     5b
6:      cmpwi   12, 0
        beq     9f
        lwz     0, 0(10)
        cmplw   0, 4
        bge     7f
        addi    10, 10, 8
        addi    12, 12, -1
        b       6b
7:      bne     4b
        lwz     5, 4(10)                # now: ours or the game's?
        slwi    0, 5, 1
        add     0, 0, 11
        lwz     4, 8(1)
        subf    0, 4, 0
        cmplwi  0, LOC_LEN
        lis     4, (LOC_ORG-loc_tab)@ha
        addi    4, 4, (LOC_ORG-loc_tab)@l
        add     4, 4, 3
        cmpwi   7, 8, 0
        blt     1f
        beq     7, 2f                   # the game's and to stay so
        stw     5, 0(4)
1:      subf    5, 11, 9
        srwi    5, 5, 1
        bne     7, 2f
        lwz     5, 0(4)
2:      stw     5, 4(10)
        lwz     0, l_at-srv(31)
        cmpwi   0, 0
        bne     4b
        addi    0, 10, 4
        stw     0, l_at-srv(31)
        stw     5, l_val-srv(31)
        b       4b
9:      lwz     0, 0x24(1)
        mtlr    0
        addi    1, 1, 0x20
        blr

# In place of the look-up of the text for a window with an error number (801C6ED0): on an own server the numbers of the server get their
# own words (src\errors.txt). [r13-6880] = number, r3 = the text
h_err:  mflr    0
        stwu    1, -0x20(1)
        stw     0, 0x24(1)
        far     0x801C9E58
        lis     5, s_on@ha
        lbz     0, s_on@l(5)
        cmpwi   0, 0
        beq     9f
        lwz     6, -6880(13)
        srawi   0, 6, 31
        xor     6, 6, 0
        subf    6, 0, 6
        lis     7, (err_tab-4)@ha
        addi    7, 7, (err_tab-4)@l
        lis     5, e_ans@ha
        lbz     0, e_ans@l(5)
        cmpwi   0, 0
        bne     1f
        cmpwi   6, 20123                # too old? No, the server has not answered the question
        bne     1f
        li      6, 20128
1:
        li      8, 0
1:      lwzu    0, 4(7)
        cmpwi   0, 0
        beq     9f
        cmpw    0, 6
        beq     2f
        addi    8, 8, 1
        b       1b
2:      bl      setlang
        slwi    5, 5, 2
        lis     6, err_txt@ha
        addi    6, 6, err_txt@l
        lwzx    6, 6, 5
        addi    6, 6, -1
3:      cmpwi   8, 0
        beq     5f
4:      lbzu    0, 1(6)
        cmpwi   0, 0
        bne     4b
        addi    8, 8, -1
        b       3b
5:      lis     3, ERR_BUF@ha
        addi    3, 3, ERR_BUF@l
        addi    7, 3, -2
6:      lbzu    0, 1(6)
        sthu    0, 2(7)
        cmpwi   0, 0
        bne     6b
9:      lwz     0, 0x24(1)
        mtlr    0
        addi    1, 1, 0x20
        blr

# r31 = srv: keeps
srv_load: mflr  0
        stwu    1, -0x10(1)
        stw     0, 0x14(1)
        li      0, 1
        stb     0, s_got-srv(31)
        lis     11, srv_tab@ha
        addi    11, 11, srv_tab@l-4
        lis     10, SRV_KEEP@h
        ori     10, 10, SRV_KEEP@l
        li      9, SRV_N
1:      lwzu    5, 4(11)
        rlwinm  5, 5, 0, 0, 29
        addi    5, 5, -1
        addi    7, 10, -1
        bl      s_copy
        addi    10, 10, 40
        addic.  9, 9, -1
        bne     1b
        lis     7, (KEEP2-4)@ha
        addi    7, 7, (KEEP2-4)@l
        lis     5, (SIGN-4)@ha
        addi    5, 5, (SIGN-4)@l
        li      6, 8
        bl      s_words
        lis     5, (CIPHER-4)@ha
        addi    5, 5, (CIPHER-4)@l
        li      6, 2
        bl      s_words
        li      5, 1
        bl      srv_open
        bne     9f
        lis     4, SRV_BUF@ha
        addi    4, 4, SRV_BUF@l
        lis     0, 0
        stw     0, 0(4)
        bl      srv_io
        far     0x8040B4B0              # NANDRead
        stw     3, 8(1)
        bl      srv_shut
        lwz     3, 8(1)
        cmpwi   3, 32
        blt     9f
        lis     4, SRV_BUF@ha
        addi    4, 4, SRV_BUF@l
        lwz     0, 0(4)
        lwz     5, 0(31)
        subf.   8, 0, 5                 # 0 this version, 1 to 3 the ones before
        beq     5f
        cmplwi  8, 3
        bgt     9f
        stw     8, 8(1)
        cmpwi   8, 1
        bne     4f
        cmpwi   3, 64
        blt     4f
        addi    5, 31, s_net-srv-1      # v24 to v26: name of the server on the internet into the list
        addi    6, 4, 28-1
        li      0, S_NAME-1
        bl      s_good
        lwz     0, 60(4)
        stw     0, s_code-srv(31)
        bl      s_push
        lis     4, SRV_BUF@ha
        addi    4, 4, SRV_BUF@l
        lwz     8, 8(1)
        lbz     0, 4(4)                 # kind: was that the chosen one?
        cmpwi   0, 2
        beq     3f
4:      addi    6, 4, 5-1               # address in twelve digits
        addi    5, 31, s_net-srv-1
        li      7, 4
s_num:  lbzu    9, 1(6)
        lbzu    10, 1(6)
        lbzu    11, 1(6)
        cmpwi   9, 0
        beq     2f
        addi    0, 9, '0'
        stbu    0, 1(5)
        b       1f
2:      cmpwi   10, 0
        beq     2f
1:      addi    0, 10, '0'
        stbu    0, 1(5)
2:      addi    0, 11, '0'
        stbu    0, 1(5)
        li      0, '.'
        addic.  7, 7, -1
        beq     1f
        stbu    0, 1(5)
        b       s_num
1:      li      0, 0
2:      stbu    0, 1(5)                 # zeros behind it
        addi    7, 31, s_net+S_NAME-1-srv
        cmplw   5, 7
        blt     2b
        cmpwi   8, 1
        bne     3f
        lbz     0, 4(4)
        cmpwi   0, 1
        bne     3f
        bl      s_push
        lis     4, SRV_BUF@ha
        addi    4, 4, SRV_BUF@l
        lwz     8, 8(1)
3:      lbz     0, 4(4)
        addi    7, 4, 20
        cmpwi   0, 0
        beq     6f
        li      0, 1
        b       6f
5:      addi    6, 4, s_net-srv-1       # this version
        addi    5, 31, s_net-srv-1
        li      0, S_NAME-1
        bl      s_good
        addi    6, 4, s_code-srv-1
        addi    5, 31, s_code-srv-1
        li      0, 4
        bl      s_good
        li      9, 0
1:      mulli   7, 9, S_REC
        add     6, 4, 7
        addi    6, 6, s_rec-srv-1
        add     5, 31, 7
        addi    5, 5, s_rec-srv-1
        li      0, S_NAME-1
        bl      s_good
        mulli   7, 9, S_REC
        add     6, 4, 7
        addi    6, 6, s_rec+S_NAME-srv-1
        add     5, 31, 7
        addi    5, 5, s_rec+S_NAME-srv-1
        li      0, 4
        bl      s_good
        addi    9, 9, 1
        cmpwi   9, S_RECS
        blt     1b
        lbz     0, s_on-srv(4)
        addi    7, 4, s_set-srv
6:      cmpwi   0, 0
        beq     1f
        lbz     0, s_net-srv(31)        # nothing without an address
        cmpwi   0, 0
        beq     1f
        li      0, 1
1:      stb     0, s_on-srv(31)
        cmpwi   8, 3
        beq     9f
        lwz     5, 0(7)                 # layouts 0..3, pictures 0..2
        lwz     6, 4(7)
        andis.  0, 5, 0xFCFC
        bne     9f
        andi.   0, 5, 0xFCFC
        bne     9f
        andis.  0, 6, 0xFCFC
        bne     9f
        andi.   0, 6, 0xFCFC
        bne     9f
        srwi    0, 6, 1                 # 3 has both bits
        and     0, 0, 6
        andis.  7, 0, 0x0101
        bne     9f
        andi.   7, 0, 0x0101
        bne     9f
        stw     5, s_set-srv(31)
        stw     6, s_set+4-srv(31)
        lis     7, state@ha
        addi    7, 7, state@l
        stw     5, preset-state(7)
        stw     6, face-state(7)
9:      lwz     0, 0x14(1)
        mtlr    0
        addi    1, 1, 0x10
        blr
# copies behind r6 to behind r5, at most r0 letters, up to the first that can not be in a name; zeros after it. Keeps r4, r8, r9, r10
s_good: mtctr   0
1:      lbzu    11, 1(6)
        addi    7, 11, -'-'
        cmplwi  7, 'Z'-'-'
        ble     3f
2:      li      11, 0
        stbu    11, 1(5)
        bdnz    2b
        blr
3:      stbu    11, 1(5)
        bdnz    1b
        blr

srv_save: mflr  0
        stwu    1, -0x10(1)
        stw     0, 0x14(1)
        li      0, 0
        stb     0, s_new-srv(31)
        lis     4, SRV_BUF@ha
        addi    4, 4, SRV_BUF@l
        li      6, S_LEN-4
1:      lwzx    0, 31, 6
        stwx    0, 4, 6
        addic.  6, 6, -4
        bge     1b
        addi    3, 31, s_name-srv       # already there: says so, no matter
        li      4, 0x3C
        li      5, 0
        far     0x8040B090              # NANDCreate
        li      5, 2
        bl      srv_open
        bne     9f
        bl      srv_io
        far     0x8040B590              # NANDWrite
        bl      srv_shut
9:      lwz     0, 0x14(1)
        mtlr    0
        addi    1, 1, 0x10
        blr
srv_open: mflr  0                       # r5 = 1 read, 2 write -> cr0 eq: open
        stw     0, 0x0C(1)
        addi    3, 31, s_name-srv
        lis     4, SRV_FD@ha
        addi    4, 4, SRV_FD@l
        far     0x8040C090              # NANDOpen
        lwz     0, 0x0C(1)
        mtlr    0
        cmpwi   3, 0
        blr
srv_io: lis     3, SRV_FD@ha
        addi    3, 3, SRV_FD@l
        lis     4, SRV_BUF@ha
        addi    4, 4, SRV_BUF@l
        li      5, S_LEN
        blr
srv_shut: mflr  0
        stw     0, 0x0C(1)
        lis     3, SRV_FD@ha
        addi    3, 3, SRV_FD@l
        far     0x8040C310              # NANDClose
        lwz     0, 0x0C(1)
        mtlr    0
        blr
        .balign 4
