! ifx 2026.1: the same variable twice in one map list is an error (#8327, "Duplicate variable in list"). The OpenMP
! restriction makes this nonconforming, so ifx is right; MFC's other compilers accepted it silently. (MFC bug, fixed.)
program dup
  implicit none
  integer :: nb, i
  real(8) :: a(16)
  nb = 16
  !$omp target teams distribute parallel do map(to:nb, nb) map(from:a)
  do i = 1, 16
    a(i) = nb*i
  end do
  print *, sum(a)
end program
