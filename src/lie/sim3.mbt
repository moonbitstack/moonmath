// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// 3D similarity transformation group `Sim(3) = (R+ x SO(3)) ⋉ R^3`.
#derive(Eq, @debug.Debug)
pub struct Sim3 {
  scale : Double
  rot : So3
  tx : Double
  ty : Double
  tz : Double
}

///|
/// Identity transform in `Sim(3)`.
pub fn Sim3::identity() -> Sim3 {
  { scale: 1.0, rot: So3::identity(), tx: 0.0, ty: 0.0, tz: 0.0, }
}

///|
/// Constructs a `Sim(3)` transform from positive `scale`, rotation `rot`, and translation `(tx, ty, tz)`.
pub fn Sim3::new(
  scale : Double,
  rot : So3,
  tx : Double,
  ty : Double,
  tz : Double,
) -> Sim3 {
  { scale, rot, tx, ty, tz, }
}

///|
/// Constructs a `Sim(3)` transform from `scale` and a rigid `Se3`.
pub fn Sim3::from_scale_se3(scale : Double, rigid : Se3) -> Sim3 {
  { scale, rot: rigid.rot, tx: rigid.tx, ty: rigid.ty, tz: rigid.tz, }
}

///|
/// Scale factor.
pub fn Sim3::scale(self : Sim3) -> Double {
  self.scale
}

///|
/// Rotation part.
pub fn Sim3::rotation(self : Sim3) -> So3 {
  self.rot
}

///|
/// Translation `(tx, ty, tz)`.
pub fn Sim3::translation(self : Sim3) -> (Double, Double, Double) {
  (self.tx, self.ty, self.tz)
}

///|
fn mat3_mul(a : Array[Double], b : Array[Double]) -> Array[Double] {
  let out = Array::make(9, 0.0)
  for i in 0..<3 {
    for j in 0..<3 {
      let mut s = 0.0
      for p in 0..<3 {
        s = s + a[i * 3 + p] * b[p * 3 + j]
      }
      out[i * 3 + j] = s
    }
  }
  out
}

///|
fn sim3_w_matrix(
  wx : Double,
  wy : Double,
  wz : Double,
  sigma : Double,
) -> Array[Double] {
  let theta2 = wx * wx + wy * wy + wz * wz
  let theta = theta2.sqrt()
  let s = @math.exp(sigma)
  let k = So3::hat(wx, wy, wz)
  let k2 = mat3_mul(k, k)
  let a = if sigma.abs() < 1.0e-6 {
    if theta < 1.0e-6 {
      0.5 + sigma / 6.0 - theta2 / 24.0
    } else {
      (1.0 - @math.cos(theta)) / theta2
    }
  } else if theta < 1.0e-6 {
    let e = s
    (e * (sigma - 1.0) + 1.0) / (sigma * sigma)
  } else {
    let st = @math.sin(theta)
    let ct = @math.cos(theta)
    (theta * (1.0 - s * ct) + sigma * s * st) /
    (theta * (sigma * sigma + theta2))
  }
  let b = if sigma.abs() < 1.0e-6 {
    if theta < 1.0e-6 {
      1.0 / 6.0 + sigma / 24.0 - theta2 / 120.0
    } else {
      (theta - @math.sin(theta)) / (theta2 * theta)
    }
  } else if theta < 1.0e-6 {
    let s2 = sigma * sigma
    let s3 = s2 * sigma
    (s * (0.5 * s2 - sigma + 1.0) - 1.0) / s3
  } else {
    let st = @math.sin(theta)
    let ct = @math.cos(theta)
    let c0 = (s - 1.0) / sigma
    let c1 = (theta * (1.0 - s * ct) + sigma * s * st) /
      (theta * (sigma * sigma + theta2))
    (c0 - 1.0 - sigma * c1) / theta2
  }
  let c0 = if sigma.abs() < 1.0e-6 {
    1.0 + 0.5 * sigma + sigma * sigma / 6.0
  } else {
    (s - 1.0) / sigma
  }
  let out = Array::make(9, 0.0)
  for i in 0..<3 {
    for j in 0..<3 {
      let id = if i == j { c0 } else { 0.0 }
      out[i * 3 + j] = id + a * k[i * 3 + j] + b * k2[i * 3 + j]
    }
  }
  out
}

