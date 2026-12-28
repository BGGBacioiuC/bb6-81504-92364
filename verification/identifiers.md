# Identifying the two machines

Positions start at 1 in [mxdys’s list of 465 representatives](https://wiki.bbchallenge.org/w/images/a/a3/BB6_holdouts_465.txt) dated 25 December 2026. Other lists can have different numbers. The complete transition string is the identifier to compare.

| List position | bbchallenge ID | Transition string | Pinned BusyCoq source |
|---|---:|---|---|
| 231 | [81504](https://github.com/fractal-geometry-explorer/busy-beaver-explorer/blob/35e7da0b7913f8911acf6bb3b9395b928aa9a0ce/holdouts/1RB1RA_0LC0RF_1LD1LC_1RE1LB_---0RA_1RF0RD/README.md) | `1RB1RA_0LC0RF_1LD1LC_1RE1LB_---0RA_1RF0RD` | [Line 14519](https://github.com/ccz181078/busycoq/blob/d5319045253fda8ea513da0f3d668e98a7c6af0d/verify/Enumerate62Data.v#L14519) |
| 254 | [92364](https://github.com/fractal-geometry-explorer/busy-beaver-explorer/blob/35e7da0b7913f8911acf6bb3b9395b928aa9a0ce/holdouts/1RB1RA_1LC1RE_---0LD_1LE1LD_0RA0LF_1LF0LB/README.md) | `1RB1RA_1LC1RE_---0LD_1LE1LD_0RA0LF_1LF0LB` | [Line 8052](https://github.com/ccz181078/busycoq/blob/d5319045253fda8ea513da0f3d668e98a7c6af0d/verify/Enumerate62Data.v#L8052) |

On 28 December 2026, all 465 entries agreed in order with the [tracker dataset](https://denniskoshta.com/bbchallenge/bb6/holdouts.json) generated on 25 December. The [live tracker](https://denniskoshta.com/bbchallenge/bb6/) overlays GitHub activity on this dataset. Each of the two strings occurs once in the December list and once among the 16,491 initial roots in the pinned enumeration. Those 16,491 roots precede individual proofs and equivalences. Neither historical count reports how many machines remain open today.

## Reproduce the identification

The following runs with Python 3, curl and network access. The tracker snapshot can change after publication. This identification check has no role in the Rocq proof.

```python
from hashlib import sha256
import json
import re
from subprocess import check_output

def read(url):
    return check_output(["curl", "-fsSL", "--max-time", "30", url])

original = read("https://wiki.bbchallenge.org/w/images/a/a3/BB6_holdouts_465.txt")
assert sha256(original).hexdigest() == "1e58643868c838a43aee735ac785a605ba0aca67cf6a03a3168de6daaf743041"
rows = original.decode().splitlines()
assert len(set(rows)) == len(rows) == 465
snapshot = json.loads(read("https://denniskoshta.com/bbchallenge/bb6/holdouts.json"))
assert [(r["n"], r["tm"]) for r in snapshot["holdouts"]] == list(enumerate(rows, 1))
base = "d5319045253fda8ea513da0f3d668e98a7c6af0d"
data = read(f"https://raw.githubusercontent.com/ccz181078/busycoq/{base}/verify/Enumerate62Data.v")
assert sha256(data).hexdigest() == "08a94454f6c991f404d1a23827871ac799fb5bc69e998af739284d7390a0f63f"
roots = re.findall(r'"([A-FLR01_-]{41})"', data.decode())
assert len(roots) == 16491
for n in (231, 254):
    code = rows[n - 1]
    assert roots.count(code) == 1
    print(n, code)
```
