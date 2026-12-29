// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// A 4×4 matrix: everything a 3×3 matrix does, plus the translation a
/// transformation of space needs.
///
/// Column-major, so `c3` is the translation column and `to_array` is exactly the
/// sixteen floats a `mat4x4<f32>` occupies in a storage or uniform buffer. A
/// point is a `Vec4` with `w = 1`, a direction one with `w = 0`, and the fourth
/// row of a projection matrix puts the perspective divide into `w`.
///
/// Values are immutable.
#derive(Eq)
pub(all) struct Mat4 {
  /// The first column.
  c0 : Vec4
  /// The second column.
  c1 : Vec4
  /// The third column.
  c2 : Vec4
  /// The fourth column: the translation, for an affine matrix.
  c3 : Vec4
}

///|
pub extend Mat4 with Eq::{equal, not_equal}

///|
/// The matrix with the four vecs as its columns.
pub fn Mat4::from_cols(c0 : Vec4, c1 : Vec4, c2 : Vec4, c3 : Vec4) -> Mat4 {
  { c0, c1, c2, c3, }
}

///|
/// The matrix with the four vecs as its rows.
pub fn Mat4::from_rows(r0 : Vec4, r1 : Vec4, r2 : Vec4, r3 : Vec4) -> Mat4 {
  {
    c0: { x: r0.x, y: r1.x, z: r2.x, w: r3.x, },
    c1: { x: r0.y, y: r1.y, z: r2.y, w: r3.y, },
    c2: { x: r0.z, y: r1.z, z: r2.z, w: r3.z, },
    c3: { x: r0.w, y: r1.w, z: r2.w, w: r3.w, },
  }
}

///|
/// The matrix from sixteen values in column-major order — the order a
/// `mat4x4<f32>` sits in a buffer in.
///
/// Aborts if the array does not hold sixteen values.
pub fn Mat4::from_array(values : FixedArray[Double]) -> Mat4 {
  guard values.length() == 16 else {
    abort("Mat4::from_array wants 16 values, got \{values.length()}")
  }
  {
    c0: { x: values[0], y: values[1], z: values[2], w: values[3], },
    c1: { x: values[4], y: values[5], z: values[6], w: values[7], },
    c2: { x: values[8], y: values[9], z: values[10], w: values[11], },
    c3: { x: values[12], y: values[13], z: values[14], w: values[15], },
  }
}

///|
/// The identity: the matrix that changes nothing.
pub fn Mat4::identity() -> Mat4 {
  {
    c0: { x: 1.0, y: 0.0, z: 0.0, w: 0.0, },
    c1: { x: 0.0, y: 1.0, z: 0.0, w: 0.0, },
    c2: { x: 0.0, y: 0.0, z: 1.0, w: 0.0, },
    c3: { x: 0.0, y: 0.0, z: 0.0, w: 1.0, },
  }
}

///|
/// The zero matrix: the one that sends everything to the origin and loses `w`.
pub fn Mat4::zero() -> Mat4 {
  { c0: Vec4::zero(), c1: Vec4::zero(), c2: Vec4::zero(), c3: Vec4::zero(), }
}

///|
/// The matrix that scales each axis by the matching component of `s`.
pub fn Mat4::from_scale(s : Vec3) -> Mat4 {
  {
    c0: { x: s.x, y: 0.0, z: 0.0, w: 0.0, },
    c1: { x: 0.0, y: s.y, z: 0.0, w: 0.0, },
    c2: { x: 0.0, y: 0.0, z: s.z, w: 0.0, },
    c3: { x: 0.0, y: 0.0, z: 0.0, w: 1.0, },
  }
}

///|
/// The matrix that moves every point by `t`.
pub fn Mat4::from_translation(t : Vec3) -> Mat4 {
  {
    c0: { x: 1.0, y: 0.0, z: 0.0, w: 0.0, },
    c1: { x: 0.0, y: 1.0, z: 0.0, w: 0.0, },
    c2: { x: 0.0, y: 0.0, z: 1.0, w: 0.0, },
    c3: { x: t.x, y: t.y, z: t.z, w: 1.0, },
  }
}

///|
/// The rotation of `radians` about `axis`, by the right-hand rule.
pub fn Mat4::from_axis_angle(axis : Vec3, radians : Double) -> Mat4 {
  Mat4::from_mat3(Mat3::from_axis_angle(axis, radians))
}

