# Why the same return proves both machines run forever

## What counts as a visit

Use the orientation of #254. The head is in state A on the first zero following a stretch of `N` ones. All cells farther left are blank. Let `W` start at the zero under the head and extend toward the right. A visit means returning to this position after traversing the stretch of ones, including any extra initial ones that can be absorbed into the stretch. The first visit is numbered 1.

When D heads back into `N` ones, it crosses those ones, writes one more, takes an E step on the next blank and returns in A over the `N+1` ones. This costs `2N+3` raw transitions before any additional normalization. Other states can consume some of those ones. Repeating the sweep alone would be insufficient to establish safety.

For #231, read the picture from right to left and replace A with C at this boundary. The proof uses this orientation internally.

## Finding a candidate

A repeated patch of tape only helps if it contains everything the machine needed to read. [The small search](tools/find_return.py) starts at each stored boundary. It measures how far into the input the head went, the minimum number of reserve cells needed and the net change in reserve. The sweep rule is specific to these machines.

Suppose the run used the first `h` bits of the word. At a new visit we require the head to be at or to the left of its original location in #254's orientation, all `h` bits to agree with the original input, and the reserve to have grown or stayed the same. The intervening output bits become part of the next unknown continuation. Nothing farther away needs to be remembered.

The saved boundaries were chosen after the original discovery. The small search reconstructs the candidate at the last boundary without being supplied the period or the strings below. The other boundaries do not match within its 128-visit limit. This finite search cannot establish an earliest occurrence.

## The finite word that closes the argument

Read these strings from the edge of the reserve into the irregular word.

```text
K = 01010101001101110101010111010011101001011010111101110100111101010101100101101101001110101010110101010011011111101001110100
P = 1010110111010011101001101
```

For any extra reserve `b ≥ 0` and any infinite continuation `X`, the following transformation takes 50 visits. The head is in A on the first bit of `K` on both lines in #254's orientation.

```text
0∞  1^(1+b)    [A] K     X
0∞  1^(26+b)   [A] K P   X
```

There are 122 bits in `K` and 25 in `P`. Each return puts another copy of `P` behind `K` and adds 25 ones to the reserve. Take the next continuation to be `P X` and the next extra reserve to be `b+25`. This gives another legal return, forever. The continuation is arbitrary, so the proof also covers tape that was written long before the first return. It does not need the whole tape to repeat.

[The 50 visits](verification/return.svg) below show the minimum starting reserve. The first and last lines have the same 122 leading bits.

![The 122 bits return after 50 visits. The reserve grows from 1 to 26, with 25 additional bits after K.](verification/return.svg)

The small [Python checker](tools/return.py) simulates all individual transitions inside the explicit word and accounts for the uniform sweeps separately. It stops with an error on any attempted read past the supplied bits. At this phase, supplying only the first 121 bits makes it reject. The checker counts `18,933 + 100b` raw steps for the return. The Rocq theorem uses positive progress and has no timing assumption.

In fixed tape coordinates the head ends 25 cells to the left of where it began for #254, or 25 cells to the right for #231. The new `P` sits exactly between the restored `K` and the old continuation. [The raw-step tests](tools/test_return.py) check this layout for five successive returns on each table at four starting reserves. Each new return treats all the earlier copies of `P` as part of the unknown tape.

## The proof inside Rocq

[BB6PairLoop.v](proof/BB6PairLoop.v) uses the semantics of #231. At a visit, processing the three fixed bits `010` reaches a cut with C facing into the remaining word and a zero separator before the ones. The reserve there has two more cells than at the visit.

`Twins.scan_ok` proves the raw steps represented by each recursive scan, for any tape on the opposite side. A completed scan reports one of three states. The three successful updates of the reserve at the cut are as follows.

| Return state | Change in reserve | Occurrences during the return |
|---|---:|---:|
| A | −2 | 22 |
| F | −1 | 31 |
| D | +2 | 50 |

Starting with three cells at the cut, the 103 updates keep the reserve at least one and end at 28. Each D update crosses the far end of the run once. `Twins.local_return` evaluates the word and reserve with an unknown tail. `Twins.loop` generalizes the result to all tails and all extra reserve. `Twins.forever` uses the positive-progress principle to exclude halting. The [statement audit](audit/PairAudit.v) also proves `PairAudit.normalized`, the rewrite at the exact visit boundary drawn above, and checks the three counts in the table.

## Proving that the blank tapes reach this word

The transition tables match after reflection and a state permutation.

| #254 | A | B | C | D | E | F |
|---|---|---|---|---|---|---|
| Reflected state in #231 | C | D | E | A | B | F |

This symmetry was described in [busy-beaver-explorer](https://github.com/fractal-geometry-explorer/busy-beaver-explorer/pull/327). The two machines start in different states under the permutation. `Twins.symmetry` checks both directions, and `seed254` and `seed231` give the two exact blank-tape setups. After 9 and 14 raw steps respectively, the cut has the same blank word and reserves 3 and 4.

The first visit precedes the cut in both seeds. The short evaluator performs 1,757 updates containing 998 D returns, followed by the scan and climb that reach the first stored boundary at visit 1,000. Its verified lower bound is 512 ones. The extra one on #231 is covered by the same general statement at every boundary.

The remaining 5,599,999,000 visits are split into 32 independently checked sections. Section 1 ends at visit 175,000,000. Each subsequent section advances another 175,000,000 visits.

1. [BB6PairEngine.v](proof/BB6PairEngine.v) computes first exits for blocks of 13 cells from each entry state and direction. There are 12 × 8,192 possible inputs. Each block index carries a proof that it comes from a 13-bit word. Every accepted table entry is audited against the single-step semantics. An uncomputed entry rejects.
2. [BB6PairSound.v](proof/BB6PairSound.v) proves that a successful section really advances the machine. The checker keeps at most 320 explicit blocks and 512 guaranteed reserve cells after each full group of 16,384 visits. Dropped bits become arbitrary, and extra reserve is universally quantified. Underflow, unknown input, insufficient fuel and a different proposed endpoint all reject.
3. [BB6PairEnds.v](proof/BB6PairEnds.v) connects the blank starts to the first input. It also removes any explicit leading ones from the final output and checks that the next 122 bits are exactly `K`.
4. [BB6Pair.v](proof/BB6Pair.v) composes all 32 implications. The output of each section is definitionally the input of the next. The first input is checked from blank, and the final one is inside the invariant.

The proof establishes entry by visit 5,600,000,000. It makes no claim that this is the earliest entry.

## Separate measurements

The optional [C++ program](tools/replay.cpp) stores the entire irregular word and runs the original #254 transitions. It checks both machines directly, one cell at a time, through the initial comparison at visit 10,000. After that it uses the one-cell difference to report the #231 clock. These figures are useful diagnostics. The proof does not take them as hypotheses.

| Representative | Visit | Ones in the reserve | Raw steps at the normalized word |
|---|---:|---:|---:|
| #254 | 5,600,000,000 | 5,374,742,393 | 30,124,308,962,791,290,687 |
| #254 | 5,600,000,050 | 5,374,742,418 | 30,124,309,500,265,548,820 |
| #231 | 5,600,000,000 | 5,374,742,394 | 30,124,308,973,991,290,690 |
| #231 | 5,600,000,050 | 5,374,742,419 | 30,124,309,511,465,548,923 |

For comparison with the earlier explorer logs, subtract `N−1` from the normalized step count at each visit. The earlier clock is measured one step into the return across the reserve.
