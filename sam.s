; sam: the structure's assembly on the machine itself. Each register is 4 words, 16 bands to a word, a band's pair in
; 4 bits, the lowest band first; its side a byte (1: below home). Two bands at a time, every operation is read from the
; tables sart.b walked at the start (MA adding, MK taking, OB the order); nothing here adds or compares the values as
; numbers of the machine.
; Called by the program sa makes, with r6 = k, r7 = i, r2 = j (register numbers), r1 = 1 when j's side is turned over:
;   M_add     k := i + j (or i - j)          M_move    k := i
;   M_cmp     r0 := 0 if i comes before j, 1 the same, 2 after
;   M_same    r0 := 1 if i and j are the same               M_home   r0 := 1 if i is at home
;   M_load    k := the cell j names                         M_store  the cell j names := i's lowest 8 bands
;   M_side    k: home has no side                           M_times  k := i * j
; r4 and r5 are never touched.

M_add:
        LOAD8 r8 - - 1 V_B_SR
        LOAD8 r12 - - 1 V_B_SS
        LOAD1 r13 r12 r7 1 0            ; i's side
        LOAD1 r14 r12 r2 1 0            ; j's side
        XOR r14 r1
        COPY r9 r2
        SHLI r9 5
        ADD r9 r8                       ; j's words
        COPY r10 r7
        SHLI r10 5
        ADD r10 r8                      ; i's words
        COPY r11 r6
        SHLI r11 5
        ADD r11 r8                      ; k's words
        ; j at home has no side
        LOAD8 r0 r9 - 1 0
        LOAD8 r3 r9 - 1 8
        OR r0 r3
        LOAD8 r3 r9 - 1 16
        OR r0 r3
        LOAD8 r3 r9 - 1 24
        OR r0 r3
        CMPI r0 0
        JNE Ma_j
        SET r14 0
Ma_j:
        CMP r13 r14
        JNE Ma_diff
        ; the same side: added, on that side
        LOAD8 r12 - - 1 V_B_MA
        CALL M_run
        JMP M_sidek
Ma_diff:
        ; sides that differ: the smaller taken from the larger, on the larger's side
        CALL M_mcmp
        CMPI r0 0
        JNE Ma_take
        COPY r0 r10
        COPY r10 r9
        COPY r9 r0
        COPY r13 r14
Ma_take:
        LOAD8 r12 - - 1 V_B_MK
        CALL M_run
        JMP M_sidek

; k's side := r13, unless k is at home
M_sidek:
        LOAD8 r8 - - 1 V_B_SR
        COPY r11 r6
        SHLI r11 5
        ADD r11 r8
        LOAD8 r0 r11 - 1 0
        LOAD8 r3 r11 - 1 8
        OR r0 r3
        LOAD8 r3 r11 - 1 16
        OR r0 r3
        LOAD8 r3 r11 - 1 24
        OR r0 r3
        CMPI r0 0
        JNE Ms_set
        SET r13 0
Ms_set:
        LOAD8 r12 - - 1 V_B_SS
        STORE1 r12 r6 1 0 r13
        RET
M_side:
        LOAD8 r12 - - 1 V_B_SS
        LOAD1 r13 r12 r6 1 0
        JMP M_sidek

; the words at r10 and r9, two bands at a time through the table at r12 (MA or MK), into the words at r11; what passes
; on (a lap, or what is owed) carried to the next two bands. r10, r9, r11, r6, r13 kept.
M_run:
        SET r3 0                        ; carried
        SET r7 0                        ; the word's place
Mr_w:
        LOAD8 r15 r10 r7 1 0
        LOAD8 r8 r9 r7 1 0
        SET r2 0                        ; the word made
        SET r1 0                        ; where in it
Mr_b:
        COPY r0 r15
        OR r0 r8
        OR r0 r3
        CMPI r0 0
        JE Mr_wd
        CMPI r1 64
        JE Mr_wd
        COPY r0 r3
        SHLI r0 8
        COPY r14 r15
        ANDI r14 255
        OR r0 r14
        SHLI r0 8
        COPY r14 r8
        ANDI r14 255
        OR r0 r14
        LOAD2 r0 r12 r0 2 0
        COPY r3 r0
        SHRI r3 8
        ANDI r0 255
        SHL r0
        OR r2 r0
        SHRI r15 8
        SHRI r8 8
        ADDI r1 8
        JMP Mr_b
