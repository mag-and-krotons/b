; names_early: must be refused. top is the program's; the act uses it without sharing it, so its top is its own,
; and top += 1 reads it before anything there has written it
top = 0
act push {
  top += 1
}
do push
say top, "\n"
