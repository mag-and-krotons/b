; bas: the B assembly (as/defs.b says it) into a static x86-64 ELF executable, from a file.
;   bas PROGRAM.s PROGRAM
use "as/defs.b"
take ASRC from arg 1
use "as/run.b"
give ELF elfn to arg 2 runnable
