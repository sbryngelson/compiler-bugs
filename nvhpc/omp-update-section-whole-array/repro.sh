#!/bin/bash
# nvfortran -mp=gpu -O2/-O3: "!$omp target update from(buf(0:hi))" transfers the whole array. See README.md.
# Needs one NVIDIA GPU and nsys (bundled with the HPC SDK). Prints the bytes of each device-to-host transfer.
set -u
cd "$(dirname "$0")" || exit 1
export HOME=${HOME:-$PWD}
bytes() {  # device-to-host copies made by ./$1 1: total MB, count, min and max MB (nsys stats)
    rm -f prof.nsys-rep prof.sqlite
    nsys profile -o prof --trace=cuda ./$1 1 >/dev/null 2>&1
    nsys stats -q --report cuda_gpu_mem_size_sum --format csv prof.nsys-rep 2>/dev/null |
        awk -F, '/Device-to-Host/ {printf "%s MB in %s copies, %s to %s MB each", $1, $2, $5, $6}'
}
echo "== $(nvfortran --version | sed -n 2p | cut -d' ' -f1-2)"
echo "   correct: 7.2 MB in 3 copies, 0.8 to 4 MB each; whole array: 26.76 MB in 3 copies, 8.92 MB each"
for o in -O0 -O1 -O2 -O3; do
    nvfortran -mp=gpu $o repro.f90 -o repro_omp >/dev/null || exit 2
    echo "   OpenMP  $o: $(bytes repro_omp)"
done
nvfortran -acc -O3 repro_acc.f90 -o repro_acc >/dev/null || exit 2
echo "   OpenACC -O3: $(bytes repro_acc)"
rm -f repro_omp repro_acc m.mod prof.nsys-rep prof.sqlite
