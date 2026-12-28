#!/usr/bin/env python3
"""Raw-step regression tests of the 50-visit return in both orientations.

These are finite examples. The universal statement is in audit/PairAudit.v.
No sweeps are skipped here. Both the head and the cells have fixed coordinates.
"""
import runpy
import unittest
from pathlib import Path

if __package__:
    from . import find_return
else:
    import find_return

ref = runpy.run_path(str(Path(__file__).with_name("return.py")))
KEY, ADDED = ref["KEY"], ref["ADDED"]


class RawReturn(unittest.TestCase):
    def run_example(self, machine, orientation, initial, extra, copies):
        rows = machine.split("_")
        table = {}
        for letter, row in zip("ABCDEF", rows):
            for bit in (0, 1):
                write, direction, dest = row[3*bit:3*bit+3]
                if dest != "-":
                    table[letter, bit] = int(write), (1 if direction == "R" else -1), dest
        head, state = 0, initial
        ones = {orientation * x for x in range(-1-extra, 0)}
        ones.update(orientation * x for x, bit in enumerate(KEY) if bit == "1")
        for j in range(copies):
            reserve = 1 + extra + 25*j
            # The first unknown cell is just past the initial 122 input bits.
            # With each repetition, the old 25-bit output is also off limits.
            boundary = -25*j + len(KEY)
            farthest = -1
            clocks = 18_933 + 100*(reserve-1)
            for _ in range(clocks):
                offset = orientation * head
                if offset >= boundary:
                    self.fail(f"read beyond K at {offset}")
                farthest = max(farthest, offset)
                bit, move, state = table[state, int(head in ones)]
                if bit:
                    ones.add(head)
                else:
                    ones.discard(head)
                head += move
            self.assertEqual(farthest, boundary-1)
            x = -25*(j+1)
            self.assertEqual((head, state), (orientation*x, initial))
            expected = {orientation * i for i in range(x-reserve-25, x)}
            expected.update(orientation * (x+i)
                            for i, bit in enumerate(KEY+ADDED*(j+1)) if bit == "1")
            self.assertEqual(ones, expected)

    def test_both_tables(self):
        for name, direction, state in (("M254", 1, "A"), ("M231", -1, "C")):
            for extra in (0, 1, 23, 511):
                with self.subTest(machine=name, extra=extra):
                    self.run_example(ref[name], direction, state, extra, 5)

    def test_unknown_last_cell(self):
        with self.assertRaisesRegex(ValueError, "unknown|known word"):
            ref["period"](KEY[:-1])

    def test_discovery(self):
        table = find_return.rules()
        last = list(find_return.sections())[-1][-1].lstrip("1")
        self.assertIsNone(find_return.detect(table, last, 49))
        self.assertIsNone(find_return.detect(table, last[:121], 50))
        self.assertEqual(find_return.detect(table, last, 50), (50, 1, 25, KEY, ADDED))
        self.assertEqual(find_return.detect(table, last[:122], 50),
                         (50, 1, 25, KEY, ADDED))

    def test_reflection(self):
        ref["mirror"]()


if __name__ == "__main__":
    unittest.main()