Mr_wd:
        STORE8 r11 r7 1 0 r2
        ADDI r7 8
        CMPI r7 32
        JB Mr_w
        RET

; r0 := the order of the values at r10 and r9 (without their sides): 0 before, 1 the same, 2 after. r9 .. r11, r6,
; r13, r14 kept.
M_mcmp:
        SET r7 24
Mc_w:
        LOAD8 r2 r10 r7 1 0
        LOAD8 r3 r9 r7 1 0
        CMP r2 r3
        JNE Mc_d
        CMPI r7 0
        JE Mc_same
        SUBI r7 8
        JMP Mc_w
Mc_same:
        SET r0 1
        RET
Mc_d:
        LOAD8 r12 - - 1 V_B_OB
        SET r1 56
Mc_b:
        COPY r0 r2
        SHR r0
        ANDI r0 255
        COPY r8 r3
        SHR r8
        ANDI r8 255
        CMP r0 r8
        JNE Mc_o
        SUBI r1 8
        JMP Mc_b
Mc_o:
        LOAD1 r0 r12 r0 1 0
        LOAD1 r8 r12 r8 1 0
        CMP r0 r8
        JB Mc_before
        SET r0 2
        RET
Mc_before:
        SET r0 0
        RET

M_cmp:
        LOAD8 r8 - - 1 V_B_SR
        LOAD8 r12 - - 1 V_B_SS
        LOAD1 r13 r12 r7 1 0
        LOAD1 r14 r12 r2 1 0
        COPY r10 r7
        SHLI r10 5
        ADD r10 r8
        COPY r9 r2
        SHLI r9 5
        ADD r9 r8
        CMP r13 r14
        JE Mq_same
        CMPI r13 1
        JE Mq_before
        SET r0 2
        RET
Mq_before:
        SET r0 0
        RET
Mq_same:
        CALL M_mcmp
        CMPI r13 1
        JNE Mq_r
        ; below home, the larger stands before
        SET r1 2
        SUB r1 r0
        COPY r0 r1
Mq_r:
        RET

M_same:
        LOAD8 r8 - - 1 V_B_SS
        LOAD1 r13 r8 r7 1 0
        LOAD1 r14 r8 r2 1 0
        SET r0 0
        CMP r13 r14
        JNE Mm_r
        LOAD8 r8 - - 1 V_B_SR
        COPY r10 r7
        SHLI r10 5
        ADD r10 r8
        COPY r9 r2
        SHLI r9 5
        ADD r9 r8
        LOAD8 r13 r10 - 1 0
        LOAD8 r14 r9 - 1 0
        CMP r13 r14
        JNE Mm_r
        LOAD8 r13 r10 - 1 8
        LOAD8 r14 r9 - 1 8
        CMP r13 r14
        JNE Mm_r
        LOAD8 r13 r10 - 1 16
        LOAD8 r14 r9 - 1 16
        CMP r13 r14
        JNE Mm_r
        LOAD8 r13 r10 - 1 24
        LOAD8 r14 r9 - 1 24
        CMP r13 r14
        JNE Mm_r
        SET r0 1
Mm_r:
        RET

M_home:
        LOAD8 r8 - - 1 V_B_SR
        COPY r10 r7
        SHLI r10 5
        ADD r10 r8
        LOAD8 r0 r10 - 1 0
        LOAD8 r3 r10 - 1 8
        OR r0 r3
        LOAD8 r3 r10 - 1 16
        OR r0 r3
        LOAD8 r3 r10 - 1 24
        OR r0 r3
        CMPI r0 0
        JE Mh_yes
        SET r0 0
        RET
Mh_yes:
        SET r0 1
        RET

