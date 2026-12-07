! Aurora's MPICH (mpich 5.0.0 aurora_test, CXI/OFI) reports MPI_TAG_UB = 262143 (2**18 - 1). The MPI standard only
! guarantees 32767, so this is legal, but it is much smaller than on other systems (2**31 - 1 on Cray MPICH and Open MPI), and
! MPIR_CVAR_CH4_OFI_TAG_BITS and related variables do not raise it, because the limit is fixed when MPICH is built.
! MFC's AMR keyed tags needed 589824.
program tag
  use mpi
  implicit none
  integer(kind=MPI_ADDRESS_KIND) :: ub
  logical :: found
  integer :: ierr, rank
  call MPI_Init(ierr)
  call MPI_Comm_rank(MPI_COMM_WORLD, rank, ierr)
  call MPI_Comm_get_attr(MPI_COMM_WORLD, MPI_TAG_UB, ub, found, ierr)
  if (rank == 0) print '(a,i0,a,l1)', ' MPI_TAG_UB = ', ub, '  found = ', found
  call MPI_Finalize(ierr)
end program
