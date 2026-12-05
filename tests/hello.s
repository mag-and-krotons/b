; hello: B on the machine itself (boot.b): words out on the serial line (port 0x3f8), then QEMU told to stop
; (its debug port 0xf4: what is written there is how it ends).
        SET r2 1016
        SET r6 Hi
        SET r1 0
L_say:
        LOAD1 r0 r6 r1 1 0
        CMPI r0 0
        JE L_done
        OUTB
        ADDI r1 1
        JMP L_say
L_done:
        SET r2 244
        SET r0 0
        OUTB
L_wait:
        HLT
        JMP L_wait
TEXT Hi "B on the machine itself: no Linux under it\n\x00"
