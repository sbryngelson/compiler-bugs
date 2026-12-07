! Same as vla.f90 with constant bounds a(3), b(3), c(3) (nf = 2 still sets the loop trip counts): correct on the GPU.
! Device routine with automatic arrays sized by a module variable, inlined into a collapsed target loop.
module mv
  implicit none
  integer :: nf = 2
  !$omp declare target(nf)
contains
  subroutine relax(q, j, k, n, res)
    !$omp declare target
    integer, intent(in) :: j, k, n
    real(8), intent(inout) :: q(0:n-1, 0:n-1, *)
    real(8), intent(out) :: res
    real(8) :: a(3), b(3), c(3)
    real(8) :: p
    integer :: i, it
    p = 0
    do i = 1, nf
      a(i) = q(j, k, i) + 1
      b(i) = q(j, k, nf + i)*2
      p = p + a(i)*b(i)
    end do
    do it = 1, 20
      p = p - 0.1d0*(p - 1)
      do i = 1, nf
        c(i) = a(i)*(p + b(i))**(1d0/(i + 1))
      end do
    end do
    do i = 1, nf
      q(j, k, i) = c(i)/(1 + p)
    end do
    res = p
  end subroutine
end module
program v
  use mv
  implicit none
  integer, parameter :: n = 64
  real(8), allocatable :: q(:,:,:), h(:,:,:)
  real(8) :: res, rmax, rmax_h
  integer :: j, k
  allocate(q(0:n-1, 0:n-1, 2*nf)); call random_number(q); h = q
  rmax = 0
  !$omp target teams distribute parallel do collapse(2) private(res) reduction(max:rmax) map(tofrom:q)
  do k = 0, n-1
    do j = 0, n-1
      call relax(q, j, k, n, res)
      rmax = max(rmax, res)
    end do
  end do
  rmax_h = 0
  do k = 0, n-1; do j = 0, n-1
    call relax(h, j, k, n, res); rmax_h = max(rmax_h, res)
  end do; end do
  print '(a,es10.2,a,2es12.4)', ' max |gpu-host| = ', maxval(abs(q - h)), '   rmax gpu/host', rmax, rmax_h
end program
