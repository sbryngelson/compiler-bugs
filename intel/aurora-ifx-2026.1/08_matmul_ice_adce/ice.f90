! ifx 2026.1, host compile: "error #5633: Internal compiler error: segmentation violation signal raised".
! The crash happens only with:
!   - -fiopenmp (with or without -fopenmp-targets);
!   - -O1 or higher;
!   - a declare-target routine that calls matmul, inlined into a target region.
! These avoid it: -O0; -fno-inline; writing the product out (b(i) = sum over j of a(i,j)*v(j)); or
! -mllvm -opt-bisect-limit=4. That limit skips Intel's vpo-paropt-target-inline pass, so this pass is necessary.
! The last pass logged before the crash is adce.
! These do not avoid it: -qno-opt-matmul, -heap-arrays, -fno-inline-functions, -inline-level=1, -fp-model=precise.
! In MFC: m_ib_patches (s_get_ib_aabb) and m_compute_levelset (rotations of IB coordinates).
module ib
    implicit none
contains
    subroutine boxes(n, rot)
        integer, intent(in) :: n
        real(8), intent(in) :: rot(3, 3, n)
        real(8) :: b(3)
        integer :: i
        !$omp target teams distribute parallel do private(b) map(to:rot)
        do i = 1, n
            call corner(rot(:, :, i), b)
        end do
    end subroutine boxes

    subroutine corner(a, b)
        !$omp declare target
        real(8), intent(in)  :: a(3, 3)
        real(8), intent(out) :: b(3)
        b = matmul(a, [1d0, 1d0, 1d0])
    end subroutine corner
end module ib
