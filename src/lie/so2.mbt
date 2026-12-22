// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Planar rotation group `SO(2)` represented as a unit complex pair `(cos, sin)`.
#derive(Eq, @debug.Debug)
pub struct So2 {
  c : Double
  s : Double
}

///|
/// Identity rotation in `SO(2)`.
pub fn So2::identity() -> So2 {
  { c: 1.0, s: 0.0, }
}

///|
/// Exponential map `so(2) -> SO(2)` from angle `theta` (radians).
pub fn So2::exp(theta : Double) -> So2 {
  { c: @math.cos(theta), s: @math.sin(theta), }
}

///|
/// Logarithm map `SO(2) -> so(2)` returning angle in `(-pi, pi]`.
pub fn So2::log(self : So2) -> Double {
  @math.atan2(self.s, self.c)
}

///|
/// Cosine component of the rotation.
pub fn So2::cos(self : So2) -> Double {
  self.c
}

///|
/// Sine component of the rotation.
pub fn So2::sin(self : So2) -> Double {
  self.s
}

///|
/// Re-normalizes `(c, s)` onto the unit circle.
pub fn So2::normalize(self : So2) -> So2 {
  let n = (self.c * self.c + self.s * self.s).sqrt()
  if n == 0.0 {
    So2::identity()
  } else {
    { c: self.c / n, s: self.s / n, }
  }
}

///|
/// Group inverse `R^-1 = R^T`.
pub fn So2::inverse(self : So2) -> So2 {
  { c: self.c, s: -self.s, }
}

///|
/// Group composition `self * other`.
pub fn So2::compose(self : So2, other : So2) -> So2 {
  {
    c: self.c * other.c - self.s * other.s,
    s: self.s * other.c + self.c * other.s,
  }
}

///|
/// Rotates a 2D vector `(x, y)`.
pub fn So2::act(self : So2, x : Double, y : Double) -> (Double, Double) {
  (self.c * x - self.s * y, self.s * x + self.c * y)
}

///|
/// Skew-symmetric `hat` operator mapping angle `theta` to 2x2 matrix entries.
pub fn So2::hat(theta : Double) -> Array[Double] {
  [0.0, -theta, theta, 0.0]
}

///|
/// Inverse `vee` operator extracting angle from a 2x2 skew-symmetric matrix.
pub fn So2::vee(mat : Array[Double]) -> Double {
  0.5 * (mat[2] - mat[1])
}

///|
/// Adjoint action of `SO(2)` (identity on abelian `so(2)`).
pub fn So2::adjoint(_self : So2) -> Double {
  1.0
}

///|
/// Geodesic interpolation between `self` and `other` at `t` in `[0, 1]`.
pub fn So2::slerp(self : So2, other : So2, t : Double) -> So2 {
  self.compose(So2::exp(self.inverse().compose(other).log() * t))
}
