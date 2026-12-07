#!/bin/bash
# Build every reproducer on an Aurora login node: source build.sh 2>&1 | tee build.log
# oneapi/2026.1.0 (default module set) + mpich. Compile-time failures print their diagnostics here.
cd "$(dirname "${BASH_SOURCE[0]}")"
OFF="-fiopenmp -fopenmp-targets=spir64"
AOT="-fiopenmp -fopenmp-targets=spir64_gen -Xopenmp-target-backend -device -Xopenmp-target-backend pvc"
ifx --version | head -1
try() { local d=$1; shift; echo "--- $d: ifx $*"; (cd $d && ifx "$@" 2>&1 | grep -vE '^\s*$|^\s+#[0-9]+ 0x|^Stack dump|PLEASE submit|IGC_StackOverflow' | head -8; echo "exit ${PIPESTATUS[0]}"); }

echo "== 01 IGC VLA miscompile (runtime: see job.sh)"
try 01_igc_vla_miscompile $OFF -O2 vla.f90 -o vla_O2
try 01_igc_vla_miscompile $OFF -O0 vla.f90 -o vla_O0
try 01_igc_vla_miscompile $OFF -O2 vla_const.f90 -o vla_const_O2
try 01_igc_vla_miscompile $AOT -O2 vla.f90 -o vla_aot_O2
try 01_igc_vla_miscompile -fiopenmp -fopenmp-targets=spir64_gen -Xopenmp-target-backend "-device pvc -options -cl-opt-disable" -O2 vla.f90 -o vla_aot_O2_igcoff
echo "== 02 bind(teams,parallel)"
try 02_bind_teams_parallel $OFF -c bind.f90
echo "== 03 defaultmap(firstprivate:...)"
try 03_defaultmap_firstprivate $OFF -fpp -c defaultmap.f90
try 03_defaultmap_firstprivate $OFF -fpp -DOTHER -c defaultmap.f90
echo "== 04 declare target device_type without enter/to"
try 04_declare_target_device_type $OFF -c device_type.f90
echo "== 05 duplicate variable in map list"
try 05_duplicate_map_var $OFF -c dup.f90
echo "== 06 host I/O reached from a kernel: device link fails in llvm-spirv"
try 06_host_io_in_target_link $OFF -O2 io.f90 -o io
try 06_host_io_in_target_link $OFF -O2 io_external.f90 -o io_external
echo "== 07 dispatch statement form"
try 07_dispatch_statement $OFF -fpp -c dispatch.f90
try 07_dispatch_statement $OFF -fpp -DPLAIN -c dispatch.f90
echo "== 08 matmul ICE"
try 08_matmul_ice_adce -fiopenmp -O2 -c ice.f90
try 08_matmul_ice_adce -fiopenmp -O0 -c ice.f90
try 08_matmul_ice_adce -fiopenmp -O2 -fno-inline -c ice.f90
echo "--- 08_matmul_ice_adce: ifx -fiopenmp -O2 -mllvm -opt-bisect-limit=4 -c ice.f90  (skips vpo-paropt-target-inline)"
(cd 08_matmul_ice_adce && ifx -fiopenmp -O2 -mllvm -opt-bisect-limit=4 -c ice.f90 > /dev/null 2>&1; echo "exit $?")
echo "== 09 misleading intent(in) warning (runtime: see job.sh)"
try 09_intent_in_update_warning $OFF intent.f90 -o intent
echo "== 10 -fp-model=fast on the GPU (runtime: see job.sh)"
try 10_fp_model_fast_gpu $OFF -O2 fp.f90 -o fp_default
try 10_fp_model_fast_gpu $OFF -O2 -fp-model=precise fp.f90 -o fp_precise
echo "== 11 MPI_TAG_UB (runtime: see job.sh)"
echo "--- 11_mpi_tag_ub: mpifort -O2 tag.f90 -o tag"; (cd 11_mpi_tag_ub && mpifort -O2 tag.f90 -o tag; echo "exit $?")
