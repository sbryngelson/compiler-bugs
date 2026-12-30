# AMDGPU: a long branch with no free SGPR pair or VGPR crashes branch relaxation

| | |
|---|---|
| Issue | [llvm#257567](https://github.com/llvm/llvm-project/issues/257567) |
| PR | [llvm#257371](https://github.com/llvm/llvm-project/pull/257371), open; review requested 2026-12-30 |

When a branch is too far to reach directly, the backend needs a free SGPR pair to compute the target. If
there is none, and no free VGPR to save a pair in, `SGPRSpillBuilder` asks the register scavenger for an
emergency spill slot that was never registered. With assertions `llc` aborts. Without them it can write past
the end of the scavenger's list.

## Reproduce

No AMD hardware is needed. In `long-branch.ll`, `.space` puts the branch target out of range, and the two
attributes only limit the registers to keep the file short.

```
llc -mtriple=amdgpu9.0a-amd-amdhsa long-branch.ll -o /dev/null
```

| `llc` | result |
|---|---|
| `main` at `9df31eddf421`, with assertions | aborts: `did not find scavenging index`, `RegisterScavenging.h:82` |
| the same, with `.space 4` for `.space 131072` (a short branch) | compiles |
| the same commit with `patch.diff` | `error: ... in function f void (i32): no free SGPR pair or VGPR for a long branch`, exit 1 |

## The patch

`patch.diff` replaces the crash with an error. It does not make this code compile: branch relaxation runs
after the frame is laid out and after wait counts are inserted, so a live VGPR cannot be saved there.

## Released ROCm compilers

Run with `-mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a`; they do not know the triple above.

* **ROCm 5.6.0 to 6.4.2 say nothing about this bug.** Their `llc` segfaults on this file in the assembly
  printer, but it does so with the short branch too, so that is another crash.
* **ROCm 7.0.2, 7.1.1 and 7.2.0** exit 0. These are release builds without the assertion. An exit of 0 does not
  show that the code is right, and the output was not run.
