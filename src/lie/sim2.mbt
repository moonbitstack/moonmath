// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// 2D similarity transformation group `Sim(2) = (R+ x SO(2)) ⋉ R^2`.
#derive(Eq, @debug.Debug)
pub struct Sim2 {
  scale : Double
  rot : So2
  tx : Double
  ty : Double
}

///|
/// Identity transform in `Sim(2)`.
pub fn Sim2::identity() -> Sim2 {
  { scale: 1.0, rot: So2::identity(), tx: 0.0, ty: 0.0, }
}

///|
/// Constructs a `Sim(2)` transform from positive `scale`, rotation `rot`, and translation `(tx, ty)`.
pub fn Sim2::new(scale : Double, rot : So2, tx : Double, ty : Double) -> Sim2 {
  { scale, rot, tx, ty, }
}

///|
/// Constructs a `Sim(2)` transform from `scale` and a rigid `Se2`.
pub fn Sim2::from_scale_se2(scale : Double, rigid : Se2) -> Sim2 {
  { scale, rot: rigid.rot, tx: rigid.tx, ty: rigid.ty, }
}

///|
/// Scale factor.
pub fn Sim2::scale(self : Sim2) -> Double {
  self.scale
}

///|
/// Rotation part.
pub fn Sim2::rotation(self : Sim2) -> So2 {
  self.rot
}

///|
/// Translation `(tx, ty)`.
pub fn Sim2::translation(self : Sim2) -> (Double, Double) {
  (self.tx, self.ty)
}

///|
/// Exponential map `sim(2) -> Sim(2)` from `(vx, vy, omega, sigma)`.
pub fn Sim2::exp(
  vx : Double,
  vy : Double,
  omega : Double,
  sigma : Double,
) -> Sim2 {
  let s = @math.exp(sigma)
  let rot = So2::exp(omega)
  let (a, b) = if sigma.abs() < 1.0e-8 && omega.abs() < 1.0e-8 {
    (1.0 + 0.5 * sigma, 0.5 * omega)
  } else {
    let denom = sigma * sigma + omega * omega
    let sc = s * rot.c - 1.0
    let ss = s * rot.s
    ((sigma * sc + omega * ss) / denom, (sigma * ss - omega * sc) / denom)
  }
  { scale: s, rot, tx: a * vx - b * vy, ty: b * vx + a * vy, }
}

///|
/// Logarithm map `Sim(2) -> sim(2)` returning `(vx, vy, omega, sigma)`.
pub fn Sim2::log(self : Sim2) -> (Double, Double, Double, Double) {
  let sigma = @math.ln(self.scale)
  let omega = self.rot.log()
  let (a, b) = if sigma.abs() < 1.0e-8 && omega.abs() < 1.0e-8 {
    (1.0 + 0.5 * sigma, 0.5 * omega)
  } else {
    let denom = sigma * sigma + omega * omega
    let sc = self.scale * self.rot.c - 1.0
    let ss = self.scale * self.rot.s
    ((sigma * sc + omega * ss) / denom, (sigma * ss - omega * sc) / denom)
  }
  let w_det = a * a + b * b
  let vx = (a * self.tx + b * self.ty) / w_det
  let vy = (-b * self.tx + a * self.ty) / w_det
  (vx, vy, omega, sigma)
}

///|
/// 3x3 Lie algebra matrix `hat(vx, vy, omega, sigma)` (row-major).
pub fn Sim2::hat(
  vx : Double,
  vy : Double,
  omega : Double,
  sigma : Double,
) -> Array[Double] {
  [sigma, -omega, vx, omega, sigma, vy, 0.0, 0.0, 0.0]
}

///|
/// Inverse `vee` operator extracting `(vx, vy, omega, sigma)` from a 3x3 `sim(2)` matrix.
pub fn Sim2::vee(m : Array[Double]) -> (Double, Double, Double, Double) {
  (m[2], m[5], 0.5 * (m[3] - m[1]), 0.5 * (m[0] + m[4]))
}

///|
/// Group inverse `S^-1`.
pub fn Sim2::inverse(self : Sim2) -> Sim2 {
  let inv_s = 1.0 / self.scale
  let r_inv = self.rot.inverse()
  let (ix, iy) = r_inv.act(-self.tx * inv_s, -self.ty * inv_s)
  { scale: inv_s, rot: r_inv, tx: ix, ty: iy, }
}

///|
/// Group composition `self * other`.
pub fn Sim2::compose(self : Sim2, other : Sim2) -> Sim2 {
  let (rx, ry) = self.rot.act(other.tx, other.ty)
  {
    scale: self.scale * other.scale,
    rot: self.rot.compose(other.rot),
    tx: self.scale * rx + self.tx,
    ty: self.scale * ry + self.ty,
  }
}

///|
/// Transforms a 2D point `(px, py)`.
pub fn Sim2::act(self : Sim2, px : Double, py : Double) -> (Double, Double) {
  let (rx, ry) = self.rot.act(px, py)
  (self.scale * rx + self.tx, self.scale * ry + self.ty)
}

///|
/// 4x4 adjoint matrix `Ad(S)` acting on `[vx, vy, omega, sigma]` (row-major).
pub fn Sim2::adjoint(self : Sim2) -> Array[Double] {
  let s = self.scale
  let c = self.rot.c
  let sn = self.rot.s
  [
    s * c,
    -s * sn,
    self.ty,
    -self.tx,
    s * sn,
    s * c,
    -self.tx,
    -self.ty,
    0.0,
    0.0,
    1.0,
    0.0,
    0.0,
    0.0,
    0.0,
    1.0,
  ]
}

///|
/// Geodesic interpolation between `self` and `other` at `t` in `[0, 1]`.
pub fn Sim2::slerp(self : Sim2, other : Sim2, t : Double) -> Sim2 {
  let (vx, vy, omega, sigma) = self.inverse().compose(other).log()
  self.compose(Sim2::exp(vx * t, vy * t, omega * t, sigma * t))
}

///|
pub impl Manifold for Sim2 with fn tangent_dim(_self) {
  4
}

///|
pub impl Manifold for Sim2 with fn rplus(self, d) {
  self.compose(Sim2::exp(d[0], d[1], d[2], d[3]))
}

///|
pub impl Manifold for Sim2 with fn rminus(self, other) {
  let (vx, vy, w, s) = other.inverse().compose(self).log()
  [vx, vy, w, s]
}

///|
pub impl Manifold for Sim2 with fn lplus(self, d) {
  Sim2::exp(d[0], d[1], d[2], d[3]).compose(self)
}

///|
pub impl Manifold for Sim2 with fn lminus(self, other) {
  let (vx, vy, w, s) = self.compose(other.inverse()).log()
  [vx, vy, w, s]
}
