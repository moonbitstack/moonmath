// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// A translation, a rotation and a scale, in that order of composition: a point
/// is scaled, then turned, then moved.
///
/// This is what `Mat4::to_trs` recovers from a matrix that was built the same
/// way, and what a scene graph stores per node — the three pieces are what an
/// animation edits, and a decomposition keeps them editable.
#derive(Eq)
pub(all) struct Trs {
  /// Where the frame sits.
  translation : Vec3
  /// How it is turned.
  rotation : Quat
  /// How far it is stretched, per axis.
  scale : Vec3
}

///|
pub extend Trs with Eq::{equal, not_equal}

///|
/// The three parts of a transformation.
pub fn Trs::new(translation : Vec3, rotation : Quat, scale : Vec3) -> Trs {
  { translation, rotation, scale, }
}

///|
pub impl Show for Trs with fn output(self, logger) {
  logger.write_string(
    "Trs(\{self.translation}, \{self.rotation}, \{self.scale})",
  )
}

///|
pub extend Trs with Show::{output, to_string}

///|
pub impl Debug for Trs with fn to_repr(self) {
  @debug.Repr::ctor("Trs", [
    (Some("translation"), self.translation.to_repr()),
    (Some("rotation"), self.rotation.to_repr()),
    (Some("scale"), self.scale.to_repr()),
  ])
}

///|
pub extend Trs with Debug::{to_repr}

///|
/// The matrix that scales by `scale`, then rotates by `rotation`, then moves by
/// `translation`.
///
/// ```mbt check
/// test {
///   let scale : @moonmath.Vec3 = @moonmath.Vec3::splat(2.0)
///   let offset = @moonmath.Vec3::new(1.0, 0.0, 0.0)
///   let m = @moonmath.Mat4::from_trs(
///     @moonmath.Trs::new(offset, @moonmath.Quat::identity(), scale),
///   )
///   // One, scaled by two, then moved one along x.
///   assert_true(
///     m
///     .transform_point(@moonmath.Vec3::one())
///     .approx(@moonmath.Vec3::new(3.0, 2.0, 2.0)),
///   )
/// }
/// ```
pub fn Mat4::from_trs(trs : Trs) -> Mat4 {
  let rotation = trs.rotation.to_mat3()
  let scaled = Mat3::from_cols(
    rotation.c0.scale(trs.scale.x),
    rotation.c1.scale(trs.scale.y),
    rotation.c2.scale(trs.scale.z),
  )
  let m = Mat4::from_mat3(scaled)
  { c0: m.c0, c1: m.c1, c2: m.c2, c3: trs.translation.to_vec4(1.0), }
}

///|
/// The translation, rotation and scale the matrix was built from, or `None` when
/// it cannot be read that way.
///
/// A matrix with shear in it — the common case being a non-uniform scale applied
/// after a rotation — is not a `Trs` and has no decomposition here; neither has
/// one whose linear part is singular, whose rotation would be unrecoverable.
/// When the determinant is negative the first component of `scale` carries the
/// sign, because a mirrored basis is a rotation with one flipped axis.
pub fn Mat4::to_trs(self : Mat4) -> Trs? {
  let mut sx = self.c0.xyz().length()
  let sy = self.c1.xyz().length()
  let sz = self.c2.xyz().length()
  if sx == 0.0 || sy == 0.0 || sz == 0.0 {
    return None
  }
  let orientation = self.c0.xyz().dot(self.c1.xyz().cross(self.c2.xyz()))
  if orientation < 0.0 {
    sx = -sx
  }
  let rotation = Mat3::from_cols(
    self.c0.xyz().divide(sx),
    self.c1.xyz().divide(sy),
    self.c2.xyz().divide(sz),
  )
  // A decomposition exists only when those three are perpendicular: a shear
  // makes the columns lean towards each other, and no rotation and scale
  // reproduces that.
  let slack : Float = 1.0e-5
  if rotation.c0.dot(rotation.c1).abs() > slack ||
    rotation.c1.dot(rotation.c2).abs() > slack ||
    rotation.c2.dot(rotation.c0).abs() > slack {
    return None
  }
  let quat = Quat::from_mat3(rotation)
  Some(Trs::new(self.c3.xyz(), quat, { x: sx, y: sy, z: sz, }))
}

