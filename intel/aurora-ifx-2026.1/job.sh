#!/bin/bash
# Run the runtime reproducers on one Aurora compute node (after build.sh): qsub job.sh
#PBS -N mfc-repros
#PBS -A MFC
#PBS -q debug
#PBS -l select=1
#PBS -l walltime=00:15:00
#PBS -l filesystems=home
#PBS -j oe
#PBS -o job.out
cd "${PBS_O_WORKDIR:-$(dirname "$0")}"
export OMP_TARGET_OFFLOAD=MANDATORY
echo "== 01 IGC VLA miscompile: expect |gpu-host| ~ 1e-16"
for b in vla_O2 vla_aot_O2 vla_aot_O2_igcoff vla_O0 vla_const_O2; do printf '%-20s' $b; (cd 01_igc_vla_miscompile && ./$b); done
echo "== 09 intent(in) update: both lines should print 1 2 3 4"
(cd 09_intent_in_update_warning && ./intent)
echo "== 10 -fp-model on the GPU"
for b in fp_default fp_precise; do printf '%-11s' $b; (cd 10_fp_model_fast_gpu && ./$b); done
echo "== 11 MPI_TAG_UB"
(cd 11_mpi_tag_ub && mpiexec -n 2 --ppn 2 ./tag && MPIR_CVAR_CH4_OFI_TAG_BITS=24 mpiexec -n 2 --ppn 2 ./tag)
