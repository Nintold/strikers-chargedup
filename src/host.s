# Web requests to an own server that was entered by name: router filters refuse calls that name only the address of the server
# ("fixed IP address not allowed"). So the line "Host" gets the name; the server still needs the address the player reaches it by and
# finds it in a line of its own. Stands behind everything else: the hooks in the game's own part, and with them its check sum, stay.
s_hlen: .long   0                       # length of what goes into the line, 0 = as in the original
s_xs:   .asciz  "\r\nX-Server: "
s_host: .space  32+12+16                # "strikers.example.org\r\nX-Server: 203.0.113.7"
        .balign 4
# end of srv_set, r31 = srv, r12 is kept
s_more: addi    5, 31, s_net-srv-1
        lis     7, (s_host-1)@ha
        addi    7, 7, (s_host-1)@l
        li      4, 0                    # letters in it: a name
1:      lbzu    3, 1(5)
        ori     6, 3, 0x20
        addi    0, 6, -'a'
        cmplwi  0, 25
        bgt     2f
        mr      3, 6
        li      4, 1
2:      stbu    3, 1(7)
        cmpwi   3, 0
        bne     1b
        addi    7, 7, -1
        cmpwi   4, 0
        beq     3f
        lis     5, (s_xs-1)@ha
        addi    5, 5, (s_xs-1)@l
        bl      s_copy
        addi    5, 31, s_ip-srv-1
        bl      s_copy
        lis     4, (s_host-1)@ha
        addi    4, 4, (s_host-1)@l
        subf    4, 4, 7
3:      lis     5, s_hlen@ha
        stw     4, s_hlen@l(5)
        li      0, 0
        b       s_back
# in place of "mr r8,r23" (8041B1EC, login and messages): r7 = the host in the address, r8 = its length
h_host: mr      8, 23
        lis     9, s_on@ha
        lbz     0, s_on@l(9)
        cmpwi   0, 0
        beqlr
        lis     9, s_hlen@ha
        lwz     0, s_hlen@l(9)
        cmpwi   0, 0
        beqlr
        mr      8, 0
        lis     7, s_host@ha
        addi    7, 7, s_host@l
        blr
# in place of "lwz r5,24(r31)" (804C1C98, ranking): r5 = the host, ends with 0
h_host2: lwz    5, 24(31)
        lis     9, s_on@ha
        lbz     0, s_on@l(9)
        cmpwi   0, 0
        beqlr
        lis     9, s_hlen@ha
        lwz     0, s_hlen@l(9)
        cmpwi   0, 0
        beqlr
        lis     5, s_host@ha
        addi    5, 5, s_host@l
        blr
# in place of "addi r5,r22,-27036" (8049F120): the login adds a second line "Host" of its own. r3 is kept
h_host3: addi   5, 22, -27036
        lis     9, s_on@ha
        lbz     0, s_on@l(9)
        cmpwi   0, 0
        beqlr
        lis     9, s_hlen@ha
        lwz     0, s_hlen@l(9)
        cmpwi   0, 0
        beqlr
        lis     5, s_net@ha
        addi    5, 5, s_net@l
        blr