M_move:
        LOAD8 r8 - - 1 V_B_SR
        COPY r10 r7
        SHLI r10 5
        ADD r10 r8
        COPY r11 r6
        SHLI r11 5
        ADD r11 r8
        LOAD8 r0 r10 - 1 0
        STORE8 r11 - 1 0 r0
        LOAD8 r0 r10 - 1 8
        STORE8 r11 - 1 8 r0
        LOAD8 r0 r10 - 1 16
        STORE8 r11 - 1 16 r0
        LOAD8 r0 r10 - 1 24
        STORE8 r11 - 1 24 r0
        LOAD8 r8 - - 1 V_B_SS
        LOAD1 r0 r8 r7 1 0
        STORE1 r8 r6 1 0 r0
        RET

; r0 := the cell register r2 names: its bands, two at a time, as the steps they stand from home (OB), from the top.
; A value past the cells: the end. r6, r7 kept.
M_addr:
        LOAD8 r8 - - 1 V_B_SR
        COPY r9 r2
        SHLI r9 5
        ADD r9 r8
        LOAD8 r3 r9 - 1 8
        LOAD8 r0 r9 - 1 16
        OR r3 r0
        LOAD8 r0 r9 - 1 24
        OR r3 r0
        CMPI r3 0
        JNE Md_past
        LOAD8 r3 r9 - 1 0
        LOAD8 r12 - - 1 V_B_OB
        SET r0 0
        SET r1 56
        SET r14 144
Md_b:
        COPY r8 r3
        SHR r8
        ANDI r8 255
        LOAD1 r8 r12 r8 1 0
        MUL r0 r14
        ADD r0 r8
        CMPI r1 0
        JE Md_c
        SUBI r1 8
        JMP Md_b
Md_c:
        LOAD8 r8 - - 1 V_sa_cells
        CMP r0 r8
        JAE Md_past
        RET
Md_past:
        SET r7 2
        SET r6 M_tpast
        SET r2 26
        SET r0 1
        SYS
        SET r7 1
        SET r0 231
        SYS

M_load:
        CALL M_addr
        LOAD8 r8 - - 1 V_B_MEM
        LOAD4 r3 r8 r0 4 0
        LOAD8 r8 - - 1 V_B_SR
        COPY r11 r6
        SHLI r11 5
        ADD r11 r8
        STORE8 r11 - 1 0 r3
        SET r3 0
        STORE8 r11 - 1 8 r3
        STORE8 r11 - 1 16 r3
        STORE8 r11 - 1 24 r3
        LOAD8 r8 - - 1 V_B_SS
        STORE1 r8 r6 1 0 r3
        RET

M_store:
        CALL M_addr
        LOAD8 r8 - - 1 V_B_SR
        COPY r10 r7
        SHLI r10 5
        ADD r10 r8
        LOAD8 r3 r10 - 1 0
        LOAD8 r8 - - 1 V_B_MEM
        STORE4 r8 r0 4 0 r3
        RET

TEXT M_tpast "sa: a cell past the cells\n"

; k := i * j: two bands of i times two bands of j read from MP (four bands), added into what is made (MW) where they
; stand, each lap carried through MA; the lowest 64 bands kept. Below home if one of them is.
M_times:
        LOAD8 r8 - - 1 V_B_SR
        COPY r10 r7
        SHLI r10 5
        ADD r10 r8
        COPY r9 r2
        SHLI r9 5
        ADD r9 r8
        LOAD8 r12 - - 1 V_B_SS
        LOAD1 r13 r12 r7 1 0
        LOAD1 r14 r12 r2 1 0
        XOR r13 r14
        PUSH r13
        ; how many bytes of bands each has: the top word first, then the byte in it
        COPY r0 r10
        CALL M_nbytes
        COPY r3 r0
        COPY r0 r9
        CALL M_nbytes
        COPY r14 r0
        ; what is made, at home as far as the product can reach (and a word more for its last lap)
        LOAD8 r15 - - 1 V_B_MW
        COPY r2 r3
        ADD r2 r14
        ADDI r2 16
        SET r0 0
        SET r1 0
Mt_z:
        STORE8 r15 r1 1 0 r0
        ADDI r1 8
        CMP r1 r2
        JB Mt_z
Mt_nbd:
        LOAD8 r12 - - 1 V_B_MP
        LOAD8 r13 - - 1 V_B_MA
        SET r7 0
