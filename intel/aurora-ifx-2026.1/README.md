# ifx / IGC / Aurora reproducers from the MFC port

These are minimal standalone programs, one per problem found while porting MFC to ALCF Aurora (Intel Data Center GPU Max 1550, "PVC") with ifx OpenMP offload. Each file's header comment says what goes wrong, which workarounds help, and where MFC hit it.

**Toolchain:** oneAPI 2026.1.0 (`ifx (IFX) 2026.1.0 20260617`), the default Aurora module set, and mpich 5.0.0 (aurora_test). The MFC fixes are in MFlowCode/MFC#2624.

**To run them:**

```bash
source /path/to/MFC/mfc.sh load -c aurora -m g    # or: module reset (oneapi + mpich)
./build.sh 2>&1 | tee build.log                   # login node: builds all; compile/link failures print here
qsub job.sh                                       # one debug-queue node: runs the runtime cases, writes job.out
```

`build.log` and `job.out` in this directory are from the runs on 2026-12-07.

| # | Problem | Kind | Who is at fault | Status in MFC |
|---|---|---|---|---|
| 01 | IGC miscompiles runtime-sized local arrays in device routines (wrong answers / Inf) | **wrong code** | IGC bug | `FIXED_BOUNDS` on Intel GPUs |
| 08 | ICE (segfault) when a declare-target routine that calls `matmul` is inlined into a target region | **ICE** | ifx bug | products written out |
| 06 | Host I/O reached from a kernel: compiles, then device link dies in llvm-spirv with no source location | bad diagnostic | ifx bug | NaN check in halo kernels skipped on GPU |
| 09 | Warning #8627 says `target update from` is ignored for INTENT(IN) dummies; it is not | wrong warning | ifx bug | warning ignored |
| 03 | `defaultmap(firstprivate:...)` rejected (#9061) | missing feature | ifx (OpenMP 5.0 feature) | AMD-style directive for ifx |
| 04 | `declare target device_type(any)` without enter/to rejected (#9147) | strictness | arguably OpenMP 5.2 | clause dropped for ifx |
| 07 | `!$omp dispatch` statement must be exactly `x = f(...)`; error text doesn't say so (#8989) | unclear diagnostic | OpenMP rule | plain assignment |
| 02 | `bind(teams,parallel)` is a syntax error (#5082) | non-standard input | MFC (NVHPC extension) | not used for ifx |
| 05 | Duplicate variable in a map list (#8327) | non-standard input | MFC | duplicate removed |
| 10 | ifx's default `-fp-model=fast` moves GPU results much more than CPU results | behavior | by design | `-fp-model=precise` for Intel offload |
| 11 | `MPI_TAG_UB` is 2^18-1 on Aurora's MPICH and cannot be raised | platform limit | none (legal) | AMR tag generations fit `MPI_TAG_UB` |

## Results

Compile-time cases (02–08): see `build.log`. GPU cases, from `job.out` (one Aurora node, 2026-12-07):

| # | build | result |
|---|---|---|
| 01 | JIT `-O2` | max \|gpu-host\| = **Infinity** |
| 01 | AOT `-device pvc`, `-O2` | **Infinity** |
| 01 | AOT, IGC optimization off (`-options -cl-opt-disable`) | 1.1e-15 |
| 01 | `-O0` | 6.7e-16 |
| 01 | constant bounds (`vla_const.f90`), `-O2` | 1.1e-15 |
| 09 | after `target update from` on an INTENT(IN) dummy | `1 2 3 4`: copied, despite warning #8627 |
| 10 | default (`-fp-model=fast`) | max relative \|gpu-host\| = 2.2e-12 |
| 10 | `-fp-model=precise` | 0 (bitwise equal) |
| 11 | `MPI_TAG_UB`, plain and with `MPIR_CVAR_CH4_OFI_TAG_BITS=24` | 262143 both times |

## Not included

- **JIT cost:** `spir64` builds recompile every kernel at each launch, about 5.5 minutes for MFC's simulation binary. This is expected behavior, not a bug. Use AOT: `-fopenmp-targets=spir64_gen -Xopenmp-target-backend "-device pvc"`.
- **oneMKL DFTI offload from Fortran:** needs `ENABLE_OMP_OFFLOAD=ON` and `MKL_INTERFACE=lp64` before `find_package(MKL)`, and `include "mkl_dfti_omp_offload.f90"`. This is configuration; 07 covers the `dispatch` pitfall.
- **llvm-spirv core dumps:** these happened during bisection experiments that linked device objects built at different optimization levels into one binary. Not pursued.
- **ICE "Ref module: ffe_ppd.c":** it followed the #9061 error (03) in MFC's `m_chemistry` and went away with that error. The 03 reproducer does not trigger it.
