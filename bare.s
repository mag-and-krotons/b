; bare: what B asks of the machine, answered on the machine itself (boot.b puts it in every image, and points the
; machine's syscall at Bm_call). B's compiled code asks as it would ask Linux: a number in r0, its arguments in r7, r6,
; r2. Answered here: memory (9: given from the machine's own memory, from 0x14000000 on; 11: nothing to give back),
; saying (1: the bytes out on the serial line, port 0x3f8), the end (60, 231: told to QEMU's port 0xf4), files (2 open,
; 0 read, 1 write, 5 its size, 3 close, 91: nothing to change). Anything else: -38, there is nothing here that does it.
; Every register but r0, r1 and r11 is as it was.
; Files: those the boot loader brought with the image (Multiboot's modules, each named by its first word), and those a
; program makes, kept in the machine's memory (32 MB of room each); at the end, every file written is passed out on
; the second serial line (port 0x2f8): its name, a 0, its size (8 bytes, the lowest first), its bytes.
; Streams: one wire, the third serial line (port 0x3e8) to another machine. A stream asked for (41) is the wire (100;
; a listening one 101); reaching (42), binding (49), listening (50), how it waits (54): nothing to do; someone arrives
; (7, 43) while the wire has not yet been used for a meeting and ended; its bytes are read (0) as they come, at least
; one, and written (1, 44) as the line takes them; ending it (3 on 100): the meeting over.
; The disk (the first IDE disk, spoken to through its ports 0x1f0 .. 0x1f7), when there is one: the files kept there,
; one after another as the second serial line passes them (its name, a 0, its size in 8 bytes, its bytes), after 8
; bytes saying how many bytes they take. At the start they are read (those the boot loader brought are kept over them);
; at the end every file is written back.
; Before the program: its arguments, the boot command line word by word, laid out as Linux lays them (the count, where
; each word is, a 0), and the stack below them (Bm_boot).
Bm_call:
        CMPI r0 9
        JE Bm_mem
        CMPI r0 1
        JE Bm_write
        CMPI r0 0
        JE Bm_read
        CMPI r0 2
        JE Bm_open
        CMPI r0 5
        JE Bm_stat
        CMPI r0 3
        JE Bm_close
        CMPI r0 91
        JE Bm_zero
        CMPI r0 44
        JE Bm_wsend
        CMPI r0 41
        JE Bm_socket
        CMPI r0 42
        JE Bm_zero
        CMPI r0 49
        JE Bm_zero
        CMPI r0 50
        JE Bm_zero
        CMPI r0 54
        JE Bm_zero
        CMPI r0 7
        JE Bm_poll
        CMPI r0 43
        JE Bm_accept
        CMPI r0 11
        JE Bm_zero
        CMPI r0 231
        JE Bm_end
        CMPI r0 60
        JE Bm_end
        SET r0 18446744073709551578
        BYTE 0xff 0xe1
Bm_zero:
        SET r0 0
        BYTE 0xff 0xe1
Bm_mem:
        PUSH r2
        LOAD8 r0 - - 1 Bm_free
        COPY r2 r6
        ADDI r2 4095
        SHRI r2 12
        SHLI r2 12
        ADD r2 r0
        PUSH r8
        SET r8 1073741824
        CMP r2 r8
        POP r8
        JA Bm_none
        STORE8 - - 1 Bm_free r2
        POP r2
        BYTE 0xff 0xe1
Bm_none:
        POP r2
        SET r0 18446744073709551604
        BYTE 0xff 0xe1
Bm_say:
        PUSH r2
        PUSH r6
        PUSH r8
        COPY r8 r2
        SET r2 1016
Bm_sayb:
        CMPI r8 0
        JE Bm_said
        LOAD1 r0 r6 - 1 0
        OUTB
        ADDI r6 1
        SUBI r8 1
        JMP Bm_sayb
Bm_said:
        POP r8
        POP r6
        POP r2
        COPY r0 r2
        BYTE 0xff 0xe1
Bm_end:
        CALL Bm_disk_out
        CALL Bm_out
        SET r2 244
        COPY r0 r7
        OUTB
Bm_wait:
        HLT
        JMP Bm_wait
TEXT Bm_free "\x00\x00\x00\x14\x00\x00\x00\x00"
SPACE Bm_ft 2560
SPACE Bm_nf 8
SPACE Bm_pos 512
SPACE Bm_names 4096
SPACE Bm_nn 8
SPACE Bm_wire 8
SPACE Bm_disk 8

; ---- writing: to 1 and 2 the serial line; to a file, into its room ----
Bm_write:
        CMPI r7 3
        JB Bm_say
        CMPI r7 100
        JE Bm_wsend
        PUSH r1
        PUSH r3
        PUSH r6
        PUSH r8
        PUSH r9
        PUSH r10
        CALL Bm_entry
        CMPI r9 0
        JE Bm_badfd
        SET r3 Bm_pos
        LOAD8 r8 r3 r10 8 0            ; where in it
        COPY r0 r8
        ADD r0 r2
        LOAD8 r3 r9 - 1 24
        CMP r0 r3
        JA Bm_wfull
        LOAD8 r3 r9 - 1 8
        ADD r3 r8                      ; where the bytes go
        COPY r0 r2
Bm_wb:
        CMPI r0 0
        JE Bm_wd
        LOAD1 r10 r6 - 1 0
        STORE1 r3 - 1 0 r10
        ADDI r6 1
        ADDI r3 1
        SUBI r0 1
        JMP Bm_wb
Bm_wd:
        CALL Bm_entry
        ADD r8 r2
        SET r3 Bm_pos
        STORE8 r3 r10 8 0 r8
        LOAD8 r0 r9 - 1 16
        CMP r8 r0
        JBE Bm_wsz
        STORE8 r9 - 1 16 r8
Bm_wsz:
        SET r0 1
        STORE8 r9 - 1 32 r0
        COPY r0 r2
        JMP Bm_fret
Bm_wfull:
        SET r0 18446744073709551588
        JMP Bm_fret
Bm_badfd:
        SET r0 18446744073709551607
Bm_fret:
        POP r10
        POP r9
        POP r8
        POP r6
        POP r3
        POP r1
        BYTE 0xff 0xe1

; ---- reading a file from where it is ----
Bm_read:
        CMPI r7 100
        JE Bm_wread
        PUSH r1
        PUSH r3
        PUSH r6
        PUSH r8
        PUSH r9
        PUSH r10
        CALL Bm_entry
        CMPI r9 0
        JE Bm_badfd
        SET r3 Bm_pos
        LOAD8 r8 r3 r10 8 0
        LOAD8 r0 r9 - 1 16
        SUB r0 r8                      ; what is left
        CMP r0 r2
        JBE Bm_rn
        COPY r0 r2
Bm_rn:
        PUSH r0
        LOAD8 r3 r9 - 1 8
        ADD r3 r8
Bm_rb:
        CMPI r0 0
        JE Bm_rd
        LOAD1 r10 r3 - 1 0
        STORE1 r6 - 1 0 r10
        ADDI r6 1
        ADDI r3 1
        SUBI r0 1
        JMP Bm_rb
Bm_rd:
        POP r0
        CALL Bm_entry
        ADD r8 r0
        SET r3 Bm_pos
        STORE8 r3 r10 8 0 r8
        JMP Bm_fret

; ---- its size, where Linux would put it (48 bytes in) ----
Bm_stat:
        PUSH r1
        PUSH r3
        PUSH r6
        PUSH r8
        PUSH r9
        PUSH r10
        CALL Bm_entry
        CMPI r9 0
        JE Bm_badfd
        LOAD8 r0 r9 - 1 16
        STORE8 r6 - 1 48 r0
        SET r0 0
        JMP Bm_fret

; ---- opening: found by its name; made when asked (64), emptied when asked (512) ----
Bm_open:
        PUSH r1
        PUSH r3
        PUSH r6
        PUSH r8
        PUSH r9
        PUSH r10
        CALL Bm_find
        CMPI r9 0
        JNE Bm_ofound
        COPY r0 r6
        ANDI r0 64
        CMPI r0 0
        JE Bm_onone
        CALL Bm_newfile
        LOAD8 r10 - - 1 Bm_nf
        SUBI r10 1
        LOAD8 r0 - - 1 Bm_free
        STORE8 r9 - 1 8 r0
        SET r3 33554432
        STORE8 r9 - 1 24 r3
        ADD r0 r3
        STORE8 - - 1 Bm_free r0
        SET r0 1
        STORE8 r9 - 1 32 r0
Bm_ofound:
        COPY r0 r6
        ANDI r0 512
        CMPI r0 0
        JE Bm_okeep
        SET r0 0
        STORE8 r9 - 1 16 r0
        SET r0 1
        STORE8 r9 - 1 32 r0
        ; emptied to be written: room of its own (what the boot loader brought had only its own size)
        LOAD8 r0 - - 1 Bm_free
        STORE8 r9 - 1 8 r0
        SET r3 33554432
        STORE8 r9 - 1 24 r3
        ADD r0 r3
        STORE8 - - 1 Bm_free r0
Bm_okeep:
        SET r0 0
        SET r3 Bm_pos
        STORE8 r3 r10 8 0 r0
        COPY r0 r10
        ADDI r0 3
        JMP Bm_fret
Bm_onone:
        SET r0 18446744073709551614
        JMP Bm_fret

; r9 := the file fd r7 is (0: none), r10 which
Bm_entry:
        COPY r10 r7
        SUBI r10 3
        LOAD8 r9 - - 1 Bm_nf
        CMP r10 r9
        JAE Bm_enone
        COPY r9 r10
        PUSH r0
        SET r0 40
        MUL r9 r0
        SET r0 Bm_ft
        ADD r9 r0
        POP r0
        RET
Bm_enone:
        SET r9 0
        RET

; r9 := the file named by the 0-ended path at r7 (0: none), r10 which (r0, r3, r8 used)
Bm_find:
        SET r10 0
Bm_fl:
        LOAD8 r0 - - 1 Bm_nf
        CMP r10 r0
        JAE Bm_fnone
        COPY r9 r10
        SET r0 40
        MUL r9 r0
        SET r0 Bm_ft
        ADD r9 r0
        LOAD8 r3 r9 - 1 0
        COPY r8 r7
Bm_fc:
        LOAD1 r0 r3 - 1 0
        PUSH r2
        LOAD1 r2 r8 - 1 0
        CMP r0 r2
        POP r2
        JNE Bm_fn
        CMPI r0 0
        JE Bm_ffound
        ADDI r3 1
        ADDI r8 1
        JMP Bm_fc
Bm_fn:
        ADDI r10 1
        JMP Bm_fl
Bm_fnone:
        SET r9 0
Bm_ffound:
        RET

; a file named by the word at r7 (it ends at a space or a 0): r9 := where it is told (r0, r3 used)
Bm_newfile:
        LOAD8 r9 - - 1 Bm_nf
        COPY r0 r9
        SET r3 40
        MUL r0 r3
        SET r3 Bm_ft
        ADD r0 r3
        ADDI r9 1
        STORE8 - - 1 Bm_nf r9
        COPY r9 r0
        LOAD8 r3 - - 1 Bm_nn
        SET r0 Bm_names
        ADD r3 r0
        STORE8 r9 - 1 0 r3
Bm_nc:
        LOAD1 r0 r7 - 1 0
        CMPI r0 0
        JE Bm_ncd
        CMPI r0 32
        JE Bm_ncd
        STORE1 r3 - 1 0 r0
        ADDI r3 1
        ADDI r7 1
        JMP Bm_nc
Bm_ncd:
        SET r0 0
        STORE1 r3 - 1 0 r0
        ADDI r3 1
        SET r0 Bm_names
        SUB r3 r0
        STORE8 - - 1 Bm_nn r3
        RET

; every file written, out on the second serial line: its name, a 0, its size (8 bytes), its bytes
Bm_out:
        SET r10 0
Bm_ol:
        LOAD8 r0 - - 1 Bm_nf
        CMP r10 r0
        JAE Bm_od
        COPY r9 r10
        SET r0 40
        MUL r9 r0
        SET r0 Bm_ft
        ADD r9 r0
        LOAD8 r0 r9 - 1 32
        CMPI r0 0
        JE Bm_on
        SET r2 760
        LOAD8 r3 r9 - 1 0
Bm_onm:
        LOAD1 r0 r3 - 1 0
        OUTB
        ADDI r3 1
        CMPI r0 0
        JNE Bm_onm
        LOAD8 r8 r9 - 1 16
        SET r3 8
Bm_osz:
        COPY r0 r8
        OUTB
        SHRI r8 8
        SUBI r3 1
        CMPI r3 0
        JNE Bm_osz
        LOAD8 r8 r9 - 1 16
        LOAD8 r3 r9 - 1 8
Bm_ob:
        CMPI r8 0
        JE Bm_on
        LOAD1 r0 r3 - 1 0
        OUTB
        ADDI r3 1
        SUBI r8 1
        JMP Bm_ob
Bm_on:
        ADDI r10 1
        JMP Bm_ol
Bm_od:
        RET

; ---- before the program: the files the boot loader brought; the arguments, as Linux lays them; the stack ----
Bm_boot:
        SET r12 1280
        LOAD4 r12 r12 - 1 0
        LOAD4 r0 r12 - 1 0
        ANDI r0 8
        CMPI r0 0
        JE Bm_nomods
        LOAD4 r13 r12 - 1 20
        LOAD4 r14 r12 - 1 24
Bm_mod:
        CMPI r13 0
        JE Bm_nomods
        LOAD4 r7 r14 - 1 8
        CALL Bm_newfile
        LOAD4 r0 r14 - 1 0
        LOAD4 r6 r14 - 1 4
        STORE8 r9 - 1 8 r0
        SUB r6 r0
        STORE8 r9 - 1 16 r6
        STORE8 r9 - 1 24 r6
        ADDI r14 16
        SUBI r13 1
        JMP Bm_mod
Bm_nomods:
        PUSH r12
        CALL Bm_disk_in
        POP r12
        SET r8 268042240
        SET r9 268013568
        SET r10 0
        LOAD4 r0 r12 - 1 0
        ANDI r0 4
        CMPI r0 0
        JE Bm_argsd
        LOAD4 r6 r12 - 1 16
Bm_aw:
        LOAD1 r0 r6 - 1 0
        CMPI r0 32
        JNE Bm_aw1
        ADDI r6 1
        JMP Bm_aw
Bm_aw1:
        CMPI r0 0
        JE Bm_argsd
        COPY r1 r10
        ADDI r1 1
        STORE8 r9 r1 8 0 r8
        ADDI r10 1
Bm_ac:
        LOAD1 r0 r6 - 1 0
        CMPI r0 0
        JE Bm_ae
        CMPI r0 32
        JE Bm_ae
        STORE1 r8 - 1 0 r0
        ADDI r8 1
        ADDI r6 1
        JMP Bm_ac
Bm_ae:
        SET r0 0
        STORE1 r8 - 1 0 r0
        ADDI r8 1
        JMP Bm_aw
Bm_argsd:
        STORE8 r9 - 1 0 r10
        COPY r1 r10
        ADDI r1 1
        SET r0 0
        STORE8 r9 r1 8 0 r0
        COPY r4 r9
        JMP Bm_start

; ---- the wire ----
Bm_socket:
        SET r0 100
        BYTE 0xff 0xe1
Bm_accept:
        SET r0 100
        BYTE 0xff 0xe1
Bm_poll:
        LOAD8 r0 - - 1 Bm_wire
        CMPI r0 0
        JNE Bm_pnone
        SET r0 1
        BYTE 0xff 0xe1
Bm_pnone:
        SET r0 0
        BYTE 0xff 0xe1
Bm_close:
        CMPI r7 100
        JNE Bm_zero
        SET r0 1
        STORE8 - - 1 Bm_wire r0
        SET r0 0
        BYTE 0xff 0xe1
; r2 bytes from r6 onto the wire, each when the line can take it (its status, port 0x3ed: 32)
Bm_wsend:
        PUSH r2
        PUSH r6
        PUSH r8
        PUSH r9
        COPY r8 r2
        COPY r9 r2
Bm_wsb:
        CMPI r8 0
        JE Bm_wsd
        SET r2 1005
Bm_wsw:
        INB
        ANDI r0 32
        CMPI r0 0
        JE Bm_wsw
        SET r2 1000
        LOAD1 r0 r6 - 1 0
        OUTB
        ADDI r6 1
        SUBI r8 1
        JMP Bm_wsb
Bm_wsd:
        COPY r0 r9
        POP r9
        POP r8
        POP r6
        POP r2
        BYTE 0xff 0xe1
; up to r2 bytes from the wire into r6: at least one (waited for), then as many as have come (its status: 1)
Bm_wread:
        PUSH r2
        PUSH r6
        PUSH r8
        PUSH r9
        COPY r8 r2
        SET r9 0
Bm_wrb:
        CMP r9 r8
        JAE Bm_wrd
        SET r2 1005
        INB
        ANDI r0 1
        CMPI r0 0
        JNE Bm_wrc
        CMPI r9 0
        JNE Bm_wrd
        JMP Bm_wrb
Bm_wrc:
        SET r2 1000
        INB
        STORE1 r6 - 1 0 r0
        ADDI r6 1
        ADDI r9 1
        JMP Bm_wrb
Bm_wrd:
        COPY r0 r9
        POP r9
        POP r8
        POP r6
        POP r2
        BYTE 0xff 0xe1

; ---- the disk ----
; one sector (512 bytes) at r12 read into r13 on (r0, r2 used; r13 past it)
Bm_rsec:
        CALL Bm_lba
        SET r2 503
        SET r0 32
        OUTB
        CALL Bm_ready
        SET r2 496
        SET r3 256
Bm_rsw:
        BYTE 0x66 0xed
        STORE2 r13 - 1 0 r0
        ADDI r13 2
        SUBI r3 1
        CMPI r3 0
        JNE Bm_rsw
        RET
; one sector at r12 written from r13 on (r13 past it)
Bm_wsec:
        CALL Bm_lba
        SET r2 503
        SET r0 48
        OUTB
        CALL Bm_ready
        SET r2 496
        SET r3 256
Bm_dww:
        LOAD2 r0 r13 - 1 0
        BYTE 0x66 0xef
        ADDI r13 2
        SUBI r3 1
        CMPI r3 0
        JNE Bm_dww
        CALL Bm_idle
        RET
; the sector r12, one of them, told to the disk
Bm_lba:
        CALL Bm_idle
        SET r2 502
        COPY r0 r12
        SHRI r0 24
        ANDI r0 15
        ORI r0 224
        OUTB
        SET r2 498
        SET r0 1
        OUTB
        SET r2 499
        COPY r0 r12
        OUTB
        SET r2 500
        COPY r0 r12
        SHRI r0 8
        OUTB
        SET r2 501
        COPY r0 r12
        SHRI r0 16
        OUTB
        RET
; waiting while the disk is busy (its status: 128)
Bm_idle:
        SET r2 503
        INB
        ANDI r0 128
        CMPI r0 0
        JNE Bm_idle
        RET
; waiting until it has a sector to give or take (8)
Bm_ready:
        SET r2 503
        INB
        COPY r3 r0
        ANDI r3 128
        CMPI r3 0
        JNE Bm_ready
        ANDI r0 8
        CMPI r0 0
        JE Bm_ready
        RET

; the files kept on the disk, read (when there is a disk: its status is not 255)
Bm_disk_in:
        ; the first disk chosen; it is there if it says so: not 0 (nothing on the line), not 255 (no controller), and
        ; ready (64) before long
        SET r2 502
        SET r0 160
        OUTB
        SET r3 100000
Bm_dwait:
        SET r2 503
        INB
        ANDI r0 255
        CMPI r0 0
        JE Bm_dind
        CMPI r0 255
        JE Bm_dind
        ANDI r0 192
        CMPI r0 64
        JE Bm_dthere
        SUBI r3 1
        CMPI r3 0
        JE Bm_dind
        JMP Bm_dwait
Bm_dthere:
        SET r0 1
        STORE8 - - 1 Bm_disk r0
        ; the first sector: how many bytes the files take
        LOAD8 r14 - - 1 Bm_free
        COPY r13 r14
        SET r12 0
        CALL Bm_rsec
        LOAD8 r15 r14 - 1 0
        ; room for all of it, read sector by sector
        COPY r0 r15
        ADDI r0 520
        SHRI r0 9
        COPY r9 r0
        SHLI r0 9
        COPY r1 r14
        ADD r1 r0
        STORE8 - - 1 Bm_free r1
        SET r12 1
Bm_dis:
        CMP r12 r9
        JAE Bm_dir
        CALL Bm_rsec
        ADDI r12 1
        JMP Bm_dis
        ; the files: those not already brought by the boot loader
Bm_dir:
        COPY r6 r14
        ADDI r6 8
        COPY r15 r6
        LOAD8 r0 r14 - 1 0
        ADD r15 r0                     ; where they end
Bm_dif:
        CMP r6 r15
        JAE Bm_dind
        COPY r7 r6
        CALL Bm_find
        PUSH r9
        ; past its name
Bm_din:
        LOAD1 r0 r6 - 1 0
        ADDI r6 1
        CMPI r0 0
        JNE Bm_din
        LOAD8 r3 r6 - 1 0              ; its size
        ADDI r6 8
        POP r9
        CMPI r9 0
        JNE Bm_dskip
        PUSH r6
        PUSH r3
        CALL Bm_newfile
        POP r3
        POP r6
        STORE8 r9 - 1 8 r6
        STORE8 r9 - 1 16 r3
        STORE8 r9 - 1 24 r3
Bm_dskip:
        ADD r6 r3
        JMP Bm_dif
Bm_dind:
        RET

; every file, written back to the disk
Bm_disk_out:
        LOAD8 r0 - - 1 Bm_disk
        CMPI r0 0
        JE Bm_dod
        LOAD8 r14 - - 1 Bm_free
        COPY r13 r14
        ADDI r13 8
        SET r10 0
Bm_dol:
        LOAD8 r0 - - 1 Bm_nf
        CMP r10 r0
        JAE Bm_dow
        COPY r9 r10
        SET r0 40
        MUL r9 r0
        SET r0 Bm_ft
        ADD r9 r0
        LOAD8 r3 r9 - 1 0
Bm_donm:
        LOAD1 r0 r3 - 1 0
        STORE1 r13 - 1 0 r0
        ADDI r13 1
        ADDI r3 1
        CMPI r0 0
        JNE Bm_donm
        LOAD8 r8 r9 - 1 16
        STORE8 r13 - 1 0 r8
        ADDI r13 8
        LOAD8 r3 r9 - 1 8
Bm_dob:
        CMPI r8 0
        JE Bm_don
        LOAD1 r0 r3 - 1 0
        STORE1 r13 - 1 0 r0
        ADDI r13 1
        ADDI r3 1
        SUBI r8 1
        JMP Bm_dob
Bm_don:
        ADDI r10 1
        JMP Bm_dol
Bm_dow:
        COPY r0 r13
        SUB r0 r14
        SUBI r0 8
        STORE8 r14 - 1 0 r0
        ; sector by sector
        COPY r9 r13
        SUB r9 r14
        ADDI r9 511
        SHRI r9 9
        COPY r13 r14
        SET r12 0
Bm_dos:
        CMP r12 r9
        JAE Bm_dof
        CALL Bm_wsec
        ADDI r12 1
        JMP Bm_dos
        ; what the disk holds in waiting, written through (231: flush)
Bm_dof:
        SET r2 503
        SET r0 231
        OUTB
        CALL Bm_idle
Bm_dod:
        RET
