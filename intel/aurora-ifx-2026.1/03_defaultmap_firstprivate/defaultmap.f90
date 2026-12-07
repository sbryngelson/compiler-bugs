! ifx 2026.1: defaultmap(firstprivate:scalar) is rejected (#9061, "This implicit-behavior is not supported with the DEFAULTMAP
! clause"), though OpenMP 5.0+ allows firstprivate as a defaultmap implicit-behavior. Compile with -DOTHER to try the other
! categories. In MFC's m_chemistry.fpp this error was followed by "Internal Compiler Error: Ref module: ffe_ppd.c".
program defaultmap
  implicit none
  integer, parameter :: n = 1024
  real(8) :: a(n), s
  integer :: i
  s = 2
#ifndef OTHER
  !$omp target teams distribute parallel do defaultmap(firstprivate:scalar) map(from:a)
#else
  !$omp target teams distribute parallel do defaultmap(firstprivate:aggregate) map(from:a)
#endif
  do i = 1, n
    a(i) = s*i
  end do
  print *, sum(a)
end program
