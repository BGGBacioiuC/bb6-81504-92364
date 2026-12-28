# Applying both proofs to the 28 December Stage 2 list

[BusyCoq revision 33eb6d9](https://github.com/ccz181078/busycoq/commit/33eb6d91770f5379bb484701a3c634a0dd67cda8) introduced a list of 453 residual subtrees and a separate premise, [IncrementDecided](https://github.com/ccz181078/busycoq/blob/33eb6d91770f5379bb484701a3c634a0dd67cda8/verify/BB6Increment.v#L7-L18), about three other machines. The updated reduction takes [the upstream Stage 2 theorem](https://github.com/ccz181078/busycoq/blob/33eb6d91770f5379bb484701a3c634a0dd67cda8/verify/BB6Stage2.v#L10) as an explicit argument.

| 25 Dec position | ID | 28 Dec position | Zero-based index | Stage 2 source |
|---|---:|---:|---:|---|
| 231 | 81504 | 224 | 223 | [BB6Holdouts.v line 231](https://github.com/ccz181078/busycoq/blob/33eb6d91770f5379bb484701a3c634a0dd67cda8/verify/BB6Holdouts.v#L231) |
| 254 | 92364 | 247 | 246 | [BB6Holdouts.v line 254](https://github.com/ccz181078/busycoq/blob/33eb6d91770f5379bb484701a3c634a0dd67cda8/verify/BB6Holdouts.v#L254) |

[PairStage2.v](../audit/PairStage2.v) imports the actual list and defines `after_pair` by filtering out only these two exact strings. It proves their positions, both `Known` obligations, the two list lengths, and the fact that the three separate entries remain unchanged. The two non-halting results are unconditional. To apply the list reduction, the upstream theorem and its three separate decisions remain necessary.

```coq
PairStage2.from_stage2 :
  (IncrementDecided -> FinalCorrect) ->
  IncrementDecided -> Correct PairStage2.after_pair
```

In a checkout with the full verified enumeration already compiled, the application is `PairStage2.from_stage2 BB6Stage2.bb6_from_stage2`. We checked the implication above and the published list locally. We did not rerun the full Stage 1 and Stage 2 enumeration. [Local output](stage2.txt) includes the statement and assumptions.

## Replay the implication

From the repository root, using Coq 8.20.1 with native compilation available

```sh
set -e
here="$PWD"
work=$(mktemp -d)
git -C "$work" init -q
git -C "$work" fetch -q --depth=1 https://github.com/ccz181078/busycoq.git 33eb6d91770f5379bb484701a3c634a0dd67cda8
git -C "$work" checkout -q --detach FETCH_HEAD
cd "$work/verify"
make Makefile.coq
make -f Makefile.coq -j1 Individual62.vo Enumerate62Proof.vo
cp "$here"/proof/*.v "$here"/audit/Pair.make "$here"/audit/PairStage2.v .
make -f Pair.make -j2 BB6Pair.vo
for f in S2Core BB6Increment BB6Holdouts PairStage2; do
  coqc -q -Q . BusyCoq -w -deprecated-native-compiler-option -native-compiler no "$f.v"
done
coqchk -silent -bytecode-compiler yes -Q . BusyCoq BusyCoq.PairStage2
```

The final command is a serial, recursive recheck. For the local check we reused the already compiled dependencies where the source files matched byte for byte, rechecked `BB6Holdouts` recursively, and checked `PairStage2` with `-norec`. The main proof has a [separate verification record](README.md).
