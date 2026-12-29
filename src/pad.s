# Called by the WPADRead hook in place of fill_record: moves the sticks so that their rest position reads as 128.
# r3 = record, r4 = INBUFH, r5 = INBUFL, r6 = port. The first plausible reading of a port is taken as its centre.
        .text
calib:  lis     7, centre@ha
        addi    7, 7, centre@l
        lis     9, GCF@h                # tell the menu code (src\menu.s, gcf) that this is a GameCube pad
        ori     9, 9, GCF@l
        li      0, 1
        stbx    0, 9, 6
        slwi    6, 6, 2
        add     6, 6, 7
        slwi    7, 4, 16                # stick X, stick Y, C-stick X, C-stick Y
        rlwimi  7, 5, 16, 16, 31
        lwz     8, 0(6)
        cmpwi   8, 0
        bne     3f
        lis     8, 0x8080               # not known yet: no correction
        ori     8, 8, 0x8080
        mr      10, 7
        li      0, 4
        mtctr   0
1:      rotlwi  10, 10, 8
        clrlwi  9, 10, 24
        addi    9, 9, -0x68             # rest positions are within 24 steps of 128
        cmplwi  9, 0x30
        bgt     3f
        bdnz    1b
        mr      8, 7
        stw     8, 0(6)
3:      li      0, 4
        mtctr   0
4:      rotlwi  7, 7, 8
        rotlwi  8, 8, 8
        clrlwi  9, 7, 24
        clrlwi  11, 8, 24
        subf    9, 11, 9
        addi    9, 9, 128
        cmpwi   9, 0
        bge     5f
        li      9, 0
5:      cmpwi   9, 255
        ble     6f
        li      9, 255
6:      rlwimi  7, 9, 0, 24, 31
        bdnz    4b
        rlwimi  4, 7, 16, 16, 31
        rlwimi  5, 7, 16, 0, 15
        b       FILL_RECORD
        .balign 16
centre: .long   0, 0, 0, 0

# Readings that survive short faults. The game takes a controller for gone after one single bad answer and stops the match; the console's own
# pad library lets such answers pass, and some controllers give them all the time. So the hooks of the base patch get their readings from here
# instead of from the SI registers (Build-Patched.ps1): the last good one for a quarter of a second, then sticks and buttons at rest, and only
# after a second and a half without any good answer nothing (error bit), which the game shows as a controller that is gone.
# ref_probe and ref_frame stand in front of gc_probe (r3 = channel, r4 = target) and gc_frame (r3 = input manager), all volatile registers are saved
        .section .text2, "ax"
        .ifdef FORGET                   # test build: gone at the first bad answer, as in 1.0.0
        .set HOLD, 0
        .set GONE, 0
        .else
        .set HOLD, 0x00E8               # upper halves of a time in units of 1/60750000 s
        .set GONE, 0x056E
        .endif
ref_probe: cmplwi 3, 3
        bgt     1f
        mflr    12
        mr      11, 3
        bl      refresh
        mtlr    12
1:      b       GC_PROBE
ref_frame: mflr 12
        li      11, 3
1:      bl      refresh
        addic.  11, 11, -1
        bge     1b
        mtlr    12
        b       GC_FRAME

refresh: lis    9, motor@ha             # r11 = port. The motor first: it goes out with the next question to the pad
        addi    9, 9, motor@l
        lbzx    8, 9, 11
        lbz     7, rum_off-motor(9)
        srw     7, 7, 11
        andc    8, 8, 7
        clrlwi  8, 8, 31
        oris    8, 8, 0x0040
        ori     8, 8, 0x0300
        mulli   5, 11, 12
        addis   6, 5, 0xCD00
        stw     8, 0x6400(6)
        .ifdef  FAULTS
        add     7, 9, 11                # last byte that went out to this port, for tests
        stb     8, 4(7)
        .endif
        lwz     7, 0x6404(6)            # always both, the first one locks the buffer
        lwz     8, 0x6408(6)
        lis     9, good@ha
        addi    9, 9, good@l
        add     9, 9, 5
        slwi    6, 11, 2
        mftb    10
        .ifdef  FAULTS                  # test build: bad answers in a pattern, see Build-Patched.ps1
        lis     5, fault@ha
        lwz     5, fault@l(5)
        and.    5, 5, 10
        bne     1f
        lis     7, 0x8000
1:
        .endif
        ori     10, 10, 1
        rlwinm. 0, 7, 0, 16, 0          # error, or no data
        ble     2f
        stw     7, 0(9)
        stw     8, 4(9)
        stw     10, 8(9)
        lis     5, NOREP@ha             # the port has answered: do not look for a new controller there
        addi    5, 5, NOREP@l
        li      0, 0
        stwx    0, 5, 6
        blr
2:      lwz     5, 8(9)
        cmpwi   5, 0
        beqlr
        subf    5, 5, 10
        srwi    5, 5, 16
        cmplwi  5, HOLD
        bltlr
        lis     7, centre@ha
        addi    7, 7, centre@l
        cmplwi  5, GONE
        bge     4f
        lwzx    8, 7, 6                 # at rest
        cmpwi   8, 0
        bne     3f
        lis     8, 0x8080
        ori     8, 8, 0x8080
3:      srwi    5, 8, 16
        oris    5, 5, 0x0080
        stw     5, 0(9)
        slwi    5, 8, 16
        stw     5, 4(9)
        blr
4:      li      0, 0                    # gone. The next one there gets its own centre
        stw     0, 8(9)
        stwx    0, 7, 6
        lis     0, 0x8000
        stw     0, 0(9)
        blr
        .balign 16
        .globl  good
good:   .long   0x80000000, 0, 0,  0x80000000, 0, 0,  0x80000000, 0, 0,  0x80000000, 0, 0      # per port: INBUFH, INBUFL, time
        .ifdef  FAULTS
        .globl  fault
fault:  .long   0xFFFFFFFF
        .endif
        .balign 4
# on WPADControlMotor(channel, 1 on / 0 off): for a GameCube pad it is kept for "refresh", and a Wii Remote lying there stays still
        .set KIND, GCF+4                # menu.s: 2 = GameCube pad
h_motor: cmplwi 3, 3
        bgt     1f
        lis     5, KIND@ha
        addi    5, 5, KIND@l
        lbzx    0, 5, 3
        cmpwi   0, 2
        lis     5, motor@ha
        addi    5, 5, motor@l
        bne     2f
        stbx    4, 5, 3
        li      4, 0
2:      lbz     0, rum_off-motor(5)     # switched off for this player
        srw     0, 0, 3
        andi.   0, 0, 1
        beq     1f
        li      4, 0
1:      stwu    1, -0x10(1)             # the instruction replaced
        b       MOTOR+4
        .globl  motor
motor:  .byte   0, 0, 0, 0
        .ifdef  FAULTS
sent:   .long   0
        .endif
        .org    0x1D0
rum_off: .byte  0, 0, 0, 0              # fixed address, written by gx.s: a bit for each player
