// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "sim2 exp log roundtrip and act composition" {
  let s = Sim2::exp(1.2, -0.7, 0.45, 0.3)
  let (vx, vy, w, sigma) = s.log()
  let s2 = Sim2::exp(vx, vy, w, sigma)
  assert_true((s2.scale() - s.scale()).abs() < 1.0e-11)
  let (tx, ty) = s.translation()
  let (tx2, ty2) = s2.translation()
  assert_true((tx2 - tx).abs() < 1.0e-11)
  assert_true((ty2 - ty).abs() < 1.0e-11)
  let a = Sim2::exp(0.3, 0.5, 0.8, 0.2)
  let b = Sim2::exp(-0.4, 0.2, -0.3, -0.1)
  let (p1x, p1y) = a.compose(b).act(2.0, -1.5)
  let (bx, by) = b.act(2.0, -1.5)
  let (p2x, p2y) = a.act(bx, by)
  assert_true((p1x - p2x).abs() < 1.0e-11)
  assert_true((p1y - p2y).abs() < 1.0e-11)
}

///|
test "sim3 exp log roundtrip and inverse" {
  let s = Sim3::exp(0.5, -0.8, 1.1, 0.2, -0.3, 0.4, 0.25)
  let (vx, vy, vz, wx, wy, wz, sigma) = s.log()
  let s2 = Sim3::exp(vx, vy, vz, wx, wy, wz, sigma)
  assert_true((s2.scale() - s.scale()).abs() < 1.0e-10)
  let (tx, ty, tz) = s.translation()
  let (tx2, ty2, tz2) = s2.translation()
  assert_true((tx2 - tx).abs() < 1.0e-10)
  assert_true((ty2 - ty).abs() < 1.0e-10)
  assert_true((tz2 - tz).abs() < 1.0e-10)
  let id = s.compose(s.inverse())
  let (ix, iy, iz) = id.translation()
  assert_true((id.scale() - 1.0).abs() < 1.0e-11)
  assert_true(ix.abs() < 1.0e-11 && iy.abs() < 1.0e-11 && iz.abs() < 1.0e-11)
}

///|
test "manifold rplus rminus roundtrip" {
  let a = Se3::exp(1.0, 2.0, -0.5, 0.1, -0.2, 0.3)
  let b = Se3::exp(-0.5, 0.3, 0.8, -0.3, 0.1, 0.2)
  let delta = Manifold::rminus(b, a)
  let b2 = Manifold::rplus(a, delta)
  let (tx, ty, tz) = b.translation()
  let (tx2, ty2, tz2) = b2.translation()
  assert_true((tx - tx2).abs() < 1.0e-11)
  assert_true((ty - ty2).abs() < 1.0e-11)
  assert_true((tz - tz2).abs() < 1.0e-11)
  assert_eq(Manifold::tangent_dim(a), 6)
}

///|
test "se3 hat vee and left_jac small angle" {
  let m = Se3::hat(1.0, 2.0, 3.0, 0.1, 0.2, 0.3)
  let (vx, vy, vz, wx, wy, wz) = Se3::vee(m)
  assert_true((vx - 1.0).abs() < 1.0e-12)
  assert_true((vy - 2.0).abs() < 1.0e-12)
  assert_true((vz - 3.0).abs() < 1.0e-12)
  assert_true((wx - 0.1).abs() < 1.0e-12)
  assert_true((wy - 0.2).abs() < 1.0e-12)
  assert_true((wz - 0.3).abs() < 1.0e-12)
  let jl = Se3::left_jac(0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
  for i in 0..<6 {
    assert_true((jl[i * 6 + i] - 1.0).abs() < 1.0e-12)
  }
}

///|
test "se2 hat vee and left_jac" {
  let m = Se2::hat(2.0, -3.0, 0.5)
  let (vx, vy, w) = Se2::vee(m)
  assert_true((vx - 2.0).abs() < 1.0e-12)
  assert_true((vy + 3.0).abs() < 1.0e-12)
  assert_true((w - 0.5).abs() < 1.0e-12)
  let jl = Se2::left_jac(0.0, 0.0, 0.0)
  assert_true((jl[0] - 1.0).abs() < 1.0e-12)
  assert_true((jl[4] - 1.0).abs() < 1.0e-12)
  assert_true((jl[8] - 1.0).abs() < 1.0e-12)
}
