; bas: the B assembly, assembled straight to x86-64 machine code in a static ELF executable: bas.py, written in B.
;   bas PROGRAM.s PROGRAM
; Every byte of the executable is written here, as bas.py writes it: the data first (TEXT, SPACE), then the code,
; then every jump's distance, then the ELF header, its two segments, the code and the data.
use "as/defs.b"
take ASRC from arg 1
use "as/run.b"
give ELF elfn to arg 2 runnable
