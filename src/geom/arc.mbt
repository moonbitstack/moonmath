// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// 2D elliptical arc parameterized by center, radii, start angle, sweep angle, and rotation.
#derive(Eq, @debug.Debug)
pub struct EllipticArc2 {
  /// Arc center point.
  center : @f64.Vec2
  /// Semi-axes radii `(rx, ry)`.
  radii : @f64.Vec2
  /// Starting angle in radians.
  start_angle : Double
  /// Signed angular sweep in radians.
  sweep_angle : Double
  /// Axis rotation in radians.
  rotation : Double
}

///|
/// Constructs an elliptical arc.
pub fn EllipticArc2::new(
  center : @f64.Vec2,
  radii : @f64.Vec2,
  start_angle : Double,
  sweep_angle : Double,
  rotation~ : Double = 0.0,
) -> EllipticArc2 {
  { center, radii, start_angle, sweep_angle, rotation, }
}

///|
/// Evaluates the arc at parameter `t` in `[0, 1]`.
pub fn EllipticArc2::eval(self : EllipticArc2, t : Double) -> @f64.Vec2 {
  let angle = self.start_angle + t * self.sweep_angle
  let lx = self.radii.x * @math.cos(angle)
  let ly = self.radii.y * @math.sin(angle)
  let cr = @math.cos(self.rotation)
  let sr = @math.sin(self.rotation)
  @f64.Vec2::new(
    self.center.x + cr * lx - sr * ly,
    self.center.y + sr * lx + cr * ly,
  )
}

///|
/// First derivative `dP/dt` at parameter `t` in `[0, 1]`.
pub fn EllipticArc2::deriv(self : EllipticArc2, t : Double) -> @f64.Vec2 {
  let angle = self.start_angle + t * self.sweep_angle
  let lx = -self.radii.x * @math.sin(angle) * self.sweep_angle
  let ly = self.radii.y * @math.cos(angle) * self.sweep_angle
  let cr = @math.cos(self.rotation)
  let sr = @math.sin(self.rotation)
  @f64.Vec2::new(cr * lx - sr * ly, sr * lx + cr * ly)
}

///|
/// Arc length via composite 8-point Gauss-Legendre quadrature.
pub fn EllipticArc2::arclen(
  self : EllipticArc2,
  subdivisions~ : Int32 = 8,
) -> Double {
  let n = if subdivisions < 1 { 1 } else { subdivisions }
  let step = 1.0 / n.to_double()
  let mut total = 0.0
  for i in 0..<n {
    let t0 = i.to_double() * step
    let mut seg = 0.0
    for k in 0..<8 {
      seg = seg + gl8_w[k] * self.deriv(t0 + gl8_t[k] * step).length()
    }
    total = total + seg * step
  }
  total
}

///|
/// Samples the arc into `steps + 1` points as a polyline.
pub fn EllipticArc2::flatten(
  self : EllipticArc2,
  steps~ : Int32 = 24,
) -> Array[@f64.Vec2] {
  let n = if steps < 1 { 1 } else { steps }
  let out : Array[@f64.Vec2] = []
  for i in 0..<=n {
    out.push(self.eval(i.to_double() / n.to_double()))
  }
  out
}
