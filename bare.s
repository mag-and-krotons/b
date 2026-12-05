; bare: what B asks of the machine, answered on the machine itself (boot.b puts it in every image, and points the
; machine's syscall at Bm_call). B's compiled code asks as it would ask Linux: a number in r0, its arguments in r7, r6,
; r2. Answered here: memory (9: given from the machine's own memory, from 0x14000000 on; 11: nothing to give back),
; saying (1: the bytes out on the serial line, port 0x3f8), the end (60, 231: told to QEMU's port 0xf4). Anything else:
; -38, there is nothing here that does it. Every register but r0, r1 and r11 is as it was.
Bm_call:
        CMPI r0 9
        JE Bm_mem
        CMPI r0 1
        JE Bm_say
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
        SET r2 244
        COPY r0 r7
        OUTB
Bm_wait:
        HLT
        JMP Bm_wait
TEXT Bm_free "\x00\x00\x00\x14\x00\x00\x00\x00"
