! nvfortran -mp=gpu at -O2 and above: "!$omp target update from(buf(0:hi))" in xchg transfers all of buf (8,920,000
! bytes), not the section (800,000 / 2,400,000 / 4,000,000 bytes). -O0/-O1 transfer the section. See README.md.
! Run as "./repro 1" (bc(1) from the command line, so nothing below is a compile-time constant).
module m
    implicit none
    real(8), private, allocatable, dimension(:) :: buf
    !$omp declare target (buf)
    integer :: bc(2), counts(3)
contains
    subroutine init(n)
        integer(8), intent(in) :: n
        allocate (buf(0:n - 1)); buf = 1
        !$omp target enter data map(always,alloc:buf)
    end subroutine init

    ! A halo exchange's host staging: hi from the number of MPI neighbours and the face size.
    subroutine xchg(dir)
        integer, intent(in) :: dir
        integer             :: nt, s, buffer_count
        integer(8)          :: hi

        buffer_count = counts(dir)
        nt = 0
        do s = 1, 2
            if (bc(s) < 0) cycle
            nt = nt + 1
        end do
        hi = int(nt, 8)*buffer_count - 1
        !$omp target update from(buf(0:hi))
    end subroutine xchg
end module m

program repro
    use m
    implicit none
    character(len=16) :: arg

    call init(1115000_8)
    call get_command_argument(1, arg); read (arg, *) bc(1)
    bc(2) = -1
    counts = [100000, 300000, 500000]
    call xchg(1); call xchg(2); call xchg(3)
end program repro
