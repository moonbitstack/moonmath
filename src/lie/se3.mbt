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

///|
/// 4x4 Lie algebra matrix `hat(vx, vy, vz, wx, wy, wz)` (row-major).
pub fn Se3::hat(
  vx : Double,
  vy : Double,
  vz : Double,
  wx : Double,
  wy : Double,
  wz : Double,
) -> Array[Double] {
  [0.0, -wz, wy, vx, wz, 0.0, -wx, vy, -wy, wx, 0.0, vz, 0.0, 0.0, 0.0, 0.0]
}

///|
/// Inverse `vee` operator extracting `(vx, vy, vz, wx, wy, wz)` from a 4x4 `se(3)` matrix.
pub fn Se3::vee(
  m : Array[Double],
) -> (Double, Double, Double, Double, Double, Double) {
  (
    m[3],
    m[7],
    m[11],
    0.5 * (m[9] - m[6]),
    0.5 * (m[2] - m[8]),
    0.5 * (m[4] - m[1]),
  )
}

///|
/// Right Jacobian `J_r(omega) = J_l(-omega)` of `SO(3)` (row-major 3x3).
pub fn So3::right_jac(wx : Double, wy : Double, wz : Double) -> Array[Double] {
  So3::left_jac(-wx, -wy, -wz)
}

///|
/// Left Jacobian `J_l(xi)` of `SE(3)` (row-major 6x6) using Barfoot's closed-form `Q` block.
pub fn Se3::left_jac(
  vx : Double,
  vy : Double,
  vz : Double,
  wx : Double,
  wy : Double,
  wz : Double,
) -> Array[Double] {
  let jl_r = So3::left_jac(wx, wy, wz)
  let theta2 = wx * wx + wy * wy + wz * wz
  let theta = theta2.sqrt()
  let rx = So3::hat(vx, vy, vz)
  let wxm = So3::hat(wx, wy, wz)
  let t1 = 0.5
  let (t2, t3, t4) = if theta < 1.0e-5 {
    (
      1.0 / 6.0 - theta2 / 120.0,
      -1.0 / 24.0 + theta2 / 720.0,
      1.0 / 120.0 - theta2 / 5040.0,
    )
  } else {
    let t3p = theta2 * theta
    let t4p = theta2 * theta2
    let t5p = t4p * theta
    let s = @math.sin(theta)
    let c = @math.cos(theta)
    (
      (theta - s) / t3p,
      (theta2 + 2.0 * c - 2.0) / (2.0 * t4p),
      (2.0 * theta - 3.0 * s + theta * c) / (2.0 * t5p),
    )
  }
  let rw = mat3_mul(rx, wxm)
  let wr = mat3_mul(wxm, rx)
  let wrw = mat3_mul(wr, wxm)
  let wwr = mat3_mul(wxm, wr)
  let rww = mat3_mul(rw, wxm)
  let wwrw = mat3_mul(wxm, wrw)
  let q = Array::make(9, 0.0)
  for i in 0..<9 {
    q[i] = t1 * rx[i] +
      t2 * (wr[i] + rw[i] + wrw[i]) +
      t3 * (wwr[i] + rww[i] - 3.0 * wrw[i]) +
      t4 * (wwrw[i] + mat3_mul(wrw, wxm)[i])
  }
  let out = Array::make(36, 0.0)
  for i in 0..<3 {
    for j in 0..<3 {
      out[i * 6 + j] = jl_r[i * 3 + j]
      out[i * 6 + (j + 3)] = q[i * 3 + j]
      out[(i + 3) * 6 + (j + 3)] = jl_r[i * 3 + j]
    }
  }
  out
}

///|
/// Right Jacobian `J_r(xi) = J_l(-xi)` of `SE(3)` (row-major 6x6).
pub fn Se3::right_jac(
  vx : Double,
  vy : Double,
  vz : Double,
  wx : Double,
  wy : Double,
  wz : Double,
) -> Array[Double] {
  Se3::left_jac(-vx, -vy, -vz, -wx, -wy, -wz)
}
