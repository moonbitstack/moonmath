// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// 8-point Gauss-Legendre nodes mapped to `[0, 1]`.
let gl8_t : FixedArray[Double] = [
  0.019855071751231884, 0.10166676129318663, 0.2372337950418355, 0.4082826787521751,
  0.5917173212478249, 0.7627662049581645, 0.8983332387068134, 0.9801449282487681,
]

///|
/// 8-point Gauss-Legendre weights mapped to `[0, 1]`.
let gl8_w : FixedArray[Double] = [
  0.05061426814518813, 0.11119051722668723, 0.15685332293894364, 0.181341891689181,
  0.181341891689181, 0.15685332293894364, 0.11119051722668723, 0.05061426814518813,
]

///|
/// 2D quadratic Bézier curve defined by control points `(p0, p1, p2)`.
#derive(Eq, @debug.Debug)
pub struct QuadBez2 {
  /// Start control point.
  p0 : @f64.Vec2
  /// Quadratic control point.
  p1 : @f64.Vec2
  /// End control point.
  p2 : @f64.Vec2
}

///|
/// Constructs a quadratic Bézier curve.
pub fn QuadBez2::new(
  p0 : @f64.Vec2,
  p1 : @f64.Vec2,
  p2 : @f64.Vec2,
) -> QuadBez2 {
  { p0, p1, p2, }
}

///|
/// Evaluates the curve at parameter `t` in `[0, 1]`.
pub fn QuadBez2::eval(self : QuadBez2, t : Double) -> @f64.Vec2 {
  let u = 1.0 - t
  @f64.Vec2::new(
    u * u * self.p0.x + 2.0 * u * t * self.p1.x + t * t * self.p2.x,
    u * u * self.p0.y + 2.0 * u * t * self.p1.y + t * t * self.p2.y,
  )
}

///|
/// First derivative vector `B'(t)`.
pub fn QuadBez2::deriv(self : QuadBez2, t : Double) -> @f64.Vec2 {
  let u = 1.0 - t
  @f64.Vec2::new(
    2.0 * (u * (self.p1.x - self.p0.x) + t * (self.p2.x - self.p1.x)),
    2.0 * (u * (self.p1.y - self.p0.y) + t * (self.p2.y - self.p1.y)),
  )
}

///|
/// De Casteljau subdivision at `t` into left and right sub-curves.
pub fn QuadBez2::subdivide(self : QuadBez2, t : Double) -> (QuadBez2, QuadBez2) {
  let a = self.p0.lerp(self.p1, t)
  let b = self.p1.lerp(self.p2, t)
  let m = a.lerp(b, t)
  (QuadBez2::new(self.p0, a, m), QuadBez2::new(m, b, self.p2))
}

///|
/// Exact arc length using composite 8-point Gauss-Legendre quadrature.
pub fn QuadBez2::arclen(self : QuadBez2, subdivisions~ : Int32 = 4) -> Double {
  let n = if subdivisions < 1 { 1 } else { subdivisions }
  let step = 1.0 / n.to_double()
  let mut total = 0.0
  for i in 0..<n {
    let t0 = i.to_double() * step
    let mut seg = 0.0
    for k in 0..<8 {
      let d = self.deriv(t0 + gl8_t[k] * step)
      seg = seg + gl8_w[k] * d.length()
    }
    total = total + seg * step
  }
  total
}

///|
/// Adaptive polyline flattening with maximum chordal deviation bounded by `tol`.
pub fn QuadBez2::flatten(
  self : QuadBez2,
  tol~ : Double = 0.25,
) -> Array[@f64.Vec2] {
  let out : Array[@f64.Vec2] = [self.p0]
  fn go(
    c : QuadBez2,
    t : Double,
    depth : Int32,
    acc : Array[@f64.Vec2],
  ) -> Unit {
    let mid = c.p0.midpoint(c.p2)
    let dev = c.p1.distance(mid) * 0.5
    if dev <= t || depth >= 10 {
      acc.push(c.p2)
    } else {
      let (l, r) = c.subdivide(0.5)
      go(l, t, depth + 1, acc)
      go(r, t, depth + 1, acc)
    }
  }
  go(self, tol, 0, out)
  out
}

///|
/// 2D cubic Bézier curve defined by control points `(p0, p1, p2, p3)`.
#derive(Eq, @debug.Debug)
pub struct CubicBez2 {
  /// Start control point.
  p0 : @f64.Vec2
  /// First interior control point.
  p1 : @f64.Vec2
  /// Second interior control point.
  p2 : @f64.Vec2
  /// End control point.
  p3 : @f64.Vec2
}

///|
/// Constructs a cubic Bézier curve.
pub fn CubicBez2::new(
  p0 : @f64.Vec2,
  p1 : @f64.Vec2,
  p2 : @f64.Vec2,
  p3 : @f64.Vec2,
) -> CubicBez2 {
  { p0, p1, p2, p3, }
}

///|
/// Evaluates the curve at parameter `t` in `[0, 1]`.
pub fn CubicBez2::eval(self : CubicBez2, t : Double) -> @f64.Vec2 {
  let u = 1.0 - t
  let u2 = u * u
  let t2 = t * t
  let w0 = u2 * u
  let w1 = 3.0 * u2 * t
  let w2 = 3.0 * u * t2
  let w3 = t2 * t
  @f64.Vec2::new(
    w0 * self.p0.x + w1 * self.p1.x + w2 * self.p2.x + w3 * self.p3.x,
    w0 * self.p0.y + w1 * self.p1.y + w2 * self.p2.y + w3 * self.p3.y,
  )
}

