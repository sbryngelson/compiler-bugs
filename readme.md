## Compiler Bug Reproducers

Minimal reproducers, mostly Fortran, for compiler bugs hit by HPC workloads, mostly from
[MFC](https://github.com/MFlowCode/MFC), across AMD, Apple, Cray, GNU, Intel and NVIDIA toolchains. Each directory has
its own README with the full analysis; this page is only an index.

### AMD — amdflang / flang OpenMP offload (MI250X, MI300X, MI355X)

| case | upstream | downstream | state |
|---|---|---|---|
| [derived-type-mapper-hang](amd/derived-type-mapper-hang) | [llvm#209645](https://github.com/llvm/llvm-project/pull/209645) (**merged**) | [ROCm#3385](https://github.com/ROCm/llvm-project/issues/3385) | **fixed in [AFAR 24.4.0](#afar-2440-2026-11-11)** at the MFC level and by the reproducer ([re-run](#re-run-on-afar-2440-2026-11-19): no `defaultmap`, finishes in 0.29 s): MFC's six AMR fine-IB ghost-point kernels run without the `defaultmap(present:allocatable)` workaround (Frontier MI250X, 2026-11-19: 106 AMR tests, 19 with IBM, and 114 IBM tests pass, as fast as with it), dropped in [MFC#2303](https://github.com/MFlowCode/MFC/pull/2303). ROCm#3385 can be closed. Earlier: **merged**; in [AFAR 24.3.0](#afar-2430-2026-09-17) (not yet re-run there) |
| [openmp-module-gpu-triple](amd/openmp-module-gpu-triple) | [llvm#211138](https://github.com/llvm/llvm-project/pull/211138) (**merged**) | — | **merged** |
| [flang-array-coor-nuw-poison](amd/flang-array-coor-nuw-poison) | [llvm#198014](https://github.com/llvm/llvm-project/pull/198014) | [ROCm#3471](https://github.com/ROCm/llvm-project/issues/3471) | on 24.4.0 (and 24.3.0) the stride multiply is `mul nsw` and the address `getelementptr nusw`, with no `nuw`, and a slice test prints correct values ([re-run](#re-run-on-afar-2440-2026-11-19)); IR-level only, since no standalone runtime reproducer exists and MFC no longer has the pattern. Earlier: fixed upstream; in [AFAR 24.3.0](#afar-2430-2026-09-17) (not yet re-run there) |
| [no-loop-array-ops](amd/no-loop-array-ops) | [llvm#198621](https://github.com/llvm/llvm-project/issues/198621) | [ROCm#3058](https://github.com/ROCm/llvm-project/pull/3058) | **passes on AFAR 24.4.0 and 24.3.0**: both minimal files print `PASS` in no-loop mode (`SGN:6`) ([re-run](#re-run-on-afar-2440-2026-11-19)). Earlier: fixed downstream and upstream ([llvm#214073](https://github.com/llvm/llvm-project/pull/214073), #198621 closed 2026-08-11); both fixes in [AFAR 24.3.0](#afar-2430-2026-09-17) (not yet re-run there). Reproduced 2026-08-03 on **gfx90a, gfx942 and gfx950** (MI250X / MI300X / MI355X) with AFAR 23.1.0 and 23.2.0: `FAIL: 31 of 64` identically on all three, so it is live on current silicon, not legacy-only. Upstream `DistributeFor` still lacks the `getMaxTeamThreads()` override ROCm#3058 added, and `OMPIRBuilder` still feeds it `omp_get_num_threads()` |
| [openmp-outlined-not-inlined](amd/openmp-outlined-not-inlined) | [llvm#211287](https://github.com/llvm/llvm-project/pull/211287) (**merged**), [llvm#211255](https://github.com/llvm/llvm-project/pull/211255) (**merged**) | [ROCm#3485](https://github.com/ROCm/llvm-project/pull/3485) | **does not reproduce on AFAR 24.4.0 or 24.3.0** even though the fix and its revert are both in: flang gives 80 VGPRs, 0 scratch, occupancy 6 and no `not inlined` remarks ([re-run](#re-run-on-afar-2440-2026-11-19)); not yet explained, so the state below is unconfirmed. Earlier: **reverted 2026-08-05**: #211287 merged by @shiltian 2026-08-03 (`4905109b00e6`) and #211132 closed, then [llvm#214278](https://github.com/llvm/llvm-project/pull/214278) reverted it (`b9bb539fa3cd`) over a null-pointer GPU fault in UMT; not relanded, so the defect is live again. #211255 is a separate correctness fix, **merged** by @arsenm 2026-08-12 (`b0d4ae3b753f`). ROCm#3485 (back out the downstream `alwaysinline`) merged 2026-08-04 |
| [flang-firstprivate-array-occupancy](amd/flang-firstprivate-array-occupancy) | [llvm#209539](https://github.com/llvm/llvm-project/pull/209539), [llvm#203890](https://github.com/llvm/llvm-project/issues/203890), [llvm#211543](https://github.com/llvm/llvm-project/pull/211543) | [ROCm#2909](https://github.com/ROCm/llvm-project/issues/2909) | **fixed in AFAR 24.4.0**: the firstprivate-array kernels have 0 B scratch, no spills and 50% occupancy, matching the baseline (0.138 vs 0.147 ns/element), and the code objects are all 20-22 KB ([re-run](#re-run-on-afar-2440-2026-11-19)); ROCm#2909 can be closed. Earlier: **fixed upstream** by @bhandarkar-pranav's #209539 (`e949b654424b`, 2026-07-24) at the alias-analysis layer; my #203890 and redundant #211543 both closed against it. Only the upstream link failure is verified. The fix is in [AFAR 24.3.0](#afar-2430-2026-09-17); re-run the occupancy trace there to close ROCm#2909 |
| [llvm-libc-gpu-allocator-ordering](amd/llvm-libc-gpu-allocator-ordering) | [llvm#238205](https://github.com/llvm/llvm-project/issues/238205) (**closed**), [llvm#238208](https://github.com/llvm/llvm-project/pull/238208) (**merged**) | [ROCm#5228](https://github.com/ROCm/llvm-project/issues/5228) | fix is in [AFAR 24.4.0](#afar-2440-2026-11-11) (ancestor of its source commit); needs multi-XCC MI300A to re-run, so not checked on Frontier. Earlier: **fixed upstream**, merged 2026-11-04 (`e61a9cc5ffb6`); not yet downstream or in an AFAR drop (24.3.0 predates it). The GPU libc allocator's `free` had no release ordering, so on MI300A `malloc` could return a chunk the previous owner's cached stores later overwrote (flang array-constructor temporaries `loc = [i, j, k]` in a kernel got other threads' values). Needed allocating threads on more than one XCC; `RELEASE` on the bit clear and `ACQUIRE` on the claim cure it. Verified on `main` before the merge and on AFAR 24.3.0's libc source with the patch; not re-run on merged `main` |
| [flang-rt-device-unresolvable-refs](amd/flang-rt-device-unresolvable-refs) | [llvm#226307](https://github.com/llvm/llvm-project/pull/226307) (**merged**) | [ROCm#3517](https://github.com/ROCm/llvm-project/issues/3517) | **fixed in [AFAR 24.4.0](#afar-2440-2026-11-11)**: its amdgcn `libflang_rt.runtime.a` defines `flang_rt_verbose_abort` and no longer references the `DescriptorIoTicket`/`DerivedIoTicket` methods, and all nine MFC Frontier test builds link without MFC's weak stubs (full suite 944/944, 2026-11-19), dropped in [MFC#2303](https://github.com/MFlowCode/MFC/pull/2303). The minimal reproducer links at -O0 through -O3 and prints `4.` ([re-run](#re-run-on-afar-2440-2026-11-19)); 24.3.0 still needs the patch or stubs. Earlier: **fixed upstream**, merged 2026-09-29 (`6cd0f021ec73`; an empty duplicate `5274c3a05177` from a retried merge sits on top). Native GPU builds now use the CUDA PTX library's thin I/O mode (renamed `RT_THIN_IO`) and build `stl-overrides.cpp`. **Not in [AFAR 24.3.0](#afar-2430-2026-09-17), which is worse**: derived-type ALLOCATE in device code now reaches the missing symbols at the default `-O3`, so MFC does not link. Minimal reproducer added. [Patch for existing drops](https://gist.github.com/sbryngelson/6d60c1f8edd9d8da6091ae19ee85b18b) |
| [flang-absent-optional-map](amd/flang-absent-optional-map) | [llvm#227082](https://github.com/llvm/llvm-project/pull/227082) (**merged**), [llvm#154798](https://github.com/llvm/llvm-project/issues/154798) (same family, commented) | [ROCm#4615](https://github.com/ROCm/llvm-project/issues/4615) (closed) | **flag-guarded form fixed in [AFAR 24.4.0](#afar-2440-2026-11-11)** (`sum = 100.` at -O0/-O2/-O3; 24.3.0 still fails to allocate); the `present()` form (llvm#154798) **still fails**, now with `HSA_STATUS_ERROR_MEMORY_FAULT` ([re-run](#re-run-on-afar-2440-2026-11-19)). Earlier: **fixed upstream** by @TIFitis, merged 2026-09-29 (`7bb059d7c6fd`); not yet downstream or re-run here. The `present()` form (llvm#154798) is not covered and stays open. **AFAR 24.3.0 regression**: an absent optional array referenced in a `target` region (behind a runtime flag) is mapped from the absent descriptor, and the launch dies with `Failure to allocate device memory` before the kernel runs. 23.2.1 is fine except for the `present()` form, which faults on both. Broke all 71 MFC IBM tests; worked around in [MFC#1920](https://github.com/MFlowCode/MFC/pull/1920) |
| [runtimes-fortran-modules-triple](amd/runtimes-fortran-modules-triple) | [llvm#211137](https://github.com/llvm/llvm-project/pull/211137) (**merged**) | — | **merged** by @Meinersbur 2026-08-03 (`1674a1c6da08`); #211134 closed. Sat approved 11 days until a committer was asked. v2 routes CMake < 3.28 to `execute_process` per review, `try_compile` hunk dropped; rebased off a stale base to fix a phantom FreeBSD failure |
| [flang-reduction-dbg-verifier](amd/flang-reduction-dbg-verifier) | [llvm#211385](https://github.com/llvm/llvm-project/issues/211385), [llvm#211566](https://github.com/llvm/llvm-project/pull/211566) | — | **merged** (@abidh's reland, `3d69ace09ec4`, 2026-07-24); #211385 closed. My #211395 went green then was closed in its favour. Symptom was latent at tip — bad IR persisted but no longer crashed |
| [openmpopt-spmd-assert](amd/openmpopt-spmd-assert) | [llvm#211423](https://github.com/llvm/llvm-project/issues/211423) (**closed, not a bug**) | — | **user error**: the `-fc1` invocation in the report omitted `-fopenmp-host-ir-file-path`, without which kernels are not identified and the `"kernel"` attribute is absent. My earlier "only `-fc1` reproduces it" note was backwards and is retracted |
| [flang-linear-target-crash](amd/flang-linear-target-crash) | [llvm#211429](https://github.com/llvm/llvm-project/issues/211429) | — | **fixed in AFAR 24.4.0**: all four files compile, and with explicit maps the results are correct; 24.3.0 still crashes in `OpenMPIRBuilder::createParallel` ([re-run](#re-run-on-afar-2440-2026-11-19)). Earlier: open; **root-caused**, posted 2026-08-04, no patch: `applyWorkshareLoopTarget` never sets `lastiter`, so MLIR's `linear` finalization asserts on it. Device-only, version-independent |
| [flang-allocate-clause-crash](amd/flang-allocate-clause-crash) | [llvm#211430](https://github.com/llvm/llvm-project/issues/211430) (**closed 2026-08-13**), fixes [llvm#214012](https://github.com/llvm/llvm-project/pull/214012) (**merged**), [llvm#213980](https://github.com/llvm/llvm-project/pull/213980) (**merged**) | — |  **not offload-specific**; **root-caused, both PRs merged**: `allocate` ungated in `OMP.td` so it is accepted below 5.0, then decomposition fails and lowering reads uninitialized memory (ASLR-dependent: 25/40 vs 0/40). PR gates the clause in `OMP.td`; clang uses the same table and has accepted `allocate` below 5.0 for years, so this is a cross-frontend change, not a flang fix. The 83 clang tests that failed were converted 2026-08-05 (four distinct patterns) and it is now **green on all four platforms**, approved by kparzysz with alexey-bataev confirming the clang side. The earlier local clang pass that cleared it was a stale binary |
| [flang-defaultmap-firstprivate](amd/flang-defaultmap-firstprivate) | [llvm#211433](https://github.com/llvm/llvm-project/issues/211433) | — | **still present on AFAR 24.4.0**: `not yet implemented: Firstprivate is currently unsupported defaultmap behaviour` ([re-run](#re-run-on-afar-2440-2026-11-19)). Earlier: open; not implemented |
| [flang-lastprivate-distribute](amd/flang-lastprivate-distribute) | [llvm#211401](https://github.com/llvm/llvm-project/issues/211401) | — | **still present on AFAR 24.4.0**: `not yet implemented: lastprivate clause ...` ([re-run](#re-run-on-afar-2440-2026-11-19)). Earlier: open; `simd` workaround |
| [flang-ompx-attribute](amd/flang-ompx-attribute) | [llvm#211133](https://github.com/llvm/llvm-project/issues/211133) | — | **still present on AFAR 24.4.0**: `Could not parse` (`expected '=>'`) ([re-run](#re-run-on-afar-2440-2026-11-19)). Earlier: RFC, no engagement |
| [flang-slice-assign-scratch-spill](amd/flang-slice-assign-scratch-spill) | — | — | fixed in AFAR 23.2.0 |
| [attributor-pi-access-cap](amd/attributor-pi-access-cap) | — | [ROCm#4070](https://github.com/ROCm/llvm-project/issues/4070), [ROCm#4094](https://github.com/ROCm/llvm-project/pull/4094) | **still present on AFAR 24.4.0** (ROCm#4094 not in the drop): on the MFC module pair `structArg=8666 lds64xptr=515` vs 0/0 for the good image ([re-run](#re-run-on-afar-2440-2026-11-19)). Earlier: **open, root-caused, fix validated**; the downstream-only AAPointerInfo access cap (PR1807, default 512) counts accesses per object, so the DeviceRTL state globals accumulate ~1 access per kernel, cross it in a large image, and OpenMPOpt's parallel-protocol cleanup then fails module-wide — untouched kernels gain spill code (2.4–4.5x per dispatch in MFC) and every kernel +512 B LDS. Good image sat within one kernel of the measured cliff (518,520]. Per-accessing-function cap patch validated on the real module pair at the `amd-staging` tip `a830b4135bfc` (bug live there: 8670 marshalling allocas and 515 dead LDS slots, both to 0 with the patch); PR ROCm#4094 open, awaiting review, and **not** in [AFAR 24.3.0](#afar-2430-2026-09-17). Still live at the tip, so this is not AFAR-only. Workaround: `-attributor-max-pi-accesses=16384` at link |
| [declare-target-static-tu](amd/declare-target-static-tu), [declare-target-roulette](amd/declare-target-roulette) | [llvm#203711](https://github.com/llvm/llvm-project/issues/203711) | [ROCm#2890](https://github.com/ROCm/llvm-project/issues/2890) | **not a bug**; closed. MFC's `Re_size` host-copy workaround for it is removed in [MFC#2303](https://github.com/MFlowCode/MFC/pull/2303) (every push of the variable is a `target update to`; 79/79 viscous tests pass on AFAR 24.3.0 without it) |

#### AFAR 24.4.0 (2026-11-11)

[`therock-afar-24.4.0-multiarch-10.3.0-a71da8f`](https://repo.radeon.com/rocm/misc/flang/therock-afar-24.4.0-multiarch-10.3.0-a71da8f.txt),
built from ROCm/llvm-project `af5d6a979093` (`amdflang --version`: 24.0.0git). Ancestry checked
2026-11-19 with `gh api repos/ROCm/llvm-project/compare/<fix>...af5d6a979093` (`ahead`).

In this drop: everything listed for 24.3.0 below, plus llvm#226307
(flang-rt-device-unresolvable-refs), llvm#227082 (flang-absent-optional-map) and llvm#238208
(llvm-libc-gpu-allocator-ordering). Not in it: ROCm#4094 (attributor-pi-access-cap), llvm#214263
(flang-device-ordered), llvm#215009 (flang-critical-device), llvm#216117 (flang-device-schedule), all
still open. openmp-outlined-not-inlined still has both llvm#211287 and its revert, so it is live.

##### Re-run on AFAR 24.4.0 (2026-11-19)

Frontier gfx90a, GPU runs with `OMP_TARGET_OFFLOAD=MANDATORY`; 24.3.0 controls on the same node where noted.

| case | 24.4.0 result | verdict |
|---|---|---|
| derived-type-mapper-hang | no `defaultmap`: returns OK in 0.29 s | **fixed**; close ROCm#3385 |
| flang-rt-device-unresolvable-refs | links at -O0..-O3 and `--lto-O0/O1`, prints `4.`; 0 ticket refs. 24.3.0: 7 `undefined symbol` | **fixed** |
| flang-absent-optional-map (flag-guarded) | `sum = 100.` at -O0/-O2/-O3. 24.3.0: `Failure to allocate device memory` | **fixed** |
| flang-absent-optional-map (`present()`) | `HSA_STATUS_ERROR_MEMORY_FAULT` at all levels | **still present** (third distinct symptom) |
| flang-firstprivate-array-occupancy | 0 B scratch, 126 VGPRs, no spills, 50% occupancy; 0.138 vs 0.147 ns/element baseline | **fixed**; close ROCm#2909 |
| flang-linear-target-crash | compiles; correct with explicit maps. 24.3.0 still crashes in `createParallel` | **fixed** (new since 24.3.0) |
| no-loop-array-ops, devicertl-noloop-numthreads | `PASS` in no-loop mode (`SGN:6`); `unwritten: 0`. 24.3.0 also passes | **fixed** |
| flang-declare-target-cross-tu | `PASS` (24.3.0 too) | **pass** |
| flang-array-coor-nuw-poison | no `nuw` on the stride multiply or GEP; slice values correct | IR-level only |
| openmp-outlined-not-inlined | 80 VGPRs, 0 scratch, occupancy 6, no `not inlined` remarks (24.3.0: 94/0/5) | **does not reproduce**; not explained |
| attributor-pi-access-cap | MFC module pair `structArg=8666 lds64xptr=515` | **still present** |
| flang-device-ordered | `FAIL: 64 iterations out of order` (clang: `PASS`) | **still present** |
| flang-critical-device | `critical=` equals the wavefront count (16 at 1024 threads) | **still present** |
| flang-device-schedule | `static,1`, `static,4`, `static,8` and no clause all give round-robin `0 1 2 ...` | **still present** |
| flang-lastprivate-distribute, flang-defaultmap-firstprivate, flang-ompx-attribute | `not yet implemented` / parse error | **still present** |
| llvm-libc-gpu-allocator-ordering | not run (needs multi-XCC MI300A) | fix in drop |

Two reproducers use implicitly mapped assumed-size arrays (`firstprivate_one_element.f90`,
`flang-linear-target-crash/repro.f90`), whose printed values vary run to run; the verdicts above use
variants with explicit `map(...:a(1:n))`. On Frontier, XALT's `LD_PRELOAD` crashes `amdclang`'s
`llvm-offload-binary` (`malloc(): corrupted top size`); build with `env -u LD_PRELOAD`.

Found with MFC on Frontier (MI250X, 2026-11-19), tracked in [MFC#2303](https://github.com/MFlowCode/MFC/pull/2303):

- MFC links without its device-runtime stubs, and its full GPU suite passes (944/944).
- MFC's HLLD `s_compute_mixture_coefficients` miscompile (inlined in MFC) is gone: all MHD tests
  pass with the call restored, on MI250X and MI300A. 24.3.0 still fails `2D > MHD > HLLD`.
- A `target` region inside a Fortran `block` construct is now emitted into the device image and runs.
- Still live: merging MFC's two HLLC `GPU_PARALLEL_LOOP` emissions that share a source line makes the
  host launch the wrong kernel (GPU memory fault). Runtime-sized automatic arrays in kernels still
  become a device `malloc`/`free` per thread, 4.5-5.9x slower grind time than fixed-size arrays.
- Packaging: the drop no longer ships `include/mpich4.3.1` Fortran MPI modules (24.3.0's are rejected
  by the 24.4 compiler, so they must be rebuilt), and hipfort moved to `lib/llvm/lib64/fortran/flang`.
- Double-precision `!$omp atomic` now lowers to `global_atomic_add_f64` instead of a CAS loop.
- Grind time is unchanged from 24.3.0 (0.97-1.04x across MFC's benchmark cases).

#### AFAR 24.3.0 (2026-09-17)

[`therock-afar-24.3.0-multiarch-10.1.0-592954c`](https://repo.radeon.com/rocm/misc/flang/therock-afar-24.3.0-multiarch-10.1.0-592954c.txt),
built from ROCm/llvm-project `3ba19712e9fb`. The fixes below are in this drop: each fix's merge
commit is an ancestor of `3ba19712e9fb` (`gh api repos/ROCm/llvm-project/compare/<fix>...3ba19712e9fb`
returns `ahead`, checked 2026-09-24). **No reproducer has been run on this drop yet**, so none of
these entries is marked verified until one has.

| case | fix commit(s) in the drop | to verify |
|---|---|---|
| derived-type-mapper-hang | llvm#209645 (ROCm cherry-pick `3f7502e95859`) | hang gone without `defaultmap(present:allocatable)`; close ROCm#3385 |
| flang-array-coor-nuw-poison | llvm#198014 (`2315381d7112`) | reproducer, then MFC `weno_order=7` goldens; close ROCm#3471 |
| no-loop-array-ops, devicertl-noloop-numthreads | ROCm#3058, llvm#214073 (`9c317bbbdbea`) | `FAIL: 31 of 64` becomes a pass |
| flang-firstprivate-array-occupancy | llvm#209539 (`e949b654424b`) | re-run the occupancy trace; close ROCm#2909 or file the spill separately |
| flang-declare-target-cross-tu | llvm#213930, llvm#222487 | `./run.sh` cross-TU passes (23.x never had the regression) |
| openmp-module-gpu-triple, runtimes-fortran-modules-triple | llvm#211138, llvm#211137 | none needed |
| flang-reduction-dbg-verifier, flang-allocate-clause-crash | llvm#211566; llvm#214012, llvm#213980 | none needed |
| flang-unroll-full, mir-bb-name-quoting | llvm#214115, llvm#214054 | none needed |

Not in this drop: ROCm#4094 (attributor-pi-access-cap), llvm#214263 (flang-device-ordered),
llvm#215009 (flang-critical-device), llvm#216117 (flang-device-schedule), llvm#226307
(flang-rt-device-unresolvable-refs), llvm#227082 (flang-absent-optional-map). openmp-outlined-not-inlined
has both llvm#211287 and its revert llvm#214278, so it is still live. The drop's own known issue:
UCX's CMA transport is broken; set `UCX_TLS=^cma`.

Found on this drop (2026-09-24): MFC does not build out of the box
([flang-rt-device-unresolvable-refs](amd/flang-rt-device-unresolvable-refs), now at `-O3`), and once
patched, all 71 IBM tests fail ([flang-absent-optional-map](amd/flang-absent-optional-map)). With the
runtime patch and MFC#1920, MFC's full suite passes: 723 passed, 0 failed (MI210). Six of the seven MFC
benchmark cases run 1.26-1.36x faster than on 23.2.1 by grind time (same commit, same node, two reps
each, rep-to-rep noise within 2%); the seventh, `ibm`, hit the optional-map bug.

[amd/NOT-BUGS.md](amd/NOT-BUGS.md) records leads that were investigated and found not to be compiler bugs, plus one that is not yet established either way. It also records the AFAR build-time findings: 23.1.0 compiles MFC 3.1x slower than 23.2.1, which link-time levers do and do not work, and why flang device ThinLTO is blocked.

### Cray — CCE Fortran, OpenACC and OpenMP offload (MI250X, Frontier)

**HPECOE-142** is the umbrella ticket for the combined CCE reports. Individual
ticket numbers and reproducers are listed in the [CCE ticket index](cce/README.md#hpe-ticket-tracking).

| case | compiler | tracking | state |
|---|---|---|---|
| [cce/archive/acc-declare-cce15](cce/archive/acc-declare-cce15) — 12 `!$acc declare` cases | CCE 15.0.1 | OLCFDEV-1416, CAST-31898 | **archived** — reported long ago; status on modern compilers unknown because none self-check |
| [cce/defaultmap-firstprivate](cce/defaultmap-firstprivate) | CCE 19.0.0 | OLCFHELP-26859 | reported |
| [cce/promote-alloca-dropped-store](cce/promote-alloca-dropped-store) | CCE 21.0.2 | filed via OLCF, **HPECOE-153** | **open, wrong answers**; a dynamically-indexed store into a **1-based** private array is silently discarded by `AMDGPUPromoteAllocaToVector` — no crash, no diagnostic. 24-line Fortran reproducer; controls isolate the lower bound of 1 as the trigger. Corrupted MFC's viscous flux by ~25% of the term |
| [cce/omp-defaultmap-scalar-override](cce/omp-defaultmap-scalar-override) | CCE 21.0.2 | filed via OLCF, **HPECOE-154** | **open, wrong answers**; an explicit `map(to:)` on a scalar is overridden when the same directive carries `defaultmap(...:scalar)`, so `atomic capture` hands 4095 of 4096 iterations a duplicate index. `-h omp` only — the OpenACC equivalent is correct. **Distinct from `defaultmap-firstprivate` above**, which is CCE 19 and the opposite direction |
| [cce/defaultmap-zeroes-resident-arrays](cce/defaultmap-zeroes-resident-arrays) | CCE 21.0.2 | filed via OLCF, **HPECOE-155** | **open, wrong answers**; an array made device-resident and pushed with `target update to` reads back as **all zeros** inside a `target` region whenever the directive carries *any* `defaultmap` clause. Each of the three clauses reproduces alone, including on a bare module array under `defaultmap(present:pointer)`. Very likely the same root cause as `omp-defaultmap-scalar-override`. Removing the clause took MFC's OpenMP suite from 566/627 with 60 aborts to 622/627 with zero |
| [cce/acc-routine-element-by-reference](cce/acc-routine-element-by-reference) | CCE 19.0.0, 20.0.2, 21.0.0, 21.0.2 | MFC#1815; filed with OLCF/HPE 2026-09-03, **HPECOE-161** | **open, wrong answers**; **root-caused to one directive**: an `!$acc loop` inside an `!$acc routine seq` corrupts every array-element actual argument to that routine — an `intent(in)` element reads as garbage (NaN), an `intent(out)` element is never written. Both ingredients are required and removing either fixes it; wrong at `-O2`/`-O3`, correct at `-O0`/`-O1`. **Not merely invalid input**: all four routine levels fail, and `!$acc loop vector` in a `routine vector` called from a gang loop is conforming OpenACC and miscompiled identically. OpenACC only — the OpenMP spelling is correct. 37-line reproducer in `minimal/`. Traced in the IR to CCE's loop-elimination step: the directive flips the outer loop to gang+vector, `inner` is inlined, and the inlined `seq` loop is "eliminated by optimization" — taking the load and store through the dummy argument with it. Reverses the earlier "non-inlined callee" reading: inlining is a **required** link (`-hipa0` fixes both reproducers), and CCE inlines across translation units, so splitting files does not help. Derived types are irrelevant. Cost MFC's new EOS paths every test on the CCE OpenACC lanes; fixed in the application by passing scalars |
| [cce/defaultmap-overrides-private](cce/defaultmap-overrides-private) | CCE 21.0.2 | filed via OLCF, **HPECOE-162** | open; `defaultmap(present:aggregate)` makes an array that is **explicitly listed in `private()`** be looked up in the present table, aborting with `find_in_present_table failed`. Third face of the same *rule* violation as [omp-defaultmap-scalar-override](cce/omp-defaultmap-scalar-override) and [defaultmap-zeroes-resident-arrays](cce/defaultmap-zeroes-resident-arrays) — `defaultmap` overriding an explicit specification, here `private` instead of `map` or residency. **Distinct mechanism**, though: device IR is identical across arms, so this one is a host-side present-table lookup and belongs to the CCE host-side runtime, while the other two share a device-IR signature |
| [cce/explicit-shape-dummy-lost-writes](cce/explicit-shape-dummy-lost-writes) | CCE 21.0.2 (also 19.0.0) | filed via OLCF, **HPECOE-156** | **open, wrong answers**; device writes through an **explicit-shape** dummy with a runtime extent (`dimension(n_gp)`) never reach the host — every element wrong, no diagnostic. `-h omp` only; the OpenACC arm passes both shapes, which is what makes it reportable. Assumed-shape `dimension(:)` is the workaround. **Root-caused**: an explicit-shape dummy carries no descriptor and the compiler emits no extent for it, so the implicit map arrives as 0 bytes without `DOPE_VECTOR`, the runtime hands back a host address, and the kernel — which reads its loop count correctly from the device global — writes to the host. Assumed-shape `dimension(:)` is the workaround |
| [cce/private-flat-pointer](cce/private-flat-pointer) | CCE 19.0.0 **and** 21.0.2 | filed via OLCF, **HPECOE-157** | **open**; the front end builds a flat pointer from a private frame offset without the aperture, so an object at offset 0 casts to `0xFFFFFFFF` and stores 4 GiB out of bounds. Not a back-end regression — both compilers emit it, and whether a build faults depends only on frame layout. CCE 19 was lucky, not correct |
| [cce/contiguous-mix-dropped-stores](cce/contiguous-mix-dropped-stores) | CCE 19.0.0 | filed via OLCF, case ID pending | **fixed in CCE 20.0.0**; stores to a non-`contiguous` dummy dropped when the same call also passes a `contiguous` one. Host code, no offload. Workaround in MFC [#1679](https://github.com/MFlowCode/MFC/pull/1679) |
| [cce/lld-agpr-mfma-assert](cce/lld-agpr-mfma-assert) | CCE 21.0.0, 21.0.2 | filed via OLCF, **HPECOE-158** | **open**; `lld` asserts in `AMDGPU Rewrite AGPR-Copy-MFMA` during device LTO. All sources compile; only the link dies. Both `-h omp` and `-h acc`. `-plugin-opt=O1` still crashes, only `O0` avoids it. Blocks MFC on all of CCE 21.x | Its only workaround (`-mattr=-mai-insts`) disables AGPRs on gfx90a's unified register file: standalone reproducer shows 29x more scratch (36 B -> 1060 B), and MFC's most register-hungry kernel regresses 61%. Same on ROCm 7.0.2 and 7.2.0.
| [cce/lld-infer-address-spaces-cce20](cce/lld-infer-address-spaces-cce20) | CCE 20.0.2 | filed via OLCF, case ID pending | **open**; `lld` heap-corrupts in `Infer address spaces` during device LTO (`malloc_consolidate(): unaligned fastbin chunk`). Reproduced on **stock upstream MFC** via a reverted-patch control. CCE 20.x is no longer a target: MFC links and passes 627/627 on CCE 21.0.2 with AGPRs disabled at link time |
| [cce/inlinenever-ignored-device](cce/inlinenever-ignored-device) | CCE 21.0.2 | filed via OLCF, case ID pending | **open**, silent no-op; `!DIR$ INLINENEVER` on a routine that is also `!$acc routine seq` is accepted without diagnostic, then emitted with **`alwaysinline`** and inlined anyway. 35-line reproducer, verified from the device image (no `s_leaf` symbol, zero call instructions). Removes the only documented lever for dodging inlining-triggered backend bugs — it is what forced a plugin-flag workaround for [instcombine-phi-addrspace-cast](cce/instcombine-phi-addrspace-cast) instead of a one-line source fix, and it silently disabled 51 existing `cray_noinline` sites in MFC |
| [cce/mir-roundtrip-bb-name](cce/mir-roundtrip-bb-name) | CCE 21.0.2 (LLVM 21.1.8) | filed via OLCF, case ID pending | **open**, minor; `llc` prints MIR block labels its own parser rejects when the Fortran block name contains a comma (`bb.0., bb71:`). Blocks MIR-level reduction |

### Intel — ifx OpenMP target offload (GPU Max 1100, Ponte Vecchio)

| case | compiler | tracking | state |
|---|---|---|---|
| [intel/](intel) — 4 offload bugs | ifx 2025.1.1 | filed via OLCF, case ID pending | reproducers only |
| [intel/aurora-ifx-2026.1](intel/aurora-ifx-2026.1): 11 cases from the MFC Aurora port (IGC runtime-sized-array miscompile, `matmul` target-inline ICE, llvm-spirv link failure, wrong warning #8627, 3 directive rejections, 4 non-bugs) | ifx 2026.1.0, Aurora PVC | not filed | reproducers only; all 11 confirmed on Aurora 2026-12-07 |

### NVIDIA — nvfortran OpenMP target offload (`-mp=gpu`, cc80)

| case | compiler | tracking | state |
|---|---|---|---|
| [fort2-ili-sptr-type-confusion](nvhpc/fort2-ili-sptr-type-confusion) | nvfortran 24.9 – 26.5 | [forums](https://forums.developer.nvidia.com/t/nvfortran-mp-gpu-fort2-segfaults-on-a-target-teams-loop-is-alloc-indexes-the-ili-table-with-a-symbol-number-24-9-through-26-5/383574) 2026-09-18 TPR#38992 | **root-caused**: `is_alloc()` indexes the ILI table with a symbol number, one missing opcode check. The out-of-bounds read happens on every affected compile; only whether the address is mapped decides between a segfault and a silent bad read. Unfixed in 26.5, absent in 24.5. OpenMP offload only — OpenACC verified unaffected |
| [omp-update-section-whole-array](nvhpc/omp-update-section-whole-array) | nvfortran 24.5 – 26.11 | not filed | **reduced** 2026-12-14: at `-O2` and above `!$omp target update from(buf(0:hi))` transfers all of `buf`, not the section (`-O0`/`-O1` and OpenACC are correct). Measured with Nsight Systems on 24.5, 25.5, 25.11, 26.3 and 26.11. Slowed MFC's OpenMP halo exchange 3-18% after [MFC#2573](https://github.com/MFlowCode/MFC/pull/2573) doubled the staging buffers. Workaround: pass `hi` to a routine that does only the update |

### GNU — GCC / gfortran OpenACC offload (AMD MI210)

| case | upstream | state |
|---|---|---|
| [openacc-private-allocatable](gcc/openacc-private-allocatable) | [GCC PR107227](https://gcc.gnu.org/bugzilla/show_bug.cgi?id=107227) | **fixed upstream** 2026-12-26 by [`r16-8571-g010618b8dcb732`](https://gcc.gnu.org/cgit/gcc/commit/?id=010618b8dcb732); known to work in 16.1.0 and 17.0 per Bugzilla. GCC 13.0 ICE on whole allocatable array in `private`; upstream compile and regression coverage reported, original MI210 case not re-run here. Related [PR93554](https://gcc.gnu.org/bugzilla/show_bug.cgi?id=93554) and distinct [PR124964](https://gcc.gnu.org/bugzilla/show_bug.cgi?id=124964). |

### Apple — Metal compute (M5 Pro)

| case | versions | tracking | state |
|---|---|---|---|
| [metal-thread-array-stale-read](apple/metal-thread-array-stale-read) | macOS 27.3, 27.3.1 | FB26146916 (not public) | **open**, filed 2026-12-27; **wrong results**: a thread array element stored in the last pass of a loop is read stale right after it, in every launch of the reproducer. Workaround: leave no real function call in the kernel |

### MFC changes driven by these

Merged: [#1660](https://github.com/MFlowCode/MFC/pull/1660) (reversed-stride WENO7 workaround for
the `nuw` miscompile), [#1588](https://github.com/MFlowCode/MFC/pull/1588) (host-capture viscosity
loss), [#1572](https://github.com/MFlowCode/MFC/pull/1572) (Riemann hot-path decomposition),
[#1668](https://github.com/MFlowCode/MFC/pull/1668)
(`-fopenmp-assume-no-nested-parallelism` on the AMD offload path).

Open: [#1628](https://github.com/MFlowCode/MFC/pull/1628).


## CCE 21 defects fixed upstream before CCE's own cutoff

CCE 21.0.2 is built on `llvmorg-21.1.8`, which merges up to 2025-12-12. Two of its three back-end
defects were fixed upstream before that date:

| defect | upstream fix | landed | vs cutoff |
|---|---|---|---|
| [AGPR-Copy-MFMA assert](cce/lld-agpr-mfma-assert) | [`30007a541493`](https://github.com/llvm/llvm-project/pull/153915) | 2025-08-16 | 4 months before |
| [promote-alloca dropped store](cce/promote-alloca-dropped-store) | [`b965f265388a`](https://github.com/llvm/llvm-project/pull/157682) | 2025-09-10 | 3 months before |
| [InstCombine PHI addrspace cast](cce/instcombine-phi-addrspace-cast) | [`6d033abb7`](https://github.com/llvm/llvm-project/pull/181064) | 2026-02-15 | 2 months after |

Missing the AGPR fix forces `-mattr=-mai-insts`, which disables AGPRs on gfx90a's unified register
file: 29x scratch and a 61% slowdown on a real solver. Full status table in [cce/](cce).

## Upstream LLVM

Defects reproducing on stock upstream LLVM rather than a vendor fork.
Filed with llvm/llvm-project, not with HPE/AMD/Intel. See [llvm/](llvm).

| entry | version(s) | status | summary |
|---|---|---|---|
| [llvm/mir-unquoted-bb-name](llvm/mir-unquoted-bb-name) | LLVM 21.1.8 and 22.0.0 | **[llvm#212785](https://github.com/llvm/llvm-project/issues/212785)** | `llc` emits MIR it cannot re-parse when a basic-block name contains a comma. 14-line reproducer; blocks MIR-level bug reduction. **Fixed** by [llvm#214054](https://github.com/llvm/llvm-project/pull/214054), see [mir-bb-name-quoting](llvm/mir-bb-name-quoting) |
| [flang-device-ordered](amd/flang-device-ordered) | [llvm#214257](https://github.com/llvm/llvm-project/issues/214257), fix [llvm#214263](https://github.com/llvm/llvm-project/pull/214263) | — | **wrong results**: `ordered` in a target region orders nothing. Correct on host and in C under clang on the same GPU. Fix emits a dispatch loop on device |
| [devicertl-noloop-numthreads](amd/devicertl-noloop-numthreads) | [llvm#198621](https://github.com/llvm/llvm-project/issues/198621), fix [llvm#214073](https://github.com/llvm/llvm-project/pull/214073) **merged** | [ROCm#3058](https://github.com/ROCm/llvm-project/pull/3058) | **wrong results**; fix in [AFAR 24.3.0](#afar-2430-2026-09-17): SPMD no-loop distribute uses the caller's NumThreads instead of the block size and drops iterations. Reproduced upstream in C by calling the runtime entry directly |
| [mir-bb-name-quoting](llvm/mir-bb-name-quoting) | [llvm#212785](https://github.com/llvm/llvm-project/issues/212785), fix [llvm#214054](https://github.com/llvm/llvm-project/pull/214054) (**merged**) | — | `llc` emits MIR block names it cannot parse back when the name has a comma. **Fixed upstream 2026-08-12** (`2ea42bcc3192`); post-merge review from arsenm followed up in [llvm#216039](https://github.com/llvm/llvm-project/pull/216039) |
| [long-branch-no-free-register](llvm/long-branch-no-free-register) | [llvm#257567](https://github.com/llvm/llvm-project/issues/257567), fix [llvm#257371](https://github.com/llvm/llvm-project/pull/257371) | — | **open**: AMDGPU branch relaxation aborts, or without assertions can write past the end of a list, when a long branch finds no free SGPR pair or VGPR. 19-line IR, no GPU needed. The fix reports an error in place of the crash |
| [flang-unroll-full](llvm/flang-unroll-full) | [llvm#214114](https://github.com/llvm/llvm-project/issues/214114), fix [llvm#214115](https://github.com/llvm/llvm-project/pull/214115) (**merged**) | — | `!$omp unroll full` was unimplemented; adds `omp.unroll_full` plus the two clause rules clang enforces. Review comments from tblah and Saieiei all resolved 2026-08-11; MLIR constant-bounds verifier added once tblah's [llvm#215238](https://github.com/llvm/llvm-project/pull/215238) merged. **Merged 2026-08-12** (`9a78a6fd4338`), all premerge green |
| [flang-critical-device](llvm/flang-critical-device) | [llvm#214965](https://github.com/llvm/llvm-project/issues/214965), fix [llvm#215009](https://github.com/llvm/llvm-project/pull/215009) | — | **wrong results**: `critical` in a target region does not serialize the lanes of a wavefront, so the count equals the wavefront count. clang is correct via `CGOpenMPRuntimeGPU`. Fix adds the same turn loop to `createCritical` |
| [flang-declare-target-cross-tu](llvm/flang-declare-target-cross-tu) | [llvm#212333](https://github.com/llvm/llvm-project/issues/212333), fix [llvm#213930](https://github.com/llvm/llvm-project/pull/213930) | — | `declare target` module variable internalized per-TU, so a device routine in another TU reads `undef`; silent wrong answer. Regression from llvm#208188; the fix and its follow-up [llvm#222487](https://github.com/llvm/llvm-project/pull/222487) are in [AFAR 24.3.0](#afar-2430-2026-09-17). **My llvm#214586 / llvm#214596 were duplicates**, closed 2026-08-07; kept for the reproducer and two dead-end gates |
| [flang-device-schedule](amd/flang-device-schedule) | [llvm#214303](https://github.com/llvm/llvm-project/issues/214303), runtime fix [llvm#216117](https://github.com/llvm/llvm-project/pull/216117) | — | **wrong results**: `schedule(static,C)` ignored on device; mapping is always `static,1`. Root cause is two defects in the DeviceRTL chunked distribution, which **drops 17 of 32 iterations** once a chunk is passed. Frontend plumbing must land after the runtime fix |
