! ifx 2026.1: a kernel inside a module procedure calls a module routine that is not declare target and does list-directed
! I/O. Compilation succeeds; the device link then fails in llvm-spirv with
!   UnsupportedVarArgFunction: Variadic functions other than 'printf' are not supported in SPIR-V.
!   ifx: error #10401: error running 'llvm-spirv'
! with no source file, routine or line. ifx implicitly compiles abort_run for the device but lowers its print to the host
! runtime (for_write_seq_lis, variadic) instead of printf. io_external.f90 shows the same failure with a call to an
! implicit-interface external routine. The same kernel in the main program links fine.
! In MFC: a NaN check (print + s_mpi_abort) inside the halo-unpack kernels of m_mpi_common.
module m
  implicit none
contains
  subroutine abort_run(msg)
    character(len=*), intent(in) :: msg
    print *, msg
  end subroutine
  subroutine kern(a)
    real(8), intent(inout) :: a(64)
    integer :: i
    !$omp target teams distribute parallel do map(tofrom:a)
    do i = 1, 64
      if (a(i) < 0) call abort_run('negative')
    end do
  end subroutine
end module
program io
  use m
  real(8) :: a(64)
  a = 1
  call kern(a)
  print *, sum(a)
end program
