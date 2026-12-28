#!/bin/sh
# Build the proof in a fresh pinned BusyCoq checkout. No saved .vo is used.
set -eu
unset COQPATH
mode=${1:-full}
case "$mode" in
  loop|build|full|serial) ;;
  *) echo 'Usage: sh verify.sh [loop|build|full|serial]' >&2; exit 2 ;;
esac
jobs=${JOBS:-2}
case "$jobs" in ''|*[!0-9]*|0*) echo 'JOBS must be a positive integer' >&2; exit 2;; esac
here=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
base=d5319045253fda8ea513da0f3d668e98a7c6af0d
repo=https://github.com/ccz181078/busycoq.git
coqc --version
echo "Mode $mode, workers $jobs, BusyCoq $base"
cd "$here"
if command -v shasum >/dev/null 2>&1; then
  shasum -a 256 -c SHA256SUMS
else
  sha256sum -c SHA256SUMS
fi
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
git init -q "$work/tree"
cd "$work/tree"
git fetch -q --no-tags --depth=1 "$repo" "$base"
git -c advice.detachedHead=false checkout -q --detach "$base"
test "$(git rev-parse HEAD)" = "$base"
cd verify
if ! (make Makefile.coq && make -f Makefile.coq -j1 Individual62.vo) >"$work/build.log" 2>&1; then
  cat "$work/build.log" >&2
  exit 1
fi
cp "$here"/proof/*.v "$here/audit/PairAudit.v" "$here/audit/Pair.make" .
echo "Starting $mode"
make -f Pair.make -j"$jobs" "$mode"
case "$mode" in
  loop) echo 'PASS. Checked the local return only. This does not prove reachability from blank.' ;;
  build) echo 'PASS. Compiled both blank-tape theorems and the statement audit. No separate coqchk pass requested.' ;;
  full|serial) echo 'PASS. Independently rechecked both non-halting proofs from blank.' ;;
esac
