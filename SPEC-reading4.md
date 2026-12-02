# B: reading 4

Reading 4 is reading 3 (`SPEC-reading3.md`, and through it `SPEC-reading2.md`) with one idea added: **what the
message itself has taught the reader fades**. The counts the message grows (SPEC 4.2) and the second place's record of
how far it held are halved once they pass a limit, so that what was read recently weighs more than what was read long
ago. The state's counts (the sources both sides hold) never change, and neither does the long place's record. It is
defined to the integer; `reader.b` is the reference (`add`, `step_follow2`).

Why: in code, in a store of mixed texts and in lists, which symbol follows a view depends on where in the text one
is (each file, each act, each run of the list has its own names). Accounting for where reading 3's bits went on code
(`bench/account.b`): 57 of 69 KB were spent on symbols neither place foresaw, at about 6.7 bits each, there the blend
of orders, weighing everything ever read alike, was weak; choosing the places better would have made them right at
most 1 % more often.

## 1. Growth fades

For each view of the message's growth (SPEC 4.2: a view of order a, and the symbols seen after it with their counts),
the reader keeps its total T, the sum of its counts (0 for a view first met). After symbol t is read and growth has
added 1 to the count of (view, m[t]) for each order a (4.2), in the same step, for that view:

    T = T + 1
    if T > L_a:
        every count c of the view becomes floor((c + 1) / 2)      (halved, rounded up: no symbol seen is forgotten)
        T = the sum of the new counts

with the limits

    L_0 = L_1 = 250;   L_2 = L_3 = 10;   L_4 = L_5 = 20

Everything that reads growth (the frequencies, section 1 of `SPEC-reading3.md`) reads the counts as they are after
this.

## 2. The second place's record fades

In the second place's step (`SPEC-reading2.md`, section 2, step 1), after `tried2[at2] += 1` and `hit2[at2] += 1` if ok:

    if tried2[at2] > 256:   tried2[at2] = floor(tried2[at2] / 2);   hit2[at2] = floor(hit2[at2] / 2)

The long place's record (`hit`, `tried`, SPEC 4.1) does not fade: following a held text far is what it has earned, and
fading it made a lightly edited text read against its original 12 % larger.

## 3. Saying which reading was used

A message read with reading 4 has `grow + 6` in its third byte (7 with growth on); a reader of another reading refuses
it. The meeting: a node of reading 4 writes 4 in the last byte of its address (`SPEC-reading2.md`, section 3); the
exchange is read with the highest reading both greetings carry: 4, 3, 2, or else reading 1.

## 4. What it gives

On the frozen corpus (`bench/reader.sh`; bytes, against nothing held unless said):

| text | reading 3 | reading 4 | xz -9e |
|---|---|---|---|
| code | 69121 | 64414 | 65036 |
| store (mixed texts) | 55294 | 51027 | 50424 |
| words (a sorted list) | 113286 | 103189 | 108892 |
| english (prose) | 142437 | 138234 | 156116 |
| half (against a held text) | 63107 | 62454 | |
| code-edited (against its original) | 1097 | 1103 | |

The limits were chosen on the corpus, where the best lie on a broad flat region; on 400 KB texts the corpus does not
hold (C headers, Python's library, manual pages, licence texts, another part of the word list, other prose) reading 4
is 3 to 9 % smaller than reading 3, and smaller than xz -9e on every one.
