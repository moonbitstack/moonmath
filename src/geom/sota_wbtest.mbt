// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "bezier arclen inv_arclen and flatten" {
  let q = QuadBez2::new(
    @f64.Vec2::new(0.0, 0.0),
    @f64.Vec2::new(5.0, 10.0),
    @f64.Vec2::new(10.0, 0.0),
  )
  let ql = q.arclen()
  assert_true(ql > 10.0 && ql < 20.0)
  assert_true(q.flatten(tol=0.1).length() > 4)

  let c = CubicBez2::new(
    @f64.Vec2::new(0.0, 0.0),
    @f64.Vec2::new(0.0, 10.0),
    @f64.Vec2::new(10.0, 10.0),
    @f64.Vec2::new(10.0, 0.0),
  )
  let total = c.arclen()
  let half_t = c.inv_arclen(0.5 * total)
  assert_true((half_t - 0.5).abs() < 1.0e-4)
  assert_true(c.tight_aabb().max.y > 7.0)
}

///|
test "catmull rom and elliptic arc" {
  let s = CatmullRom2::new(
    @f64.Vec2::new(-1.0, 0.0),
    @f64.Vec2::new(0.0, 0.0),
    @f64.Vec2::new(2.0, 0.0),
    @f64.Vec2::new(3.0, 0.0),
  )
  assert_true((s.eval(0.5).x - 1.0).abs() < 1.0e-12)
  let arc = EllipticArc2::new(
    @f64.Vec2::new(0.0, 0.0),
    @f64.Vec2::new(1.0, 1.0),
    0.0,
    @math.PI,
  )
  assert_true((arc.arclen() - @math.PI).abs() < 1.0e-8)
}

///|
test "exact geometric predicates on near-degenerate points" {
  let a = @f64.Vec2::new(0.0, 0.0)
  let b = @f64.Vec2::new(1.0, 1.0)
  let c = @f64.Vec2::new(2.0, 2.0 + 1.0e-14)
  assert_true(orient2d_exact(a, b, c) > 0.0)
  let p0 = @f64.Vec2::new(1.0, 0.0)
  let p1 = @f64.Vec2::new(0.0, 1.0)
  let p2 = @f64.Vec2::new(-1.0, 0.0)
  assert_true(incircle_exact(p0, p1, p2, @f64.Vec2::new(0.0, 0.0)) > 0.0)
  assert_true(incircle_exact(p0, p1, p2, @f64.Vec2::new(2.0, 0.0)) < 0.0)
}