Mt_i:
        CMP r7 r3
        JAE Mt_done
        LOAD1 r8 r10 r7 1 0
        CMPI r8 0
        JE Mt_in
        SHLI r8 8
        SET r2 0
Mt_j:
        CMP r2 r14
        JAE Mt_in
        LOAD1 r0 r9 r2 1 0
        CMPI r0 0
        JE Mt_jn
        OR r0 r8
        LOAD2 r0 r12 r0 2 0
        COPY r1 r7
        ADD r1 r2
        COPY r11 r0
        SHRI r11 8
        ANDI r0 255
        PUSH r8
        LOAD1 r8 r15 r1 1 0
        SHLI r8 8
        OR r8 r0
        LOAD2 r8 r13 r8 2 0
        STORE1 r15 r1 1 0 r8
        SHRI r8 8
        ADDI r1 1
        SHLI r8 16
        LOAD1 r0 r15 r1 1 0
        SHLI r0 8
        OR r8 r0
        OR r8 r11
        LOAD2 r8 r13 r8 2 0
        STORE1 r15 r1 1 0 r8
        SHRI r8 8
Mt_c:
        CMPI r8 0
        JE Mt_cd
        ADDI r1 1
        CMPI r1 136
        JAE Mt_cd
        LOAD1 r0 r15 r1 1 0
        SHLI r0 8
        SET r11 65536
        OR r0 r11
        LOAD2 r8 r13 r0 2 0
        STORE1 r15 r1 1 0 r8
        SHRI r8 8
        JMP Mt_c
Mt_cd:
        POP r8
Mt_jn:
        ADDI r2 1
        JMP Mt_j
Mt_in:
        ADDI r7 1
        JMP Mt_i
Mt_done:
        LOAD8 r8 - - 1 V_B_SR
        COPY r11 r6
        SHLI r11 5
        ADD r11 r8
        LOAD8 r0 r15 - 1 0
        STORE8 r11 - 1 0 r0
        LOAD8 r0 r15 - 1 8
        STORE8 r11 - 1 8 r0
        LOAD8 r0 r15 - 1 16
        STORE8 r11 - 1 16 r0
        LOAD8 r0 r15 - 1 24
        STORE8 r11 - 1 24 r0
        POP r13
        JMP M_sidek

; r0 := how many bytes of bands the words at r0 hold (the highest byte not at home, and one). r9 .. r11, r3, r6, r13,
; r14 kept.
M_nbytes:
        COPY r12 r0
        SET r7 24
Mn_w:
        LOAD8 r8 r12 r7 1 0
        CMPI r8 0
        JNE Mn_b
        CMPI r7 0
        JE Mn_none
        SUBI r7 8
        JMP Mn_w
Mn_none:
        SET r0 0
        RET
Mn_b:
        ; the bytes below the word, and those of the word up to its highest not at home
        COPY r0 r7
        ADDI r0 1
Mn_s:
        SHRI r8 8
        CMPI r8 0
        JE Mn_d
        ADDI r0 1
        JMP Mn_s
Mn_d:
        RET

; k := k without its lowest bands: the four words shifted down by r2 words and r1 bits (r1 < 64), then home has no
; side. (HIGH R n: r2 = 4n / 64, r1 = 4n mod 64.)
M_high:
        LOAD8 r8 - - 1 V_B_SR
        COPY r11 r6
        SHLI r11 5
        ADD r11 r8
        SET r7 0
Mh_w:
        COPY r9 r7
        ADD r9 r2
        CMPI r9 4
        JAE Mh_zero
        LOAD8 r0 r11 r9 8 0
        SHR r0
        CMPI r1 0
        JE Mh_st
        COPY r10 r9
        ADDI r10 1
        CMPI r10 4
        JAE Mh_st
        LOAD8 r3 r11 r10 8 0
        PUSH r1
        SET r12 64
        SUB r12 r1
        COPY r1 r12
        SHL r3
        POP r1
        OR r0 r3
        JMP Mh_st
Mh_zero:
        SET r0 0
Mh_st:
        STORE8 r11 r7 8 0 r0
        ADDI r7 1
        CMPI r7 4
        JB Mh_w
        JMP M_side
