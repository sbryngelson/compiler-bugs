# nvfortran `-mp=gpu -O2`: `target update` of an array section transfers the whole array

Compiler: nvfortran 24.5, 25.5, 25.11, 26.3 and 26.11 (the newest tried), all affected. A100 (cc80), driver 620.70.
`-O0` and `-O1` are correct; `-O2` and `-O3` are not. OpenACC (`-acc -O3`) is correct.

**Status: REDUCED, NOT FILED.** Found 2026-12-13.

```fortran
subroutine xchg(dir)                    ! module m; buf is a declare-target allocatable
    ...
    hi = int(nt, 8)*buffer_count - 1    ! nt counted from bc(:), buffer_count = counts(dir)
    !$omp target update from(buf(0:hi))
end subroutine xchg
```

`-Minfo=mp` reports `Generating update from(buf(0:hi))` at every level, but at `-O2` and above each update
moves all of `buf`. A performance bug wherever a large buffer is staged a section at a time.

## Reproducer

`./repro.sh` builds `repro.f90` at `-O0` to `-O3`, plus `repro_acc.f90` (the same code with OpenACC directives),
runs each under Nsight Systems and prints the device-to-host transfers. Needs one NVIDIA GPU; `nsys` comes with
the HPC SDK.

```
== nvfortran 26.11-0
   correct: 7.2 MB in 3 copies, 0.8 to 4 MB each; whole array: 26.76 MB in 3 copies, 8.92 MB each
   OpenMP  -O0: 7.200 MB in 3 copies, 0.800 to 4.000 MB each
   OpenMP  -O1: 7.200 MB in 3 copies, 0.800 to 4.000 MB each
   OpenMP  -O2: 26.760 MB in 3 copies, 8.920 to 8.920 MB each
   OpenMP  -O3: 26.760 MB in 3 copies, 8.920 to 8.920 MB each
   OpenACC -O3: 7.200 MB in 3 copies, 0.800 to 4.000 MB each
```

Identical on 24.5, 25.5, 25.11 and 26.3 (2026-12-14).

The reproducer measures bytes rather than checking values because the bug is sensitive to the code around the
update. In this file at -O3 (25.11):

| change | transfer |
|---|---|
| none: `hi` a local computed in the routine | **whole array** |
| `hi` a compile-time constant | **whole array** |
| `hi` a dummy argument (`intent(in)` or `intent(out)`) | section |
| plus a `target teams` kernel writing `buf` and the caller checking `buf` on the host after each call | host values past the section unchanged (25.11, 26.11) |

An earlier version that checked the host copy (device 2, host 1, expect `buf(hi+1:)` still 1) caught the
clobber on 24.5 to 26.3 but not on 26.11, so the whole array really is written back to the host, past the section.

## Workaround

Pass the bound to a routine that does only the update:

```fortran
subroutine s_stage_host(hi)
    integer(8), intent(in) :: hi
    !$omp target update from(buf(0:hi))
end subroutine s_stage_host
```

With `xchg` calling it, -O2 and -O3 transfer the section on 25.11 and 26.11. Not yet checked in MFC, where inlining
could undo it. Writing the section as `buf(:hi)`, or updating the whole array, does not help.

## Found in

MFC (<https://github.com/MFlowCode/MFC>), `src/common/m_mpi_common.fpp`, the halo exchange's host staging
(`GPU_UPDATE(host='[buff_send(0:hi)]')`, `device='[buff_recv(0:hi)]'`, taken when MPI is not GPU-aware).
[MFC#2573](https://github.com/MFlowCode/MFC/pull/2573) (2026-12-01) doubled `buff_send`/`buff_recv` to hold both
sides of a direction. With this bug every staging copy then moved 8.92 MB instead of 4.46 MB, one-sided exchanges
included, though the MPI traffic was unchanged. Measured on 2 A100s (NVHPC 25.11, 2 ranks, 40 steps): 15.2 GB of
host-device copies against 8.8 GB before #2573, and grind time +14.7% (`igr`) and +3.4% (`5eq_rk3_weno3_hllc`).
MFC's CI benchmark lanes with OpenMP on H200 and V100 slowed 3-9% (`igr` about 18%); the OpenACC lanes did not.
