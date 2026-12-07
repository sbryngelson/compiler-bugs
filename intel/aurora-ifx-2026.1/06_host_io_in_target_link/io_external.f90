! Variant of io.f90: the device-compiled routine calls an implicit-interface external procedure (no I/O at all).
module m
  implicit none
contains
  subroutine abort_run(msg)
    character(len=*), intent(in) :: msg
    call ext(1)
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
subroutine ext(i)
integer i
end subroutine
