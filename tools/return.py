#!/usr/bin/env python3
"""Check the local loop without Rocq, a simulator checkpoint or any library."""
import argparse

M254 = "1RB1RA_1LC1RE_---0LD_1LE1LD_0RA0LF_1LF0LB"
M231 = "1RB1RA_0LC0RF_1LD1LC_1RE1LB_---0RA_1RF0RD"
KEY = ("01010101001101110101010111010011101001011010111101110100111101"
       "010101100101101101001110101010110101010011011111101001110100")
ADDED = "1010110111010011101001101"


def check(ok, reason):
    if not ok:
        raise ValueError(reason)


def rule(machine, state, symbol):
    off = 7 * (ord(state) - ord("A")) + 3 * int(symbol)
    return machine[off:off+3]


def mirror():
    rename = dict(zip("ABCDEF", "CDEABF"))
    for q in "ABCDEF":
        for b in "01":
            w, move, p = rule(M254, q, b)
            want = "---" if p == "-" else w + {"L": "R", "R": "L"}[move] + rename[p]
            check(rule(M231, rename[q], b) == want, "mirror mismatch")


def period(word=KEY, verbose=False, record=None):
    """Enter #254 in A on word[0]. All cells beyond word are unknown.

    The left side is a reserve of 1+b ones then blanks, b >= 0. Keep b
    symbolic. Every non-sweep access consumes only known cells. A sweep
    preserves b and costs an additional 2*b raw steps.
    """
    cells, n = list(word), 1
    elapsed = low = 0
    q, head = "A", 0
    if record is not None:
        record(0, n, word, elapsed)
    for j in range(1, 51):
        work = 0
        while True:
            if head < 0:
                check(head == -1, "wrong boundary")
                if q == "D":
                    # D1 moves left. D0 writes 1 then E0 writes 0. A1
                    # walks back across all n+1 ones. No cell of W read.
                    check([rule(M254, s, b) for s, b in ("D1","D0","E0","A1")] ==
                          ["1LD","1LE","0RA","1RA"], "invalid sweep")
                    elapsed += 2*n + 3
                    n += 1
                    head, q = 0, "A"
                    while cells and cells[0] == "1":
                        cells.pop(0)
                        elapsed += 1
                        n += 1
                    check(cells, "reading beyond the known word")
                    break
                check(n > 0, "need to read outside the guaranteed reserve")
                cells.insert(0, "1")
                head, n = 0, n-1
                low = min(low, n)
            check(head < len(cells), "would inspect an unknown cell")
            w, move, q = rule(M254, q, cells[head])
            check(q != "-", "halted inside return")
            cells[head] = w
            head += 1 if move == "R" else -1
            elapsed += 1
            work += 1
            check(work < 100000, "local step limit")
        if record is not None:
            record(j, n, "".join(cells), elapsed)
        if verbose:
            print(f"{j:2d} visits   guaranteed ones {n:2d}   explicit bits {len(cells):3d}")
    check("".join(cells) == KEY + ADDED, "different output")
    check(n == 26 and head == 0 and q == "A", "wrong exit")
    return n, low, elapsed


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--verbose", action="store_true")
    group.add_argument("--csv", action="store_true", help="emit the 51 states at b = 0")
    args = parser.parse_args()
    mirror()
    check(len(KEY) == 122 and len(ADDED) == 25, "wrong word lengths")
    if args.csv:
        rows = []
        period(record=lambda *row: rows.append(row))
        print("visit,reserve,word,elapsed")
        for row in rows:
            print(*row, sep=",")
        raise SystemExit(0)
    n, low, steps = period(verbose=args.verbose)
    print("All 12 reflected instructions agree.")
    print("PASS. For every b >= 0 and every unknown continuation X")
    print("  (1 + b) ones, A on KEY X")
    print("  -> (26 + b) ones, A on KEY ADDED X")
    print(f"50 visits in {steps} + 100*b raw steps. Minimum implicit reserve {low} + b.")
    print("This checks the return only. Reaching it from blank is a separate calculation.")
