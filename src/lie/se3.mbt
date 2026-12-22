// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// 3D rigid-body transformation group `SE(3) = SO(3) ⋉ R^3`.
#derive(Eq, @debug.Debug)
pub struct Se3 {
  rot : So3
  tx : Double
  ty : Double
  tz : Double
}

///|
/// Identity transform in `SE(3)`.
pub fn Se3::identity() -> Se3 {
  { rot: So3::identity(), tx: 0.0, ty: 0.0, tz: 0.0, }
}

///|
/// Constructs an `SE(3)` transform from rotation `rot` and translation `(tx, ty, tz)`.
pub fn Se3::new(rot : So3, tx : Double, ty : Double, tz : Double) -> Se3 {
  { rot, tx, ty, tz, }
}

///|
/// Rotation part of the transform.
pub fn Se3::rotation(self : Se3) -> So3 {
  self.rot
}

///|
/// Translation `(tx, ty, tz)` of the transform.
pub fn Se3::translation(self : Se3) -> (Double, Double, Double) {
  (self.tx, self.ty, self.tz)
}

///|
/// Exponential map `se(3) -> SE(3)` from twist `(vx, vy, vz, wx, wy, wz)`.
pub fn Se3::exp(
  vx : Double,
  vy : Double,
  vz : Double,
  wx : Double,
  wy : Double,
  wz : Double,
) -> Se3 {
  let rot = So3::exp(wx, wy, wz)
  let jl = So3::left_jac(wx, wy, wz)
  let tx = jl[0] * vx + jl[1] * vy + jl[2] * vz
  let ty = jl[3] * vx + jl[4] * vy + jl[5] * vz
  let tz = jl[6] * vx + jl[7] * vy + jl[8] * vz
  { rot, tx, ty, tz, }
}

///|
/// Logarithm map `SE(3) -> se(3)` returning twist `(vx, vy, vz, wx, wy, wz)`.
pub fn Se3::log(self : Se3) -> (Double, Double, Double, Double, Double, Double) {
  let (wx, wy, wz) = self.rot.log()
  let theta2 = wx * wx + wy * wy + wz * wz
  let theta = theta2.sqrt()
  let k = So3::hat(wx, wy, wz)
  let c = if theta < 1.0e-6 {
    1.0 / 12.0 + theta2 / 720.0
  } else {
    let half = 0.5 * theta
    (1.0 - theta * @math.cos(half) / (2.0 * @math.sin(half))) / theta2
  }
  let jl_inv = [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0]
  for i in 0..<3 {
    for j in 0..<3 {
      let mut k2 = 0.0
      for p in 0..<3 {
        k2 = k2 + k[i * 3 + p] * k[p * 3 + j]
      }
      jl_inv[i * 3 + j] = jl_inv[i * 3 + j] - 0.5 * k[i * 3 + j] + c * k2
    }
  }
  let vx = jl_inv[0] * self.tx + jl_inv[1] * self.ty + jl_inv[2] * self.tz
  let vy = jl_inv[3] * self.tx + jl_inv[4] * self.ty + jl_inv[5] * self.tz
  let vz = jl_inv[6] * self.tx + jl_inv[7] * self.ty + jl_inv[8] * self.tz
  (vx, vy, vz, wx, wy, wz)
}

///|
/// Group inverse `T^-1`.
pub fn Se3::inverse(self : Se3) -> Se3 {
  let r_inv = self.rot.inverse()
  let (ix, iy, iz) = r_inv.act(-self.tx, -self.ty, -self.tz)
  { rot: r_inv, tx: ix, ty: iy, tz: iz, }
}

///|
/// Group composition `self * other`.
pub fn Se3::compose(self : Se3, other : Se3) -> Se3 {
  let (rx, ry, rz) = self.rot.act(other.tx, other.ty, other.tz)
  {
    rot: self.rot.compose(other.rot),
    tx: rx + self.tx,
    ty: ry + self.ty,
    tz: rz + self.tz,
  }
}

///|
/// Transforms a 3D point `(px, py, pz)`.
pub fn Se3::act(
  self : Se3,
  px : Double,
  py : Double,
  pz : Double,
) -> (Double, Double, Double) {
  let (rx, ry, rz) = self.rot.act(px, py, pz)
  (rx + self.tx, ry + self.ty, rz + self.tz)
}

///|
/// 6x6 adjoint matrix `Ad(T)` acting on `[v; omega]` twists (row-major).
pub fn Se3::adjoint(self : Se3) -> Array[Double] {
  let r = self.rot.matrix()
  let th = So3::hat(self.tx, self.ty, self.tz)
  let out = Array::make(36, 0.0)
  for i in 0..<3 {
    for j in 0..<3 {
      out[i * 6 + j] = r[i * 3 + j]
      out[(i + 3) * 6 + (j + 3)] = r[i * 3 + j]
      let mut tr = 0.0
      for p in 0..<3 {
        tr = tr + th[i * 3 + p] * r[p * 3 + j]
      }
      out[i * 6 + (j + 3)] = tr
    }
  }
  out
}

///|
/// Geodesic interpolation between `self` and `other` at `t` in `[0, 1]`.
pub fn Se3::slerp(self : Se3, other : Se3, t : Double) -> Se3 {
  let (vx, vy, vz, wx, wy, wz) = self.inverse().compose(other).log()
  self.compose(Se3::exp(vx * t, vy * t, vz * t, wx * t, wy * t, wz * t))
}