///|
fn mat3_inv(m : Array[Double]) -> Array[Double] {
  let c00 = m[4] * m[8] - m[5] * m[7]
  let c01 = m[5] * m[6] - m[3] * m[8]
  let c02 = m[3] * m[7] - m[4] * m[6]
  let det = m[0] * c00 + m[1] * c01 + m[2] * c02
  let inv = 1.0 / det
  [
    c00 * inv,
    (m[2] * m[7] - m[1] * m[8]) * inv,
    (m[1] * m[5] - m[2] * m[4]) * inv,
    c01 * inv,
    (m[0] * m[8] - m[2] * m[6]) * inv,
    (m[2] * m[3] - m[0] * m[5]) * inv,
    c02 * inv,
    (m[1] * m[6] - m[0] * m[7]) * inv,
    (m[0] * m[4] - m[1] * m[3]) * inv,
  ]
}

///|
/// Exponential map `sim(3) -> Sim(3)` from `(vx, vy, vz, wx, wy, wz, sigma)`.
pub fn Sim3::exp(
  vx : Double,
  vy : Double,
  vz : Double,
  wx : Double,
  wy : Double,
  wz : Double,
  sigma : Double,
) -> Sim3 {
  let scale = @math.exp(sigma)
  let rot = So3::exp(wx, wy, wz)
  let w = sim3_w_matrix(wx, wy, wz, sigma)
  {
    scale,
    rot,
    tx: w[0] * vx + w[1] * vy + w[2] * vz,
    ty: w[3] * vx + w[4] * vy + w[5] * vz,
    tz: w[6] * vx + w[7] * vy + w[8] * vz,
  }
}

///|
/// Logarithm map `Sim(3) -> sim(3)` returning `(vx, vy, vz, wx, wy, wz, sigma)`.
pub fn Sim3::log(
  self : Sim3,
) -> (Double, Double, Double, Double, Double, Double, Double) {
  let sigma = @math.ln(self.scale)
  let (wx, wy, wz) = self.rot.log()
  let w_inv = mat3_inv(sim3_w_matrix(wx, wy, wz, sigma))
  let vx = w_inv[0] * self.tx + w_inv[1] * self.ty + w_inv[2] * self.tz
  let vy = w_inv[3] * self.tx + w_inv[4] * self.ty + w_inv[5] * self.tz
  let vz = w_inv[6] * self.tx + w_inv[7] * self.ty + w_inv[8] * self.tz
  (vx, vy, vz, wx, wy, wz, sigma)
}

///|
/// 4x4 Lie algebra matrix `hat(vx, vy, vz, wx, wy, wz, sigma)` (row-major).
pub fn Sim3::hat(
  vx : Double,
  vy : Double,
  vz : Double,
  wx : Double,
  wy : Double,
  wz : Double,
  sigma : Double,
) -> Array[Double] {
  [
    sigma,
    -wz,
    wy,
    vx,
    wz,
    sigma,
    -wx,
    vy,
    -wy,
    wx,
    sigma,
    vz,
    0.0,
    0.0,
    0.0,
    0.0,
  ]
}

///|
/// Inverse `vee` operator extracting `(vx, vy, vz, wx, wy, wz, sigma)` from a 4x4 `sim(3)` matrix.
pub fn Sim3::vee(
  m : Array[Double],
) -> (Double, Double, Double, Double, Double, Double, Double) {
  let sigma = (m[0] + m[5] + m[10]) / 3.0
  let wx = 0.5 * (m[9] - m[6])
  let wy = 0.5 * (m[2] - m[8])
  let wz = 0.5 * (m[4] - m[1])
  (m[3], m[7], m[11], wx, wy, wz, sigma)
}

