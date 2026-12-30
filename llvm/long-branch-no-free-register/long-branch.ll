define amdgpu_kernel void @f(i32 %c) "amdgpu-num-vgpr"="1" "amdgpu-num-sgpr"="14" {
  %v0 = call i32 asm sideeffect "", "={v0}"()
  %s0 = call i32 asm sideeffect "", "={s0}"()
  %s1 = call i32 asm sideeffect "", "={s1}"()
  %s2 = call i32 asm sideeffect "", "={s2}"()
  %s3 = call i32 asm sideeffect "", "={s3}"()
  %s4 = call i32 asm sideeffect "", "={s4}"()
  %s5 = call i32 asm sideeffect "", "={s5}"()
  %s6 = call i32 asm sideeffect "", "={s6}"()
  %vcc = call i64 asm sideeffect "", "={vcc}"()
  %b = icmp eq i32 %c, 0
  br i1 %b, label %far, label %near
near:
  call void asm sideeffect ".space 131072", ""()
  br label %far
far:
  call void asm sideeffect "", "{v0},{s0},{s1},{s2},{s3},{s4},{s5},{s6},{vcc}"(i32 %v0, i32 %s0, i32 %s1, i32 %s2, i32 %s3, i32 %s4, i32 %s5, i32 %s6, i64 %vcc)
  ret void
}
