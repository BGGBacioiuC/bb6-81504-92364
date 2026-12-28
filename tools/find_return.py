#!/usr/bin/env python3
"""Find a self-covering prefix at an encoded boundary, in #254's orientation.

Inputs are a transition table, head-normalized words and a search limit.
The pattern, its length, the period and the growth are search outputs.
This small search explains discovery. The proof uses none of this code.
"""
import argparse
from pathlib import Path
import re
if __package__:
    from .inspect_traces import sections
else:
    from inspect_traces import sections


def rules():
    source = (Path(__file__).resolve().parents[1] / "proof" / "BB6Pair.v").read_text()
    table = re.search(r'Module M92364\..*?TM_from_str "([01A-FLR_-]+)"', source, re.S)[1]
    result = {}
    for q, row in zip("ABCDEF", table.split("_")):
        result[q + "0"], result[q + "1"] = row[:3], row[3:]
    # D sweeps through the reserve, D0 extends it, E0 turns, A1 comes back.
    # This is the machine-specific part of the accelerator.
    if [result[k] for k in ("D1", "D0", "E0", "A1")] != ["1LD", "1LE", "0RA", "1RA"]:
        raise ValueError("the sweep rules do not match")
    return result


def detect(table, word, limit):
    """Stop if an unknown cell, the halting rule or a resource limit is hit.

    Tape positions stay fixed. At a visit, left is the first cell of the
    explicit word, and the reserve immediately before it is N + delta.
    need is the largest lower bound on the unknown entry reserve N so far.
    hi is one beyond the farthest input cell read. No cell at or beyond hi
    has been inspected or written.
    """
    cells = dict(enumerate(word))
    pos = left = hi = delta = need = 0
    q = "A"
    for visit in range(1, limit + 1):
        for _ in range(100_000):
            if pos < left:
                if q == "D":
                    delta += 1
                    q, pos = "A", left
                    # Merge explicit leading ones with the reserve.
                    while pos in cells and cells[pos] == "1":
                        del cells[pos]
                        pos += 1
                        delta += 1
                    if pos not in cells:
                        return None
                    left = pos
                    hi = max(hi, pos+1)
                    break
                left -= 1
                delta -= 1
                need = max(need, -delta)
                cells[left] = "1"
            if pos not in cells:
                return None
            hi = max(hi, pos+1)
            w, d, q = table[q + cells[pos]]
            if q == "-":
                return None
            cells[pos] = w
            pos += 1 if d == "R" else -1
        else:
            return None
        if left <= 0 and delta >= 0:
            # At least hi bits remain explicit. Compare every bit that
            # mattered to the run. A shorter coincidental match is useless.
            if all(word[j] == cells[left+j] for j in range(hi)):
                extra = "".join(cells[i] for i in range(left+hi, hi))
                return visit, need, delta, word[:hi], extra
    return None


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--limit", type=int, default=128,
                        help="maximum visits tested from each boundary")
    args = parser.parse_args()
    table = rules()
    data = list(sections())
    starts = [(data[0][0], data[0][1])]
    starts.extend((n, w) for _, _, n, w in data)
    hits = 0
    for start, untrimmed in starts:
        word = untrimmed.lstrip("1")
        result = detect(table, word, args.limit)
        if result is None:
            continue
        period, need, gain, key, extra = result
        print(f"Visit {start:,}   period {period}   input {len(key)} bits")
        print(f"Reserve needed {need}   reserve gain {gain}   appended bits {len(extra)}")
        print("Input:", key)
        print("Appended:", extra)
        hits += 1
    print(f"{hits} matching boundaries among {len(starts)} with limit {args.limit}.")
    print("A miss within this search says nothing about halting.")


if __name__ == "__main__":
    main()
