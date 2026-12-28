# Checking the two BB(6) proofs

Both final statements compiled with Coq 8.20.1 and OCaml 4.14.2 against [BusyCoq at d531904](https://github.com/ccz181078/busycoq/tree/d5319045253fda8ea513da0f3d668e98a7c6af0d). All checks described here were local. A fresh rebuild by another contributor is welcome.

[The proof](../proof/BB6Pair.v) starts from BusyCoq’s `c0`. [PairAudit.v](../audit/PairAudit.v) checks the initial state A, the two infinite blank sides, the scanned zero, both machine strings and all 24 table entries against literal instructions. It derives both non-halting statements with the machine strings and initial tape written out. In [BusyCoq’s semantics](https://github.com/ccz181078/busycoq/blob/d5319045253fda8ea513da0f3d668e98a7c6af0d/verify/TM.v#L202-L217), halting means reaching an undefined instruction in finitely many steps.

## Assumptions

[The exact output](assumptions.txt) starts with `Print Assumptions M81504.nonhalt` and `Print Assumptions M92364.nonhalt`. Then come the audit’s normalized return, the two `Check` statements, the local `forever` theorem and the literal blank-tape restatements.

* The short return and `Twins.forever` are closed under the global context.
* For both full theorems Coq prints the heading `Axioms:` and ten built-ins. Four are declared with `Primitive` in `theories/Array/PArray.v` (array, make, get, set) and six in `theories/Numbers/Cyclic/Int63/PrimInt63.v` (int, add, eqb, lsl, lsr, land). None is a user-supplied proposition. The library used for this check is under `coqc -where`.
* The proof files introduce no `Axiom`, `Admitted` or disabled guard check. The 32 sections ask the kernel to compare each computed Boolean with true. The cast tactic used here delays conversion to `Qed`. The [Coq 8.20.1 reference](https://rocq-prover.org/doc/V8.20.1/refman/proof-engine/tactics.html#coq:tacn.native_cast_no_check) describes this behavior.

## Replay coverage

A fresh run needs Git, GNU Make, a SHA-256 command and Coq 8.20.1. From the repository root, `JOBS=2 sh verify.sh full` fetches the pinned dependency into a temporary directory, builds it, compiles the 37 sources in `proof/` and the statement audit, then rechecks them. No precompiled proof, simulator result or network service is needed to validate a checkpoint once BusyCoq is available. The [manifest](../SHA256SUMS) checks the shipped source files.

The local recheck used the following split. It covers the imported modules before the two final checks. `audit/Pair.make` implements the same split.

1. Recursively run `coqchk -silent -bytecode-compiler yes -Q . BusyCoq BusyCoq.BB6PairEnds`. This includes the loop, table generator, soundness lemmas and BusyCoq imports.
2. Run the same recursive command separately for each of `BB6PairTrace01` through `BB6PairTrace32`. Every long conversion runs again using the VM. The warning about disabled native compilation is expected in these checks.
3. Check `BB6Pair` and `PairAudit` in that order using `-norec`. This option checks the named module and skips the imports checked in the previous steps. All 38 local proof object hashes must still agree. For one recursive invocation on the whole dependency graph use `JOBS=2 sh verify.sh serial` instead.

The [clean build](logs/clean-compilation.txt) passed with two workers in 2,723.49 seconds elapsed, using 4,480.91 CPU seconds. The separate VM recheck of all 32 sections is in progress. [The Stage 2 application](stage2.md) uses the newer list.

## Checking the two subtrees

[PairRoots.v](../audit/PairRoots.v) is an optional additional proof. It uses [the actual predicate in Enumerate62Proof.v](https://github.com/ccz181078/busycoq/blob/d5319045253fda8ea513da0f3d668e98a7c6af0d/verify/Enumerate62Proof.v#L228-L230) and the existing [child_nonhalt](https://github.com/ccz181078/busycoq/blob/d5319045253fda8ea513da0f3d668e98a7c6af0d/verify/Enumerate.v#L328-L338) lemma. The generic reduction takes a list and a theorem over that list, so no search enumeration is repeated. The two concrete roots satisfy `subtree_known` unconditionally. The remaining list still needs proofs.

To verify this part as well, run these steps from the repository root with a fresh BusyCoq checkout. The last line performs a single recursive check including the 32 expensive sections.

```sh
set -e
here="$PWD"
work=$(mktemp -d)
git -C "$work" init -q
git -C "$work" fetch -q --depth=1 https://github.com/ccz181078/busycoq.git d5319045253fda8ea513da0f3d668e98a7c6af0d
git -C "$work" checkout -q --detach FETCH_HEAD
cd "$work/verify"
make Makefile.coq
make -f Makefile.coq -j1 Individual62.vo Enumerate62Proof.vo
cp "$here"/proof/*.v "$here"/audit/Pair.make "$here"/audit/PairRoots.v .
make -f Pair.make -j2 BB6Pair.vo
coqc -q -Q . BusyCoq PairRoots.v
coqchk -silent -bytecode-compiler yes -Q . BusyCoq BusyCoq.PairRoots
```

The local check compiled `PairRoots.v` and inspected [its assumptions](subtrees.txt). It checked `Enumerate62Proof` recursively and used `-norec` for `PairRoots` with the already built `BB6Pair` dependency.

## Independent tests

* [The Python report](return.txt) checks the 50-visit return with an unknown continuation. [The joins](joins.txt) start with a raw simulation from blank through the first 1,000 visits and compare adjacent encoded boundaries. These tests alone cannot establish reachability from blank through all 32 sections.
* [The separate simulator](../tools/replay.cpp) stores the full irregular word, uses the unreversed #254 transition table and checks the mirrored #231 run directly for the first 10,000 visits. The later #231 times use the one-cell difference. [Recorded values](full-word.txt) are diagnostics.
* [PairAudit.v](../audit/PairAudit.v) contains negative tests for unknown cells, exhausted fuel, insufficient reserve, a truncated word and mismatched endpoints. In a separate [negative test](rejected.txt), a proposed trace replacing a block of ones by zeros without moving was rejected at `Qed`.
