; boot: the B assembly (as/defs.b) into an image the machine itself starts: no Linux under it.
;   boot PROGRAM.s IMAGE
; The image is loaded as Multiboot says (QEMU's -kernel, or a boot loader), at 0x400000. The machine comes up in 32-bit
; mode without paging; the image's first bytes take it on: the first gigabyte mapped as it is (2 MB pages, the tables
; at 0x1000 .. 0x4000), 64-bit mode, the data moved to where the code expects it (0x10000000), a stack below it, and
; then the program, from its first instruction, as it starts under Linux. There is no Linux to call: SYS is not to be
; used; OUTB and INB speak to the machine's ports.
; What B asks of the machine (memory, saying, the end) is answered by bare.s, put in every image: the machine's
; syscall is pointed at it, so a program B or sa made runs here unchanged.
use "as/defs.b"
whole IMG u8
whole PRG u8
whole BARE u8
whole BP u8

act b8le {  ; IMG[ip ..] := iv, iw bytes, the lowest first
  shares ip iv iw
  walk k from 0 to iw { IMG[ip + k] = (iv >> (8 * k)) & 255 }
  ip += iw
}
act ib1 {  ; one byte
  shares ip iv
  IMG[ip] = iv & 255
  ip += 1
}

; the program, after a jump to Bm_boot in bare.s (which then begins 5 bytes into the code)
take PRG from arg 1
text ASTRB "bare.s"
make BP #ASTRB + 1
walk j from 0 to #ASTRB { BP[j] = ASTRB[j] }
BP[#ASTRB] = 0
take BARE from path BP
text ASTRB "JMP Bm_boot\n"
make ASRC #ASTRB + #BARE + 11 + #PRG
walk j from 0 to #ASTRB { ASRC[j] = ASTRB[j] }
walk j from 0 to #BARE { ASRC[#ASTRB + j] = BARE[j] }
text ASTRB "\nBm_start:\n"
walk j from 0 to #ASTRB { ASRC[#ASRC - #PRG - #ASTRB + j] = ASTRB[j] }
walk j from 0 to #PRG { ASRC[#ASRC - #PRG + j] = PRG[j] }
use "as/run.b"
base = 0x400000
cbase = 4096
dbase = (cbase + cp + 4095) & (0 - 4096)
make IMG dbase + dp
; ---- the Multiboot header: magic, flags (16: the addresses below say where it goes), checksum, and the addresses ----
ip = 0
iw = 4
iv = 0x1badb002  do b8le
iv = 0x10000  do b8le
iv = (0 - (0x1badb002 + 0x10000)) & 0xffffffff  do b8le
iv = base  do b8le                     ; where the header is
iv = base  do b8le                     ; where loading begins
iv = base + dbase + dp  do b8le        ; where it ends
iv = 0  do b8le                        ; nothing more to clear
iv = base + 32  do b8le                ; where the machine begins
; ---- 32-bit: the tables that map the first gigabyte as it is, then 64-bit mode ----
ip = 32
; cli; where Multiboot's information is, kept at 0x500 (ebx); edi = 0x1000; ecx = 0xc00; eax = 0; rep stosd: the
; tables at home
iv = 0xfa  do ib1
iv = 0x89  do ib1  iv = 0x1d  do ib1  iw = 4  iv = 0x500  do b8le
iv = 0xbf  do ib1  iw = 4  iv = 0x1000  do b8le
iv = 0xb9  do ib1  iw = 4  iv = 0xc00  do b8le
iv = 0x31  do ib1  iv = 0xc0  do ib1
iv = 0xf3  do ib1  iv = 0xab  do ib1
; [0x1000] = 0x2003; [0x2000] = 0x3003
iv = 0xc7  do ib1  iv = 0x05  do ib1  iw = 4  iv = 0x1000  do b8le  iv = 0x2003  do b8le
iv = 0xc7  do ib1  iv = 0x05  do ib1  iw = 4  iv = 0x2000  do b8le  iv = 0x3003  do b8le
; edi = 0x3000; eax = 0x83; ecx = 512; each 2 MB page: [edi] = eax; eax += 2 MB; edi += 8; loop
iv = 0xbf  do ib1  iw = 4  iv = 0x3000  do b8le
iv = 0xb8  do ib1  iw = 4  iv = 0x83  do b8le
iv = 0xb9  do ib1  iw = 4  iv = 512  do b8le
iv = 0x89  do ib1  iv = 0x07  do ib1
iv = 0x05  do ib1  iw = 4  iv = 0x200000  do b8le
iv = 0x83  do ib1  iv = 0xc7  do ib1  iv = 0x08  do ib1
iv = 0xe2  do ib1  iv = 0xf4  do ib1
; cr4 |= 0x20 (PAE); cr3 = 0x1000; EFER |= 0x100 (long mode); cr0 |= 0x80000001 (paging)
iv = 0x0f  do ib1  iv = 0x20  do ib1  iv = 0xe0  do ib1
iv = 0x83  do ib1  iv = 0xc8  do ib1  iv = 0x20  do ib1
iv = 0x0f  do ib1  iv = 0x22  do ib1  iv = 0xe0  do ib1
iv = 0xb8  do ib1  iw = 4  iv = 0x1000  do b8le
iv = 0x0f  do ib1  iv = 0x22  do ib1  iv = 0xd8  do ib1
iv = 0xb9  do ib1  iw = 4  iv = 0xc0000080  do b8le
iv = 0x0f  do ib1  iv = 0x32  do ib1
iv = 0x0d  do ib1  iw = 4  iv = 0x101  do b8le
iv = 0x0f  do ib1  iv = 0x30  do ib1
; the machine's syscall: to bare.s (STAR: the code segment; LSTAR: where Bm_call is)
iv = 0xb9  do ib1  iw = 4  iv = 0xc0000081  do b8le
iv = 0x31  do ib1  iv = 0xc0  do ib1
iv = 0xba  do ib1  iw = 4  iv = 8  do b8le
iv = 0x0f  do ib1  iv = 0x30  do ib1
iv = 0xb9  do ib1  iw = 4  iv = 0xc0000082  do b8le
iv = 0xb8  do ib1  iw = 4  iv = base + 4096 + 5  do b8le
iv = 0x31  do ib1  iv = 0xd2  do ib1
iv = 0x0f  do ib1  iv = 0x30  do ib1
iv = 0x0f  do ib1  iv = 0x20  do ib1  iv = 0xc0  do ib1
iv = 0x0d  do ib1  iw = 4  iv = 0x80000001  do b8le
iv = 0x0f  do ib1  iv = 0x22  do ib1  iv = 0xc0  do ib1
; lgdt [gdtr]; jmp 0x08:the 64-bit start
iv = 0x0f  do ib1  iv = 0x01  do ib1  iv = 0x15  do ib1  iw = 4  iv = base + 280  do b8le
iv = 0xea  do ib1  iw = 4  iv = base + 304  do b8le  iw = 2  iv = 8  do b8le
; ---- the segments: none, 64-bit code, data; and where they are ----
ip = 256
iw = 8
iv = 0  do b8le
iv = 0x00af9a000000ffff  do b8le
iv = 0x00cf92000000ffff  do b8le
ip = 280
iw = 2  iv = 23  do b8le
iw = 4  iv = base + 256  do b8le
; ---- 64-bit: the segments, a stack, the data to its place, then the program ----
ip = 304
iv = 0x66  do ib1  iv = 0xb8  do ib1  iw = 2  iv = 0x10  do b8le
iv = 0x8e  do ib1  iv = 0xd8  do ib1
iv = 0x8e  do ib1  iv = 0xc0  do ib1
iv = 0x8e  do ib1  iv = 0xd0  do ib1
iv = 0x8e  do ib1  iv = 0xe0  do ib1
iv = 0x8e  do ib1  iv = 0xe8  do ib1
iv = 0x48  do ib1  iv = 0xbc  do ib1  iw = 8  iv = 0x0ffff000  do b8le
iv = 0x48  do ib1  iv = 0xbe  do ib1  iw = 8  iv = base + dbase  do b8le
iv = 0x48  do ib1  iv = 0xbf  do ib1  iw = 8  iv = 0x10000000  do b8le
iv = 0x48  do ib1  iv = 0xb9  do ib1  iw = 8  iv = dp  do b8le
iv = 0xf3  do ib1  iv = 0xa4  do ib1
iv = 0x48  do ib1  iv = 0xb8  do ib1  iw = 8  iv = base + cbase  do b8le
iv = 0xff  do ib1  iv = 0xe0  do ib1
when ip > cbase { say "boot: the start runs into the code\n"  end 1 }
; ---- the program and its data ----
walk q from 0 to cp { IMG[cbase + q] = CODE[q] }
walk q from 0 to dp { IMG[dbase + q] = DB[q] }
give IMG dbase + dp to arg 2
say "boot: ", dbase + dp, " bytes (code ", cp, ", data ", dp, ")\n"