///|
/// The rotation the quaternion holds.
pub fn Mat4::from_quat(q : Quat) -> Mat4 {
  q.to_mat4()
}

///|
/// The rotation the three angles describe, taken in `order`, in radians, read by
/// axis. See `Quat::from_euler` for how the components are read and which orders
/// that reading cannot express.
pub fn Mat4::from_euler(order : EulerOrder, angles : Vec3) -> Mat4 {
  Quat::from_euler(order, angles).to_mat4()
}

///|
/// The rotation the three turns describe, in the order the order names them.
pub fn Mat4::from_euler_turns(order : EulerOrder, turns : Turns) -> Mat4 {
  Quat::from_euler_turns(order, turns).to_mat4()
}

///|
/// The matrix that does what the 3×3 matrix does to `x`, `y` and `z`, and
/// leaves `w` alone.
pub fn Mat4::from_mat3(m : Mat3) -> Mat4 {
  {
    c0: m.c0.to_vec4(0.0),
    c1: m.c1.to_vec4(0.0),
    c2: m.c2.to_vec4(0.0),
    c3: { x: 0.0, y: 0.0, z: 0.0, w: 1.0, },
  }
}

///|
/// Column `index`, counted from zero.
pub fn Mat4::col(self : Mat4, index : Int32) -> Vec4 {
  if index == 0 {
    self.c0
  } else if index == 1 {
    self.c1
  } else if index == 2 {
    self.c2
  } else {
    self.c3
  }
}

///|
/// Row `index`, counted from zero.
pub fn Mat4::row(self : Mat4, index : Int32) -> Vec4 {
  if index == 0 {
    { x: self.c0.x, y: self.c1.x, z: self.c2.x, w: self.c3.x, }
  } else if index == 1 {
    { x: self.c0.y, y: self.c1.y, z: self.c2.y, w: self.c3.y, }
  } else if index == 2 {
    { x: self.c0.z, y: self.c1.z, z: self.c2.z, w: self.c3.z, }
  } else {
    { x: self.c0.w, y: self.c1.w, z: self.c2.w, w: self.c3.w, }
  }
}

///|
/// The element at `row` and `column`, both counted from zero.
pub fn Mat4::get(
  self : Mat4,
  row_index : Int32,
  column_index : Int32,
) -> Double {
  let column = self.col(column_index)
  if row_index == 0 {
    column.x
  } else if row_index == 1 {
    column.y
  } else if row_index == 2 {
    column.z
  } else {
    column.w
  }
}

///|
/// The matrix with rows and columns exchanged.
pub fn Mat4::transpose(self : Mat4) -> Mat4 {
  { c0: self.row(0), c1: self.row(1), c2: self.row(2), c3: self.row(3), }
}

///|
/// The signed hypervolume the matrix scales by: zero exactly when it is
/// singular.
pub fn Mat4::determinant(self : Mat4) -> Double {
  let c0 = self.c0
  let c1 = self.c1
  let c2 = self.c2
  let c3 = self.c3
  let s0 = c0.x * c1.y - c1.x * c0.y
  let s1 = c0.x * c1.z - c1.x * c0.z
  let s2 = c0.x * c1.w - c1.x * c0.w
  let s3 = c0.y * c1.z - c1.y * c0.z
  let s4 = c0.y * c1.w - c1.y * c0.w
  let s5 = c0.z * c1.w - c1.z * c0.w
  let d5 = c2.z * c3.w - c3.z * c2.w
  let d4 = c2.y * c3.w - c3.y * c2.w
  let d3 = c2.y * c3.z - c3.y * c2.z
  let d2 = c2.x * c3.w - c3.x * c2.w
  let d1 = c2.x * c3.z - c3.x * c2.z
  let d0 = c2.x * c3.y - c3.x * c2.y
  s0 * d5 - s1 * d4 + s2 * d3 + s3 * d2 - s4 * d1 + s5 * d0
}

