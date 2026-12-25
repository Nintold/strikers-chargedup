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
