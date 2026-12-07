! ifx defaults to -fp-model=fast, and on the GPU that changes results far more than on the CPU. Below, a stiffened-gas
! pressure-equilibrium Newton solve (the kind of loop in MFC's 6-equation relaxation) runs on the GPU and on the host,
! compiled once with default flags and once with -fp-model=precise. In MFC this moved one test (E7A7A535) by 4e-11 against a
! 1e-12 tolerance. ifx on the CPU agreed with the reference at 4e-15. This is documented ifx behavior, not a bug, but its effect on the device is large.
module eq
  implicit none
  real(8), parameter :: gam(2) = [4.4d0, 1.4d0], pinf(2) = [6.0d8, 0d0], rho0(2) = [1000d0, 1d0]
  !$omp declare target(gam, pinf, rho0)
contains
  function relax(a) result(p)
    !$omp declare target
    real(8), intent(in) :: a
    real(8) :: p, f, df, r, al(2), m(2)
    integer :: it, k
    al = [a, 1 - a]
    m = al*rho0
    p = 1d5
    do it = 1, 30
      f = -1; df = 0
      do k = 1, 2
        r = rho0(k)*((p + pinf(k))/(1d5 + pinf(k)))**(1/gam(k))
        f = f + m(k)/r
        df = df - m(k)/(r*gam(k)*(p + pinf(k)))
      end do
      p = p - f/df
    end do
  end function
end module
program fp
  use eq
  implicit none
  integer, parameter :: n = 1000000
  real(8), allocatable :: a(:), pg(:), ph(:)
  integer :: i
  allocate(a(n), pg(n), ph(n))
  do i = 1, n
    a(i) = 1d-6 + (1 - 2d-6)*(i - 1)/(n - 1)
  end do
  !$omp target teams distribute parallel do map(to:a) map(from:pg)
  do i = 1, n
    pg(i) = relax(a(i))
  end do
  do i = 1, n
    ph(i) = relax(a(i))
  end do
  print '(a,es10.2)', ' max |gpu-host|/|host| = ', maxval(abs(pg - ph)/abs(ph))
end program
