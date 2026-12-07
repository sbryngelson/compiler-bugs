! ifx 2026.1: the statement after "!$omp dispatch" must be exactly "x = f(...)" or "call s(...)". Using the result inside a
! larger expression is error #8989 ("must be a target procedure reference without the pointer attribute"); the error text
! does not say that the expression form is the problem. Compile with -DPLAIN for the accepted form.
! This is the OpenMP rule (the dispatch statement is "expression-stmt: x = target-call"), but other wording would help.
module m
  implicit none
contains
  integer function work_cpu(x)
    real(8), intent(inout) :: x(:)
    x = x + 1
    work_cpu = 0
  end function
  integer function work_gpu(x)
    real(8), intent(inout) :: x(:)
    work_gpu = 0
  end function
  integer function work(x)
    !$omp declare variant(work_gpu) match(construct={dispatch})
    real(8), intent(inout) :: x(:)
    work = work_cpu(x)
  end function
end module
program dispatch
  use m
  implicit none
  real(8) :: x(8)
  integer :: s, r
  x = 0; s = 0
#ifdef PLAIN
  !$omp dispatch
  r = work(x)
  s = s + r
#else
  !$omp dispatch
  s = s + work(x)
#endif
  print *, s
end program