///|
/// The matrix that undoes this one, or `None` when there is none.
///
/// The usual use is the inverse of a camera's view-projection matrix, and the
/// usual singular case is a projection built with `far` equal to `near`.
pub fn Mat4::inverse(self : Mat4) -> Mat4? {
  let a = self.to_array()
  let a00 = a[0]
  let a01 = a[1]
  let a02 = a[2]
  let a03 = a[3]
  let a10 = a[4]
  let a11 = a[5]
  let a12 = a[6]
  let a13 = a[7]
  let a20 = a[8]
  let a21 = a[9]
  let a22 = a[10]
  let a23 = a[11]
  let a30 = a[12]
  let a31 = a[13]
  let a32 = a[14]
  let a33 = a[15]
  let b00 = a00 * a11 - a01 * a10
  let b01 = a00 * a12 - a02 * a10
  let b02 = a00 * a13 - a03 * a10
  let b03 = a01 * a12 - a02 * a11
  let b04 = a01 * a13 - a03 * a11
  let b05 = a02 * a13 - a03 * a12
  let b06 = a20 * a31 - a21 * a30
  let b07 = a20 * a32 - a22 * a30
  let b08 = a20 * a33 - a23 * a30
  let b09 = a21 * a32 - a22 * a31
  let b10 = a21 * a33 - a23 * a31
  let b11 = a22 * a33 - a23 * a32
  let first = b00 * b11 - b01 * b10 + b02 * b09
  let second = b03 * b08 - b04 * b07 + b05 * b06
  let det = first + second
  if det == 0.0 {
    return None
  }
  let inv_det : Double = 1.0 / det
  Some({
    c0: {
      x: (a11 * b11 - a12 * b10 + a13 * b09) * inv_det,
      y: (a02 * b10 - a01 * b11 - a03 * b09) * inv_det,
      z: (a31 * b05 - a32 * b04 + a33 * b03) * inv_det,
      w: (a22 * b04 - a21 * b05 - a23 * b03) * inv_det,
    },
    c1: {
      x: (a12 * b08 - a10 * b11 - a13 * b07) * inv_det,
      y: (a00 * b11 - a02 * b08 + a03 * b07) * inv_det,
      z: (a32 * b02 - a30 * b05 - a33 * b01) * inv_det,
      w: (a20 * b05 - a22 * b02 + a23 * b01) * inv_det,
    },
    c2: {
      x: (a10 * b10 - a11 * b08 + a13 * b06) * inv_det,
      y: (a01 * b08 - a00 * b10 - a03 * b06) * inv_det,
      z: (a30 * b04 - a31 * b02 + a33 * b00) * inv_det,
      w: (a21 * b02 - a20 * b04 - a23 * b00) * inv_det,
    },
    c3: {
      x: (a11 * b07 - a10 * b09 - a12 * b06) * inv_det,
      y: (a00 * b09 - a01 * b07 + a02 * b06) * inv_det,
      z: (a31 * b01 - a30 * b03 - a32 * b00) * inv_det,
      w: (a20 * b03 - a21 * b01 + a22 * b00) * inv_det,
    },
  })
}

///|
/// The matrix product: `(self * other) * v` is `self * (other * v)`.
///
/// The four columns of the result are `self` applied to the four columns of
/// `other`, which is the definition written the way the storage suggests.
pub impl Mul for Mat4 with fn mul(self, other) {
  {
    c0: self.mul_vec4(other.c0),
    c1: self.mul_vec4(other.c1),
    c2: self.mul_vec4(other.c2),
    c3: self.mul_vec4(other.c3),
  }
}

///|
pub extend Mat4 with Mul::{mul}

///|
/// The product with the inverse of the right-hand side; aborts when that side is
/// singular.
pub impl Div for Mat4 with fn div(self, other) {
  match other.inverse() {
    Some(inverse) => self * inverse
    None => abort("Mat4 division by a singular matrix")
  }
}

///|
pub extend Mat4 with Div::{div}

///|
pub impl Neg for Mat4 with fn neg(self) {
  { c0: -self.c0, c1: -self.c1, c2: -self.c2, c3: -self.c3, }
}

///|
pub extend Mat4 with Neg::{neg}

///|
pub impl Show for Mat4 with fn output(self, logger) {
  logger.write_string("Mat4[\{self.c0}, \{self.c1}, \{self.c2}, \{self.c3}]")
}

///|
pub extend Mat4 with Show::{output, to_string}

///|
pub impl Debug for Mat4 with fn to_repr(self) {
  @debug.Repr::ctor("Mat4", [
    (Some("c0"), self.c0.to_repr()),
    (Some("c1"), self.c1.to_repr()),
    (Some("c2"), self.c2.to_repr()),
    (Some("c3"), self.c3.to_repr()),
  ])
}

///|
pub extend Mat4 with Debug::{to_repr}
