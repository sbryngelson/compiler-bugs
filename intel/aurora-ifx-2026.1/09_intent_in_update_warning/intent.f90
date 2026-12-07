! ifx 2026.1 warns (#8627) "The FROM map-type is ignored for INTENT(IN) dummy arguments" on "target update from(a)" when a is
! INTENT(IN). The warning is wrong: the update still copies device data to the host (both lines below print 1 2 3 4).
! Following the warning by widening intents is therefore unnecessary.
module m
contains
  subroutine pull_in(a)
    real(8), intent(in) :: a(:)
    !$omp target update from(a)
  end subroutine
  subroutine pull_inout(a)
    real(8), intent(inout) :: a(:)
    !$omp target update from(a)
  end subroutine
end module
program intent
  use m
  implicit none
  real(8), allocatable :: a(:)
  integer :: i
  allocate(a(4)); a = 0
  !$omp target enter data map(to:a)
  !$omp target teams distribute parallel do
  do i = 1, 4
    a(i) = i
  end do
  call pull_in(a);    print '(a,4f4.0)', ' after intent(in)    update: ', a
  a = 0
  call pull_inout(a); print '(a,4f4.0)', ' after intent(inout) update: ', a
end program
