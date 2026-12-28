#!/usr/bin/env python3
"""Read the actual Rocq boundary terms. Only checks layout and endpoints.

Use --for-replay to supply 32 normalized checkpoints to the separate
full-word simulator. No checkpoint is used to set a simulated cell.
"""
from pathlib import Path
import argparse
import re
import runpy

ROOT = Path(__file__).resolve().parents[1]


def check(ok, reason):
    if not ok:
        raise ValueError(reason)


def decode(text, name):
    body = re.search(r"Definition " + name + r" := of_codes \[([\s\d;]+)\]\.", text)
    check(body, "missing " + name)
    codes = [int(x) for x in body[1].split(";")]
    check(0 < len(codes) <= 320, "block count")
    check(all(0 <= n < 8192 for n in codes), "13-bit block overflow")
    return "".join(format(n, "013b")[::-1] for n in codes)


def sections():
    start, prev = 1000, None
    for i in range(1, 33):
        source = (ROOT / "proof" / f"BB6PairTrace{i:02}.v").read_text()
        header = re.search(r"segment (\d+)%nat (\d+)%nat input output = true", source)
        check(header, "missing segment")
        k, j = map(int, header.groups())
        end = start + 16384 * k + j
        check(end == 175_000_000 * i, "different visit count")
        before, after = decode(source, "input"), decode(source, "output")
        check(prev is None or prev == before, f"mismatch into section {i}")
        yield start, before, end, after
        start, prev = end, after


def warmup(word):
    # Reproduce #254's first 1,000 visits using one raw transition at a time.
    rows = runpy.run_path(str(ROOT / "tools" / "return.py"))["M254"].split("_")
    ones = set()
    q, head, v, steps = "A", 0, 0, 0
    while v < 1000 or head in ones:
        if head == -v-2:
            check(q == "E" and head not in ones, "unexpected frontier")
            v += 1
        check(head >= -v-2 and steps < 2_000_000, "warmup bound")
        row = rows[ord(q)-65]
        w, d, q = row[3:] if head in ones else row[:3]
        check(q != "-", "halted in warmup")
        if w == "1":
            ones.add(head)
        else:
            ones.discard(head)
        head += 1 if d == "R" else -1
        steps += 1
    check((q, head, v) == ("A", -76, 1000), "warmup state")
    check(all(i in ones for i in range(-1000, head)) and min(ones) == -1000,
          "warmup reserve")
    check(all((head+i in ones) == (s == "1") for i, s in enumerate(word)),
          "first input differs from the blank-tape simulation")
    return steps


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--for-replay", action="store_true")
    args = parser.parse_args()
    data = list(sections())
    steps = warmup(data[0][1])
    last = data[-1][-1]
    key = runpy.run_path(str(ROOT / "tools" / "return.py"))["KEY"]
    check(last.lstrip("1").startswith(key), "different return word")
    if args.for_replay:
        for _, _, visit, word in data:
            print(visit, word.lstrip("1"))
        return
    print(f"Visit 1,000 after {steps:,} transitions matches the first input.")
    print("All 31 internal joins agree. The 32 sections encode 5,599,999,000 visits.")
    print("The last output begins with", len(last)-len(last.lstrip("1")),
          "ones and then the 122-bit word.")
    print("This checks the joins only. Use Rocq to verify the sections themselves.")


if __name__ == "__main__":
    main()
