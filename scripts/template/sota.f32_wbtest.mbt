// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "bvec comparisons select and bitmask" {
  let a = Vec3::new(1.0, 5.0, 3.0)
  let b = Vec3::new(2.0, 4.0, 3.0)
  let lt = a.cmplt(b)
  assert_true(lt.any())
  assert_false(lt.all())
  assert_eq(lt.bitmask(), 1U)
  let picked = Vec3::select(lt, a, b)
  assert_eq(picked, Vec3::new(1.0, 4.0, 3.0))
  let m2 = BVec2::new(true, false)
  assert_eq(m2.bit_not().bitmask(), 2U)
  assert_eq(m2.bit_or(BVec2::new(false, true)).all(), true)
  let m4 = Vec4::new(1.0, 2.0, 3.0, 4.0).cmpeq(Vec4::new(1.0, 0.0, 3.0, 0.0))
  assert_eq(m4.bitmask(), 5U)
}

///|
test "reverse z projection and quat squad" {
  let p = Mat4::perspective_reverse_z(half_pi, 1.0, 0.1, 100.0)
  let near = p.mul_vec4(Vec4::new(0.0, 0.0, -0.1, 1.0))
  let far = p.mul_vec4(Vec4::new(0.0, 0.0, -100.0, 1.0))
  assert_true(approx(near.z / near.w, 1.0))
  assert_true(approx(far.z / far.w, 0.0))
  let pi_inf = Mat4::perspective_infinite_reverse_z(half_pi, 1.0, 0.1)
  let near_inf = pi_inf.mul_vec4(Vec4::new(0.0, 0.0, -0.1, 1.0))
  assert_true(approx(near_inf.z / near_inf.w, 1.0))

  let q0 = Quat::identity()
  let q1 = Quat::from_axis_angle(Vec3::unit_y(), half_pi)
  assert_true(q0.squad(q0, q1, q1, 0.0).approx(q0))
  assert_true(q0.squad(q0, q1, q1, 1.0).approx(q1))
}
