// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Open manifold contract supporting right and left tangent-space perturbations.
pub(open) trait Manifold {
  fn tangent_dim(Self) -> Int32
  fn rplus(Self, FixedArray[Double]) -> Self
  fn rminus(Self, Self) -> FixedArray[Double]
  fn lplus(Self, FixedArray[Double]) -> Self
  fn lminus(Self, Self) -> FixedArray[Double]
}

///|
pub impl Manifold for So2 with fn tangent_dim(_self) {
  1
}

///|
pub impl Manifold for So2 with fn rplus(self, delta) {
  self.compose(So2::exp(delta[0]))
}

///|
pub impl Manifold for So2 with fn rminus(self, other) {
  [other.inverse().compose(self).log()]
}

///|
pub impl Manifold for So2 with fn lplus(self, delta) {
  So2::exp(delta[0]).compose(self)
}

///|
pub impl Manifold for So2 with fn lminus(self, other) {
  [self.compose(other.inverse()).log()]
}

///|
pub impl Manifold for Se2 with fn tangent_dim(_self) {
  3
}

///|
pub impl Manifold for Se2 with fn rplus(self, d) {
  self.compose(Se2::exp(d[0], d[1], d[2]))
}

///|
pub impl Manifold for Se2 with fn rminus(self, other) {
  let (vx, vy, w) = other.inverse().compose(self).log()
  [vx, vy, w]
}

///|
pub impl Manifold for Se2 with fn lplus(self, d) {
  Se2::exp(d[0], d[1], d[2]).compose(self)
}

///|
pub impl Manifold for Se2 with fn lminus(self, other) {
  let (vx, vy, w) = self.compose(other.inverse()).log()
  [vx, vy, w]
}

///|
pub impl Manifold for So3 with fn tangent_dim(_self) {
  3
}

///|
pub impl Manifold for So3 with fn rplus(self, d) {
  self.compose(So3::exp(d[0], d[1], d[2]))
}

///|
pub impl Manifold for So3 with fn rminus(self, other) {
  let (wx, wy, wz) = other.inverse().compose(self).log()
  [wx, wy, wz]
}

///|
pub impl Manifold for So3 with fn lplus(self, d) {
  So3::exp(d[0], d[1], d[2]).compose(self)
}

///|
pub impl Manifold for So3 with fn lminus(self, other) {
  let (wx, wy, wz) = self.compose(other.inverse()).log()
  [wx, wy, wz]
}

///|
pub impl Manifold for Se3 with fn tangent_dim(_self) {
  6
}

///|
pub impl Manifold for Se3 with fn rplus(self, d) {
  self.compose(Se3::exp(d[0], d[1], d[2], d[3], d[4], d[5]))
}

///|
pub impl Manifold for Se3 with fn rminus(self, other) {
  let (vx, vy, vz, wx, wy, wz) = other.inverse().compose(self).log()
  [vx, vy, vz, wx, wy, wz]
}

///|
pub impl Manifold for Se3 with fn lplus(self, d) {
  Se3::exp(d[0], d[1], d[2], d[3], d[4], d[5]).compose(self)
}

///|
pub impl Manifold for Se3 with fn lminus(self, other) {
  let (vx, vy, vz, wx, wy, wz) = self.compose(other.inverse()).log()
  [vx, vy, vz, wx, wy, wz]
}