///|
/// First derivative vector `B'(t)`.
pub fn CubicBez2::deriv(self : CubicBez2, t : Double) -> @f64.Vec2 {
  let u = 1.0 - t
  let w0 = 3.0 * u * u
  let w1 = 6.0 * u * t
  let w2 = 3.0 * t * t
  @f64.Vec2::new(
    w0 * (self.p1.x - self.p0.x) +
    w1 * (self.p2.x - self.p1.x) +
    w2 * (self.p3.x - self.p2.x),
    w0 * (self.p1.y - self.p0.y) +
    w1 * (self.p2.y - self.p1.y) +
    w2 * (self.p3.y - self.p2.y),
  )
}

///|
/// De Casteljau subdivision at `t` into left and right sub-curves.
pub fn CubicBez2::subdivide(
  self : CubicBez2,
  t : Double,
) -> (CubicBez2, CubicBez2) {
  let a = self.p0.lerp(self.p1, t)
  let b = self.p1.lerp(self.p2, t)
  let c = self.p2.lerp(self.p3, t)
  let d = a.lerp(b, t)
  let e = b.lerp(c, t)
  let m = d.lerp(e, t)
  (CubicBez2::new(self.p0, a, d, m), CubicBez2::new(m, e, c, self.p3))
}

///|
/// Arc length from `0` to `t` via composite 8-point Gauss-Legendre quadrature.
pub fn CubicBez2::arclen_to(
  self : CubicBez2,
  t : Double,
  subdivisions~ : Int32 = 6,
) -> Double {
  let n = if subdivisions < 1 { 1 } else { subdivisions }
  let step = t / n.to_double()
  let mut total = 0.0
  for i in 0..<n {
    let t0 = i.to_double() * step
    let mut seg = 0.0
    for k in 0..<8 {
      let d = self.deriv(t0 + gl8_t[k] * step)
      seg = seg + gl8_w[k] * d.length()
    }
    total = total + seg * step
  }
  total
}

///|
/// Total arc length over `[0, 1]`.
pub fn CubicBez2::arclen(self : CubicBez2, subdivisions~ : Int32 = 8) -> Double {
  self.arclen_to(1.0, subdivisions~)
}

///|
/// Inverse arc length returning parameter `t` in `[0, 1]` whose arc length equals `target`.
pub fn CubicBez2::inv_arclen(
  self : CubicBez2,
  target : Double,
  eps~ : Double = 1.0e-7,
) -> Double {
  let total = self.arclen()
  if target <= 0.0 || total <= 0.0 {
    return 0.0
  }
  if target >= total {
    return 1.0
  }
  let mut lo = 0.0
  let mut hi = 1.0
  let mut t = target / total
  for _ in 0..<32 {
    let len = self.arclen_to(t, subdivisions=4)
    let err = len - target
    if err.abs() <= eps {
      return t
    }
    if err < 0.0 {
      lo = t
    } else {
      hi = t
    }
    let speed = self.deriv(t).length()
    let next = if speed > 1.0e-12 { t - err / speed } else { 0.5 * (lo + hi) }
    t = if next > lo && next < hi { next } else { 0.5 * (lo + hi) }
  }
  t
}

///|
/// Adaptive polyline flattening with deviation bounded by `tol`.
pub fn CubicBez2::flatten(
  self : CubicBez2,
  tol~ : Double = 0.25,
) -> Array[@f64.Vec2] {
  let out : Array[@f64.Vec2] = [self.p0]
  fn go(
    c : CubicBez2,
    t : Double,
    depth : Int32,
    acc : Array[@f64.Vec2],
  ) -> Unit {
    let l1 = (c.p1.x - (2.0 * c.p0.x + c.p3.x) / 3.0).abs() +
      (c.p1.y - (2.0 * c.p0.y + c.p3.y) / 3.0).abs()
    let l2 = (c.p2.x - (c.p0.x + 2.0 * c.p3.x) / 3.0).abs() +
      (c.p2.y - (c.p0.y + 2.0 * c.p3.y) / 3.0).abs()
    let err = 0.75 * (if l1 > l2 { l1 } else { l2 })
    if err <= t || depth >= 10 {
      acc.push(c.p3)
    } else {
      let (l, r) = c.subdivide(0.5)
      go(l, t, depth + 1, acc)
      go(r, t, depth + 1, acc)
    }
  }
  go(self, tol, 0, out)
  out
}

///|
/// Tight axis-aligned bounding box of the cubic Bézier curve (sampled via extrema).
pub fn CubicBez2::tight_aabb(self : CubicBez2) -> @f64.Aabb2 {
  let mut min_x = @cmp.minimum(self.p0.x, self.p3.x)
  let mut max_x = @cmp.maximum(self.p0.x, self.p3.x)
  let mut min_y = @cmp.minimum(self.p0.y, self.p3.y)
  let mut max_y = @cmp.maximum(self.p0.y, self.p3.y)
  let samples = 32
  for i in 1..<samples {
    let p = self.eval(i.to_double() / samples.to_double())
    if p.x < min_x {
      min_x = p.x
    }
    if p.x > max_x {
      max_x = p.x
    }
    if p.y < min_y {
      min_y = p.y
    }
    if p.y > max_y {
      max_y = p.y
    }
  }
  @f64.Aabb2::new(@f64.Vec2::new(min_x, min_y), @f64.Vec2::new(max_x, max_y))
}
