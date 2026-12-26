# GCC OpenACC: ICE on a private whole allocatable array

**Status: FIXED UPSTREAM.** [GCC PR107227](https://gcc.gnu.org/bugzilla/show_bug.cgi?id=107227)
was filed 2022-10-12 against GCC 13.0. Jeffrey Law marked it RESOLVED FIXED
on 2026-12-26, citing [`r16-8571-g010618b8dcb732`](https://gcc.gnu.org/cgit/gcc/commit/?id=010618b8dcb732).
Bugzilla lists 16.1.0 and 17.0 as known to work (target milestone 16.0).

## Reproducer

`repro.f90` is the original whole-allocatable test from the report.
The original compile command (AMD MI210, gfx90a) was:

```sh
gfortran -foffload-options=-march=gfx90a -fopenacc repro.f90
```

The reported failure was an internal compiler error in `expand_oacc_for`
at `omp-expand.cc:7660`. The expected behavior is successful compilation.
NVHPC compiled this case successfully at the time of the report.

The separate array-section variant, `private(arr(1:10))`, was rejected
because OpenACC did not permit subarray specifications in private clauses
at the time; do not conflate this syntax issue with the whole-array ICE.

## Upstream fix and verification

[Comment 4 on the report](https://gcc.gnu.org/bugzilla/show_bug.cgi?id=107227#c4)
records an upstream pre/post-fix comparison: the original reproducer ICEd
before the fix and compiled after it. A follow-up execution-test patch
reported passing host fallback and NVPTX sm_89 cases.
The original AMD MI210 test has **not been independently re-run here**.

Related [PR93554](https://gcc.gnu.org/bugzilla/show_bug.cgi?id=93554) shares the ICE;
[PR124964](https://gcc.gnu.org/bugzilla/show_bug.cgi?id=124964) concerns a distinct
NVPTX wrong-answer issue with fully partitioned whole allocatable privates.
