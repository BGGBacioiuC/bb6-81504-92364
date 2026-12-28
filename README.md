# BB(6) holdouts #231 and #254 never halt

Both machines run forever from the all-zero tape in state A. These are two separate representatives on the [25 December 2026 list of 465](https://wiki.bbchallenge.org/w/images/a/a3/BB6_holdouts_465.txt), numbered from 1. Neither can be a halting champion. Updating the community list is a separate step.

| Representative | bbchallenge ID | Transition table | Result |
|---|---:|---|---|
| #231 | [81504](https://github.com/ccz181078/busycoq/blob/d5319045253fda8ea513da0f3d668e98a7c6af0d/verify/Enumerate62Data.v#L14519) | `1RB1RA_0LC0RF_1LD1LC_1RE1LB_---0RA_1RF0RD` | **Non-halting** |
| #254 | [92364](https://github.com/ccz181078/busycoq/blob/d5319045253fda8ea513da0f3d668e98a7c6af0d/verify/Enumerate62Data.v#L8052) | `1RB1RA_1LC1RE_---0LD_1LE1LD_0RA0LF_1LF0LB` | **Non-halting** |

**Verification status**

Both blank-tape proofs passed a clean build with Coq 8.20.1. A separate local `coqchk` replay passed all [32 sections](verification/replay.csv), their dependencies, the joined proofs and the statement audit. [Verification details and logs](verification/README.md) include a negative test that changes one bit in the last section.

[BusyCoq PR #167](https://github.com/ccz181078/busycoq/pull/167) · [Identifier checks](verification/identifiers.md) · [Final Rocq theorems](proof/BB6Pair.v) · [Proof explained](ARGUMENT.md) · [Independent statement audit](audit/PairAudit.v) · [Verification record](verification/README.md)

```coq
M81504.nonhalt : ~ halts M81504.tm c0
M92364.nonhalt : ~ halts M92364.tm c0
```

## Why both run forever

After reflecting one machine and renaming its states, they process the same irregular word. One has an extra cell in a long stretch of ones, which acts as a reserve.

At visit **5,600,000,000**, the word begins with a particular pattern of **122 bits**. Starting from this pattern with at least one reserve cell, 50 visits restore all 122 bits, add 25 ones to the reserve and leave another 25 bits behind the pattern. The return works for *any* continuation of the tape. That last fact lets us apply it infinitely many times.

The long calculation proves that both blank tapes get there. The short argument proves that they cannot halt afterwards. The proof does not determine the value of BB(6).

![The 50 visits with one initial reserve cell. The same 122 bits return with 25 new bits behind them.](verification/return.svg)

## What this clears in the search

Both machines occur in [BusyCoq’s 28 December Stage 2 list](https://github.com/ccz181078/busycoq/blob/33eb6d91770f5379bb484701a3c634a0dd67cda8/verify/BB6Holdouts.v#L231-L254), at positions **224 and 247** counting from one. [PairStage2.v](audit/PairStage2.v) checks the exact entries, removes them and proves that **451** subtree obligations suffice in place of **453** under the same three separate decision premises. [See the precise scope and replay instructions](verification/stage2.md). This is a reduction of that specific snapshot. The upstream list has its own update process.

The [optional integration proof](audit/PairRoots.v) establishes BusyCoq’s exact `subtree_known` condition for both tables. Any added instruction would have to be reached before it could change the run. The two non-halting theorems rule out such a first visit. The condition therefore holds for the entire subtree of each machine.

`PairRoots.restore` proves that a list of obligations with these two strings filtered out suffices for the original list. Its remaining entries still have to be decided. [Integration and verification details](verification/README.md#checking-the-two-subtrees) are included.

## Verify

The [verification script](verify.sh) uses Coq 8.20.1 with `coqc`, `coq_makefile` and `coqchk`, plus Git, GNU Make and `shasum` or `sha256sum`. It fetches a clean pinned [BusyCoq base](https://github.com/ccz181078/busycoq/tree/d5319045253fda8ea513da0f3d668e98a7c6af0d/verify) into a temporary directory. No saved proof object, C++ executable or Python output is trusted.

```sh
git clone https://github.com/BGGBacioiuC/bb6-81504-92364.git
cd bb6-81504-92364
JOBS=2 sh verify.sh
```

The complete check is substantial. The 32 sections can run in parallel. Each output must match the next input. Every checkpoint is a claim for Rocq to verify. A native-enabled Coq build makes the compilation much faster. The separate `coqchk` pass uses VM conversion.

| Command | Scope |
|---|---|
| `sh verify.sh loop` | Check the short proof for arbitrary continuations after entry. This omits the long approach from blank. |
| `JOBS=2 sh verify.sh build` | Compile both complete proofs and the audit. |
| `JOBS=2 sh verify.sh full` | Default. Compile and separately recheck all modules for the two blank-tape theorems and statement audit. |
| `JOBS=2 sh verify.sh serial` | Compile, then run one recursive `coqchk` on the complete dependency graph. |

Each replay uses `native_cast_no_check` to defer conversion to the kernel at `Qed`. It cannot certify an incorrect equality. The independent recheck uses the VM. [Coq 8.20.1 documents the tactic here](https://rocq-prover.org/doc/V8.20.1/refman/proof-engine/tactics.html#coq:tacn.native_cast_no_check). The local loop theorem is closed under the global context. For the two full theorems, `Print Assumptions` lists only the built-in array and machine-integer types and operations. The [transcript](verification/assumptions.txt) records the exact output.

## Check the idea without installing Coq

Start with `python3 tools/find_return.py`. It searches the 33 stored boundaries for a repeat within 128 visits. The program finds the period, word length and growth without being given those answers. See [the search output](verification/discovery.txt).

The following Python checks examine the local rewrite in detail. The first stops on any attempted read past the supplied 122 bits.

```sh
python3 tools/return.py --verbose
python3 tools/test_return.py -v
```

The second command runs both tables one raw step at a time for five consecutive returns at four starting reserves. It checks every head position against the unknown part of the tape, then checks the exact output cells. These examples are a short regression test. Rocq proves the arbitrary-tail statement.

To inspect the 51 rows, including the initial configuration, run `python3 tools/return.py --csv`. Run `node tools/figure.js` to recreate the figure from those data.

A separate C++17 program stores the entire irregular word and replays #254 directly. It uses 12-cell blocks, so most boundaries differ from those in the 13-cell Rocq proof. It also checks the reflected transition table and compares both raw runs at visit 10,000. The compiler must support unsigned 128-bit integers, as Clang and GCC do.

```sh
c++ -O3 -std=c++17 tools/replay.cpp -o replay
./replay --short
```

For the complete run, use `./replay`. To compare its tape with the Rocq witnesses at all 32 boundaries as it goes, run the following instead. The simulator reads the expected bits solely for comparison.

```sh
python3 tools/inspect_traces.py --for-replay | ./replay --checkpoints
```

## Credits

BGGBacioiuC developed this proof with AI assistance. [Busy Beaver Challenge](https://bbchallenge.org/) and [BusyCoq](https://github.com/ccz181078/busycoq) provide the research setting and machine semantics.

[fractal-geometry-explorer](https://github.com/fractal-geometry-explorer/busy-beaver-explorer/pull/327) documented the relationship between the machines, the run of ones and the irregular word. The earlier studies of [#231](https://github.com/fractal-geometry-explorer/busy-beaver-explorer/blob/35e7da0b7913f8911acf6bb3b9395b928aa9a0ce/holdouts/1RB1RA_0LC0RF_1LD1LC_1RE1LB_---0RA_1RF0RD/README.md) and [#254](https://github.com/fractal-geometry-explorer/busy-beaver-explorer/blob/35e7da0b7913f8911acf6bb3b9395b928aa9a0ce/holdouts/1RB1RA_1LC1RE_---0LD_1LE1LD_0RA0LF_1LF0LB/README.md) supplied the comparison checkpoints. Google DeepMind's [Cryptids stack reductions](https://github.com/google-deepmind/cryptids/pull/57) give related descriptions of both machines. We applied the local-return idea used for [#403](https://github.com/ccz181078/busycoq/pull/166) to this different pair.