///|
/// Group inverse `S^-1`.
pub fn Sim3::inverse(self : Sim3) -> Sim3 {
  let inv_s = 1.0 / self.scale
  let r_inv = self.rot.inverse()
  let (ix, iy, iz) = r_inv.act(
    -self.tx * inv_s,
    -self.ty * inv_s,
    -self.tz * inv_s,
  )
  { scale: inv_s, rot: r_inv, tx: ix, ty: iy, tz: iz, }
}

///|
/// Group composition `self * other`.
pub fn Sim3::compose(self : Sim3, other : Sim3) -> Sim3 {
  let (rx, ry, rz) = self.rot.act(other.tx, other.ty, other.tz)
  {
    scale: self.scale * other.scale,
    rot: self.rot.compose(other.rot),
    tx: self.scale * rx + self.tx,
    ty: self.scale * ry + self.ty,
    tz: self.scale * rz + self.tz,
  }
}

///|
/// Transforms a 3D point `(px, py, pz)`.
pub fn Sim3::act(
  self : Sim3,
  px : Double,
  py : Double,
  pz : Double,
) -> (Double, Double, Double) {
  let (rx, ry, rz) = self.rot.act(px, py, pz)
  (
    self.scale * rx + self.tx,
    self.scale * ry + self.ty,
    self.scale * rz + self.tz,
  )
}

///|
/// 7x7 adjoint matrix `Ad(S)` acting on `[v; omega; sigma]` (row-major).
pub fn Sim3::adjoint(self : Sim3) -> Array[Double] {
  let r = self.rot.matrix()
  let th = So3::hat(self.tx, self.ty, self.tz)
  let tr = mat3_mul(th, r)
  let out = Array::make(49, 0.0)
  for i in 0..<3 {
    for j in 0..<3 {
      out[i * 7 + j] = self.scale * r[i * 3 + j]
      out[i * 7 + (j + 3)] = tr[i * 3 + j]
      out[(i + 3) * 7 + (j + 3)] = r[i * 3 + j]
    }
  }
  out[0 * 7 + 6] = -self.tx
  out[1 * 7 + 6] = -self.ty
  out[2 * 7 + 6] = -self.tz
  out[6 * 7 + 6] = 1.0
  out
}

///|
/// Geodesic interpolation between `self` and `other` at `t` in `[0, 1]`.
pub fn Sim3::slerp(self : Sim3, other : Sim3, t : Double) -> Sim3 {
  let (vx, vy, vz, wx, wy, wz, sigma) = self.inverse().compose(other).log()
  self.compose(
    Sim3::exp(vx * t, vy * t, vz * t, wx * t, wy * t, wz * t, sigma * t),
  )
}

///|
pub impl Manifold for Sim3 with fn tangent_dim(_self) {
  7
}

///|
pub impl Manifold for Sim3 with fn rplus(self, d) {
  self.compose(Sim3::exp(d[0], d[1], d[2], d[3], d[4], d[5], d[6]))
}

///|
pub impl Manifold for Sim3 with fn rminus(self, other) {
  let (vx, vy, vz, wx, wy, wz, sigma) = other.inverse().compose(self).log()
  [vx, vy, vz, wx, wy, wz, sigma]
}

///|
pub impl Manifold for Sim3 with fn lplus(self, d) {
  Sim3::exp(d[0], d[1], d[2], d[3], d[4], d[5], d[6]).compose(self)
}

///|
pub impl Manifold for Sim3 with fn lminus(self, other) {
  let (vx, vy, vz, wx, wy, wz, sigma) = self.compose(other.inverse()).log()
  [vx, vy, vz, wx, wy, wz, sigma]
}