///|
/// The vector the matrix takes `v` to, without any division by `w`.
///
/// This is what a shader's `matrix * vector` does: the projection divide happens
/// after clipping, not here. One expression per component, for the reason given
/// at `Mat2::mul_vec2`.
pub fn Mat4::mul_vec4(self : Mat4, v : Vec4) -> Vec4 {
  {
    x: self.c0.x * v.x + self.c1.x * v.y + self.c2.x * v.z + self.c3.x * v.w,
    y: self.c0.y * v.x + self.c1.y * v.y + self.c2.y * v.z + self.c3.y * v.w,
    z: self.c0.z * v.x + self.c1.z * v.y + self.c2.z * v.z + self.c3.z * v.w,
    w: self.c0.w * v.x + self.c1.w * v.y + self.c2.w * v.z + self.c3.w * v.w,
  }
}

///|
/// The point the matrix takes `p` to, dividing by `w` when there is one.
///
/// A projection matrix leaves the result in homogeneous coordinates; the point
/// only exists after that division, so it happens here. A `w` of zero — a point
/// on the horizon of a perspective projection — leaves the numerator as it is.
pub fn Mat4::transform_point(self : Mat4, p : Vec3) -> Vec3 {
  let w = self.c0.w * p.x + self.c1.w * p.y + self.c2.w * p.z + self.c3.w
  let x = self.c0.x * p.x + self.c1.x * p.y + self.c2.x * p.z + self.c3.x
  let y = self.c0.y * p.x + self.c1.y * p.y + self.c2.y * p.z + self.c3.y
  let z = self.c0.z * p.x + self.c1.z * p.y + self.c2.z * p.z + self.c3.z
  if w == 0.0 || w == 1.0 {
    { x, y, z, }
  } else {
    { x: x / w, y: y / w, z: z / w, }
  }
}

///|
/// The direction the matrix takes `v` to, ignoring the translation column.
///
/// Directions have no position, so the fourth row must not touch them: a
/// translation leaves a direction alone, as it should.
pub fn Mat4::transform_vector(self : Mat4, v : Vec3) -> Vec3 {
  {
    x: self.c0.x * v.x + self.c1.x * v.y + self.c2.x * v.z,
    y: self.c0.y * v.x + self.c1.y * v.y + self.c2.y * v.z,
    z: self.c0.z * v.x + self.c1.z * v.y + self.c2.z * v.z,
  }
}

///|
/// The elements in column-major order, the sixteen a buffer holds.
pub fn Mat4::to_array(self : Mat4) -> FixedArray[Float] {
  [
    self.c0.x,
    self.c0.y,
    self.c0.z,
    self.c0.w,
    self.c1.x,
    self.c1.y,
    self.c1.z,
    self.c1.w,
    self.c2.x,
    self.c2.y,
    self.c2.z,
    self.c2.w,
    self.c3.x,
    self.c3.y,
    self.c3.z,
    self.c3.w,
  ]
}

///|
/// Whether every element is finite.
pub fn Mat4::is_finite(self : Mat4) -> Bool {
  self.c0.is_finite() &&
  self.c1.is_finite() &&
  self.c2.is_finite() &&
  self.c3.is_finite()
}

///|
/// Whether the two matrices agree to within `eps` element by element.
pub fn Mat4::approx(self : Mat4, other : Mat4, eps? : Float) -> Bool {
  self.c0.approx(other.c0, eps?) &&
  self.c1.approx(other.c1, eps?) &&
  self.c2.approx(other.c2, eps?) &&
  self.c3.approx(other.c3, eps?)
}

///|
pub impl Add for Mat4 with fn add(self, other) {
  {
    c0: self.c0 + other.c0,
    c1: self.c1 + other.c1,
    c2: self.c2 + other.c2,
    c3: self.c3 + other.c3,
  }
}

///|
pub extend Mat4 with Add::{add}

///|
pub impl Sub for Mat4 with fn sub(self, other) {
  {
    c0: self.c0 - other.c0,
    c1: self.c1 - other.c1,
    c2: self.c2 - other.c2,
    c3: self.c3 - other.c3,
  }
}

///|
pub extend Mat4 with Sub::{sub}
