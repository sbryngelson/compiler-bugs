! ifx 2026.1: "!$omp declare target device_type(any)" in a procedure, with no enter/to/link clause, is an error (#9147).
! In a procedure, the procedure itself is the implied list, and MFC's other compilers accept this form. OpenMP 5.2's wording
! requires an enter/link/indirect clause whenever any clause is present, so this may be by design.
module m
  implicit none
contains
  function twice(x) result(y)
    !$omp declare target device_type(any)
    real(8), intent(in) :: x
    real(8) :: y
    y = 2*x
  end function
end module
program device_type
  use m
  implicit none
  real(8) :: a(8)
  integer :: i
  !$omp target teams distribute parallel do map(from:a)
  do i = 1, 8
    a(i) = twice(real(i, 8))
  end do
  print *, sum(a)
end program
