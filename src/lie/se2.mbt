// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Planar rigid-body transformation group `SE(2) = SO(2) ⋉ R^2`.
#derive(Eq, @debug.Debug)
pub struct Se2 {
  rot : So2
  tx : Double
  ty : Double
}

///|
/// Identity transform in `SE(2)`.
pub fn Se2::identity() -> Se2 {
  { rot: So2::identity(), tx: 0.0, ty: 0.0, }
}

///|
/// Exponential map `se(2) -> SE(2)` from twist `(vx, vy, omega)`.
pub fn Se2::exp(vx : Double, vy : Double, omega : Double) -> Se2 {
  let rot = So2::exp(omega)
  let (a, b) = if omega.abs() < 1.0e-8 {
    (1.0 - omega * omega / 6.0, 0.5 * omega)
  } else {
    (@math.sin(omega) / omega, (1.0 - @math.cos(omega)) / omega)
  }
  { rot, tx: a * vx - b * vy, ty: b * vx + a * vy, }
}

///|
/// Logarithm map `SE(2) -> se(2)` returning twist `(vx, vy, omega)`.
pub fn Se2::log(self : Se2) -> (Double, Double, Double) {
  let omega = self.rot.log()
  let (a, b) = if omega.abs() < 1.0e-8 {
    (1.0 - omega * omega / 12.0, 0.5 * omega)
  } else {
    let half = 0.5 * omega
    let half_tan = @math.sin(half) / @math.cos(half)
    (half / half_tan, half)
  }
  (a * self.tx + b * self.ty, -b * self.tx + a * self.ty, omega)
}

///|
/// Rotation part of the transform.
pub fn Se2::rotation(self : Se2) -> So2 {
  self.rot
}

///|
/// Translation `(tx, ty)` of the transform.
pub fn Se2::translation(self : Se2) -> (Double, Double) {
  (self.tx, self.ty)
}

///|
/// Group inverse `T^-1`.
pub fn Se2::inverse(self : Se2) -> Se2 {
  let r_inv = self.rot.inverse()
  let (ix, iy) = r_inv.act(-self.tx, -self.ty)
  { rot: r_inv, tx: ix, ty: iy, }
}

///|
/// Group composition `self * other`.
pub fn Se2::compose(self : Se2, other : Se2) -> Se2 {
  let (rx, ry) = self.rot.act(other.tx, other.ty)
  { rot: self.rot.compose(other.rot), tx: rx + self.tx, ty: ry + self.ty, }
}

///|
/// Transforms a 2D point `(x, y)`.
pub fn Se2::act(self : Se2, x : Double, y : Double) -> (Double, Double) {
  let (rx, ry) = self.rot.act(x, y)
  (rx + self.tx, ry + self.ty)
}

///|
/// 3x3 adjoint matrix `Ad(T)` (row-major).
pub fn Se2::adjoint(self : Se2) -> Array[Double] {
  [
    self.rot.c,
    -self.rot.s,
    self.ty,
    self.rot.s,
    self.rot.c,
    -self.tx,
    0.0,
    0.0,
    1.0,
  ]
}

///|
/// 3x3 Lie algebra matrix `hat(vx, vy, omega)` (row-major).
pub fn Se2::hat(vx : Double, vy : Double, omega : Double) -> Array[Double] {
  [0.0, -omega, vx, omega, 0.0, vy, 0.0, 0.0, 0.0]
}

///|
/// Inverse `vee` operator extracting `(vx, vy, omega)` from a 3x3 `se(2)` matrix.
pub fn Se2::vee(m : Array[Double]) -> (Double, Double, Double) {
  (m[2], m[5], 0.5 * (m[3] - m[1]))
}

///|
/// Analytical 3x3 left Jacobian `J_l(vx, vy, omega)` of `SE(2)` (row-major).
pub fn Se2::left_jac(vx : Double, vy : Double, omega : Double) -> Array[Double] {
  let w2 = omega * omega
  let (a, b) = if omega.abs() < 1.0e-6 {
    (1.0 - w2 / 6.0, 0.5 * omega - w2 * omega / 24.0)
  } else {
    (@math.sin(omega) / omega, (1.0 - @math.cos(omega)) / omega)
  }
  let (c, d) = if omega.abs() < 1.0e-6 {
    (0.5 - w2 / 24.0, omega / 6.0)
  } else {
    ((1.0 - @math.cos(omega)) / w2, (omega - @math.sin(omega)) / (w2 * omega))
  }
  [a, -b, d * vx + c * vy, b, a, -c * vx + d * vy, 0.0, 0.0, 1.0]
}

///|
/// Analytical 3x3 right Jacobian `J_r(vx, vy, omega) = J_l(-vx, -vy, -omega)`.
pub fn Se2::right_jac(
  vx : Double,
  vy : Double,
  omega : Double,
) -> Array[Double] {
  Se2::left_jac(-vx, -vy, -omega)
}
