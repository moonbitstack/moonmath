// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "SO2/SE2/SO3/SE3 exp-log roundtrip, group inverse, and action invariants" {
  // SO2
  let r2 = @lie.So2::exp(0.7)
  assert_true((r2.log() - 0.7).abs() < 1.0e-12)
  let id2 = r2.compose(r2.inverse())
  assert_true((id2.cos() - 1.0).abs() < 1.0e-12)
  assert_true(id2.sin().abs() < 1.0e-12)
  assert_true((@lie.So2::vee(@lie.So2::hat(1.23)) - 1.23).abs() < 1.0e-12)

  // SE2
  let t2 = @lie.Se2::exp(1.5, -2.0, 0.4)
  let (vx2, vy2, w2) = t2.log()
  assert_true((vx2 - 1.5).abs() < 1.0e-10)
  assert_true((vy2 + 2.0).abs() < 1.0e-10)
  assert_true((w2 - 0.4).abs() < 1.0e-10)
  let (px, py) = t2.inverse().act(t2.act(3.0, -4.0).0, t2.act(3.0, -4.0).1)
  assert_true((px - 3.0).abs() < 1.0e-10)
  assert_true((py + 4.0).abs() < 1.0e-10)

  // SO3
  let r3 = @lie.So3::exp(0.2, -0.3, 0.5)
  let (wx, wy, wz) = r3.log()
  assert_true((wx - 0.2).abs() < 1.0e-10)
  assert_true((wy + 0.3).abs() < 1.0e-10)
  assert_true((wz - 0.5).abs() < 1.0e-10)
  let (vx, vy, vz) = @lie.So3::vee(@lie.So3::hat(1.0, -2.0, 3.0))
  assert_true((vx - 1.0).abs() < 1.0e-12)
  assert_true((vy + 2.0).abs() < 1.0e-12)
  assert_true((vz - 3.0).abs() < 1.0e-12)
  // Small-angle stability
  let small = @lie.So3::exp(1.0e-10, -2.0e-10, 3.0e-10)
  let (sx, sy, sz) = small.log()
  assert_true((sx - 1.0e-10).abs() < 1.0e-15)
  assert_true((sy + 2.0e-10).abs() < 1.0e-15)
  assert_true((sz - 3.0e-10).abs() < 1.0e-15)

  // SE3
  let t3 = @lie.Se3::exp(0.5, -1.0, 2.0, 0.1, -0.2, 0.3)
  let (lvx, lvy, lvz, lwx, lwy, lwz) = t3.log()
  assert_true((lvx - 0.5).abs() < 1.0e-9)
  assert_true((lvy + 1.0).abs() < 1.0e-9)
  assert_true((lvz - 2.0).abs() < 1.0e-9)
  assert_true((lwx - 0.1).abs() < 1.0e-9)
  assert_true((lwy + 0.2).abs() < 1.0e-9)
  assert_true((lwz - 0.3).abs() < 1.0e-9)
  let p = t3.act(1.0, 2.0, 3.0)
  let q = t3.inverse().act(p.0, p.1, p.2)
  assert_true((q.0 - 1.0).abs() < 1.0e-10)
  assert_true((q.1 - 2.0).abs() < 1.0e-10)
  assert_true((q.2 - 3.0).abs() < 1.0e-10)
  assert_eq(t3.adjoint().length(), 36)
}
