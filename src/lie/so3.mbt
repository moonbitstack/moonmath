// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// 3D rotation group `SO(3)` backed by a unit quaternion `(w, x, y, z)`.
#derive(Eq, @debug.Debug)
pub struct So3 {
  w : Double
  x : Double
  y : Double
  z : Double
}

///|
/// Identity rotation in `SO(3)`.
pub fn So3::identity() -> So3 {
  { w: 1.0, x: 0.0, y: 0.0, z: 0.0, }
}

///|
/// Skew-symmetric 3x3 matrix `hat(omega)` (row-major).
pub fn So3::hat(wx : Double, wy : Double, wz : Double) -> Array[Double] {
  [0.0, -wz, wy, wz, 0.0, -wx, -wy, wx, 0.0]
}

///|
/// Extracts `(wx, wy, wz)` from a 3x3 skew-symmetric matrix (row-major).
pub fn So3::vee(m : Array[Double]) -> (Double, Double, Double) {
  (0.5 * (m[7] - m[5]), 0.5 * (m[2] - m[6]), 0.5 * (m[3] - m[1]))
}

///|
/// Exponential map `so(3) -> SO(3)` using small-angle Taylor stabilization.
pub fn So3::exp(wx : Double, wy : Double, wz : Double) -> So3 {
  let theta2 = wx * wx + wy * wy + wz * wz
  let theta = theta2.sqrt()
  let half = 0.5 * theta
  let scale = if theta < 1.0e-8 {
    0.5 - theta2 / 48.0
  } else {
    @math.sin(half) / theta
  }
  let w = if theta < 1.0e-8 { 1.0 - theta2 / 8.0 } else { @math.cos(half) }
  { w, x: wx * scale, y: wy * scale, z: wz * scale, }
}

///|
/// Logarithm map `SO(3) -> so(3)` returning axis-angle vector `(wx, wy, wz)`.
pub fn So3::log(self : So3) -> (Double, Double, Double) {
  let s = if self.w < 0.0 { -1.0 } else { 1.0 }
  let w = self.w * s
  let x = self.x * s
  let y = self.y * s
  let z = self.z * s
  let v_norm = (x * x + y * y + z * z).sqrt()
  let scale = if v_norm < 1.0e-8 {
    2.0 / w
  } else {
    2.0 * @math.atan2(v_norm, w) / v_norm
  }
  (x * scale, y * scale, z * scale)
}

///|
/// Group inverse `R^-1 = q*`.
pub fn So3::inverse(self : So3) -> So3 {
  { w: self.w, x: -self.x, y: -self.y, z: -self.z, }
}

///|
/// Normalizes the backing quaternion to unit length.
pub fn So3::normalize(self : So3) -> So3 {
  let n = (self.w * self.w + self.x * self.x + self.y * self.y + self.z * self.z).sqrt()
  if n == 0.0 {
    So3::identity()
  } else {
    { w: self.w / n, x: self.x / n, y: self.y / n, z: self.z / n, }
  }
}

///|
/// Group composition `self * other`.
pub fn So3::compose(self : So3, other : So3) -> So3 {
  {
    w: self.w * other.w - self.x * other.x - self.y * other.y - self.z * other.z,
    x: self.w * other.x + self.x * other.w + self.y * other.z - self.z * other.y,
    y: self.w * other.y - self.x * other.z + self.y * other.w + self.z * other.x,
    z: self.w * other.z + self.x * other.y - self.y * other.x + self.z * other.w,
  }
}

///|
/// Converts to a 3x3 row-major rotation matrix.
pub fn So3::matrix(self : So3) -> Array[Double] {
  let xx = self.x * self.x
  let yy = self.y * self.y
  let zz = self.z * self.z
  let xy = self.x * self.y
  let xz = self.x * self.z
  let yz = self.y * self.z
  let wx = self.w * self.x
  let wy = self.w * self.y
  let wz = self.w * self.z
  [
    1.0 - 2.0 * (yy + zz),
    2.0 * (xy - wz),
    2.0 * (xz + wy),
    2.0 * (xy + wz),
    1.0 - 2.0 * (xx + zz),
    2.0 * (yz - wx),
    2.0 * (xz - wy),
    2.0 * (yz + wx),
    1.0 - 2.0 * (xx + yy),
  ]
}

///|
/// Rotates a 3D vector `(vx, vy, vz)`.
pub fn So3::act(
  self : So3,
  vx : Double,
  vy : Double,
  vz : Double,
) -> (Double, Double, Double) {
  let m = self.matrix()
  (
    m[0] * vx + m[1] * vy + m[2] * vz,
    m[3] * vx + m[4] * vy + m[5] * vz,
    m[6] * vx + m[7] * vy + m[8] * vz,
  )
}

///|
/// Adjoint matrix `Ad(R) = R` (row-major 3x3).
pub fn So3::adjoint(self : So3) -> Array[Double] {
  self.matrix()
}

///|
/// Left Jacobian `J_l(omega)` of `SO(3)` (row-major 3x3).
pub fn So3::left_jac(wx : Double, wy : Double, wz : Double) -> Array[Double] {
  let theta2 = wx * wx + wy * wy + wz * wz
  let theta = theta2.sqrt()
  let k = So3::hat(wx, wy, wz)
  let c1 = if theta < 1.0e-6 {
    0.5 - theta2 / 24.0
  } else {
    (1.0 - @math.cos(theta)) / theta2
  }
  let c2 = if theta < 1.0e-6 {
    1.0 / 6.0 - theta2 / 120.0
  } else {
    (theta - @math.sin(theta)) / (theta2 * theta)
  }
  let out = [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0]
  for i in 0..<3 {
    for j in 0..<3 {
      let mut k2 = 0.0
      for p in 0..<3 {
        k2 = k2 + k[i * 3 + p] * k[p * 3 + j]
      }
      out[i * 3 + j] = out[i * 3 + j] + c1 * k[i * 3 + j] + c2 * k2
    }
  }
  out
}

///|
/// Geodesic interpolation (`slerp`) between `self` and `other` at `t` in `[0, 1]`.
pub fn So3::slerp(self : So3, other : So3, t : Double) -> So3 {
  let (wx, wy, wz) = self.inverse().compose(other).log()
  self.compose(So3::exp(wx * t, wy * t, wz * t))
}
