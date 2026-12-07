! ifx 2026.1: "bind(teams,parallel)" on "target teams loop" is a syntax error (#5082).
! OpenMP allows one binding (teams, parallel or thread), so ifx is within its rights; MFC uses the two-binding form with nvfortran.
program bind
  implicit none
  integer, parameter :: n = 1024
  real(8) :: a(n)
  integer :: i
  !$omp target teams loop bind(teams,parallel) map(from:a)
  do i = 1, n
    a(i) = i
  end do
  print *, sum(a)
end program
