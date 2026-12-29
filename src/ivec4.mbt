// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Four whole numbers.
#derive(Eq, Hash)
pub(all) struct IVec4 {
  /// The x component.
  x : Int32
  /// The y component.
  y : Int32
  /// The z component.
  z : Int32
  /// The fourth component.
  w : Int32
}

///|
pub extend IVec4 with Eq::{equal, not_equal}

///|
pub extend IVec4 with Hash::{hash, hash_combine}

///|
/// The quadruple `(x, y, z, w)`.
pub fn IVec4::new(x : Int32, y : Int32, z : Int32, w : Int32) -> IVec4 {
  { x, y, z, w, }
}

///|
/// The same value in all four components.
pub fn IVec4::splat(value : Int32) -> IVec4 {
  { x: value, y: value, z: value, w: value, }
}

///|
/// The zero vector.
pub fn IVec4::zero() -> IVec4 {
  { x: 0, y: 0, z: 0, w: 0, }
}

///|
/// One in every component.
pub fn IVec4::one() -> IVec4 {
  { x: 1, y: 1, z: 1, w: 1, }
}

///|
/// The dot product, in whole numbers.
pub fn IVec4::dot(self : IVec4, other : IVec4) -> Int32 {
  self.x * other.x + self.y * other.y + self.z * other.z + self.w * other.w
}

///|
/// The component-wise smaller of the two.
pub fn IVec4::min(self : IVec4, other : IVec4) -> IVec4 {
  {
    x: self.x.min(other.x),
    y: self.y.min(other.y),
    z: self.z.min(other.z),
    w: self.w.min(other.w),
  }
}

///|
/// The component-wise larger of the two.
pub fn IVec4::max(self : IVec4, other : IVec4) -> IVec4 {
  {
    x: self.x.max(other.x),
    y: self.y.max(other.y),
    z: self.z.max(other.z),
    w: self.w.max(other.w),
  }
}

///|
/// The quadruple with every component pinned between `low` and `high`.
pub fn IVec4::clamp(self : IVec4, low : IVec4, high : IVec4) -> IVec4 {
  {
    x: self.x.clamp(min=low.x, max=high.x),
    y: self.y.clamp(min=low.y, max=high.y),
    z: self.z.clamp(min=low.z, max=high.z),
    w: self.w.clamp(min=low.w, max=high.w),
  }
}

///|
/// The quadruple with every component replaced by its absolute value.
pub fn IVec4::abs(self : IVec4) -> IVec4 {
  { x: self.x.abs(), y: self.y.abs(), z: self.z.abs(), w: self.w.abs(), }
}

///|
/// The components in order, `[x, y, z, w]`.
pub fn IVec4::to_array(self : IVec4) -> FixedArray[Int32] {
  [self.x, self.y, self.z, self.w]
}

///|
/// The same values as a floating-point vector, exactly.
pub fn IVec4::as_vec4(self : IVec4) -> Vec4 {
  {
    x: Float::from_int(self.x),
    y: Float::from_int(self.y),
    z: Float::from_int(self.z),
    w: Float::from_int(self.w),
  }
}

///|
/// The values a floating-point vector carries, truncated towards zero.
pub fn IVec4::from_vec4(value : Vec4) -> IVec4 {
  {
    x: value.x.to_int(),
    y: value.y.to_int(),
    z: value.z.to_int(),
    w: value.w.to_int(),
  }
}

///|
pub impl Add for IVec4 with fn add(self, other) {
  {
    x: self.x + other.x,
    y: self.y + other.y,
    z: self.z + other.z,
    w: self.w + other.w,
  }
}

///|
pub extend IVec4 with Add::{add}

///|
pub impl Sub for IVec4 with fn sub(self, other) {
  {
    x: self.x - other.x,
    y: self.y - other.y,
    z: self.z - other.z,
    w: self.w - other.w,
  }
}

///|
pub extend IVec4 with Sub::{sub}

///|
pub impl Mul for IVec4 with fn mul(self, other) {
  {
    x: self.x * other.x,
    y: self.y * other.y,
    z: self.z * other.z,
    w: self.w * other.w,
  }
}

///|
pub extend IVec4 with Mul::{mul}

///|
pub impl Div for IVec4 with fn div(self, other) {
  {
    x: self.x / other.x,
    y: self.y / other.y,
    z: self.z / other.z,
    w: self.w / other.w,
  }
}

///|
pub extend IVec4 with Div::{div}

///|
pub impl Neg for IVec4 with fn neg(self) {
  { x: -self.x, y: -self.y, z: -self.z, w: -self.w, }
}

///|
pub extend IVec4 with Neg::{neg}

///|
pub impl Show for IVec4 with fn output(self, logger) {
  logger.write_string("IVec4(\{self.x}, \{self.y}, \{self.z}, \{self.w})")
}

///|
pub extend IVec4 with Show::{output, to_string}

///|
pub impl Debug for IVec4 with fn to_repr(self) {
  @debug.Repr::ctor("IVec4", [
    (Some("x"), @debug.Repr::integer(self.x.to_string())),
    (Some("y"), @debug.Repr::integer(self.y.to_string())),
    (Some("z"), @debug.Repr::integer(self.z.to_string())),
    (Some("w"), @debug.Repr::integer(self.w.to_string())),
  ])
}

///|
pub extend IVec4 with Debug::{to_repr}
