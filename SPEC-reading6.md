# B: reading 6

Reading 6 is reading 5 (`SPEC-reading5.md`, and through it readings 2 to 4) with three changes, all about one thing:
**where the message is a held text's continuation, it is read as that text, not as its own.** It is defined to the
integer; `reader.b` is the reference (`step_follow`, `lean2`, `add`).

Why: a text lightly edited from one both sides hold was the one problem of B's where reading 5 lost to reading 1 and
to zstd (`bench/PROBLEMS.md`: 1,204 bytes against 1,159 and 1,173). Switching parts off showed three causes: after an
edit, the short place (3 symbols, in the message) took over and kept the long place from being looked for while it held;
the second place leaned where the held text already knew better; and what the message grew faded, where its
statistics were the held text's.

## 1. The longest place first, always

The long place's kind is remembered: long (found by 12 symbols, in the message or a held text) or short (found by 3,
in the message). In the long place's step (SPEC 4.1 with `SPEC-reading2.md`, section 1), after symbol t, once t + 1 >=
12: the search for a 12-symbol place (in the message, then in the held texts in ascending order of name) is made when
L = 0 (as before) **or when the place followed is short**. If one is found, it replaces the short place (kind long,
L = 12); if none is, the short place is kept as it was. The short search follows, as before, only if L = 0.

## 2. Near a held text, the second place is quiet

Let h be 1 + the last t at which the long place, when the lean was made, was following a held text (L > 0, p < limit,
the text a source's); h = 0 if it never was. The second place leans (`SPEC-reading2.md`, section 2) only if, as
before, the long place is not following a held text, **and not (h > 0 and t < h + 24)**.

## 3. Near a held text, growth does not fade

Reading 4's fading step (`SPEC-reading4.md`, section 1: T = T + 1, and the halving past the limit) is made after
symbol t **only if not (h > 0 and t < h + 12)**: within 12 symbols of following a held text, a view's count still grows
(4.2), but its total T is neither increased nor checked, so T then counts only what was read away from held texts.
The second place's record fades as in reading 4.

## 4. Saying which reading was used

A message read with reading 6 has `grow + 10` in its third byte (11 with growth on); a reader of another reading refuses
it. The meeting: a node of reading 6 writes 6 in the last byte of its address; the exchange is read with the highest
reading both greetings carry: 6 to 2, or else reading 1.

## 5. What it gives

| | reading 1 | reading 5 | reading 6 | zstd |
|---|---|---|---|---|
| corpus: code-edited against code | 1047 | 1102 | **1039** | |
| problems: the code (300 KB), a line changed every 40, against it | 1163 | 1209 | **1154** | 1173 (`--long`, held + text − held) |
| corpus: half (500 KB, half in a 1 MB held text) | 64126 | 60220 | **60200** | |
| 500 KB of prose apart from the 1 MB held text, against it | | 123803 | **123372** | |
| two B nodes meeting (`tests/meet_test.sh`, bytes both ways) | | 60853 | 60868 | |

Carried alone (nothing held) rule 1 alone acts, and makes every text a little smaller: code 62169 to 62007, store
49049 to 48957, words 98490 to 98477, english 135758 to 135707. The same time.

The windows: rule 2 for good once a held text had been followed did best on what is held alone (half 59936) but cost
the meeting 0.6 % (a store text touches a held one for a phrase, then its second place stays quiet to the end); 12
symbols left the meeting level but lost on half; 24 is level on the meeting (+15 bytes) and better on the rest. Rule 3
at 1, 12 and 50 symbols: 12 best on every case.
