# Metal on M5 Pro: a thread array element stored in the last pass of a loop is read stale after the loop

Hardware: Apple M5 Pro (Mac17,8). macOS 27.3 (26C62) and 27.3.1 (26C91), both affected.
Xcode 27.2 beta (27B5028f), `Apple metal version 32023.922 (metalfe-32023.922.3)`.

**Status: OPEN.** Filed with Apple 2026-12-27 as FB26146916 (Feedback Assistant reports are not public).

```metal
int a[4] = {-1, -1, -1, -1};
for (uint i = 0; i < 16; ++i) x[t * 16 + i * 65536] = t; // device stores: memory traffic
for (int c = 0; c < P[0]; ++c) a[c] = P[1];              // P[0] is 3
int e = 0;
if (P[2]) e = far(a, P[2]);                              // P[2] is 0: never called
out[t] = a[2] + e;                                       // must be P[1]; many threads write -1
```

**Wrong results, silently.** `a` is the thread's own array and every index is in bounds, yet some threads read the
value `a[2]` had before the loop.

## Reproducer

`./repro.sh` builds and runs `stale_read.mm` (self-contained, about 3 seconds). Exit status 1 means wrong numbers.

```
Apple M5 Pro, macOS Version 27.3.1 (Build 26C91)
    first: launch 0, thread 0: -1, must be 100
1. the kernel: 7254 of 7254 launches wrong; 35.2% of all threads, 10456144 wrong numbers, 10456144 of them -1
2. a threadgroup_barrier between the loop and the read: 0 of 7283 launches wrong; 0.0% of all threads, 0 wrong numbers, 0 of them -1
3. without the 16 stores to the buffer: 0 of 7821 launches wrong; 0.0% of all threads, 0 wrong numbers, 0 of them -1
```

Five earlier runs on 27.3.1: 37,484 of 37,484 launches wrong; 0 of 37,517 with the barrier; 0 of 39,863 without
the stores.

## What it takes

- Memory traffic at the same moment. Here the kernel's own 16 device stores make it; in a smaller kernel without
  them, memory work on another command queue does the same.
- The element stored in the last pass of the loop. Elements stored in earlier passes were never wrong.
- A real function call left in the kernel after compilation, in every case seen so far. It need not be executed.
  `far` is recursive so that it cannot be inlined.
- Little work between the loop and the read. With more arithmetic in between fewer threads are wrong, down to none,
  as if the last store were still on its way and the read did not wait for it.

API validation reports nothing and the result is still wrong. With shader validation also on, the fault was not seen.

Whether the compiler or the hardware is at fault is not known.

## Workaround

Leave no real call in the kernel. In the solver one function was called from two places, one for each sign of a
face normal, and was not inlined. Swapping the arguments first and calling it once removed the call and the fault,
at no measurable cost:

```cpp
// before: f = s > 0 ? flux(b, a) : flux(a, b);
const bool swap = s > 0;
f = flux(swap ? b : a, swap ? a : b);
```

This relies on what the compiler does today, so check again after an Xcode or macOS update. Unrolling the loop also
worked, 13% slower on that solver. A `threadgroup_barrier` works in the reproducer, but only where every thread of the
group reaches it.

## Found in

A finite-volume flow solver's Metal backend: a 1D nozzle test and general-geometry 3D runs went to NaN on the M5 Pro
and not on an M1 Pro.
