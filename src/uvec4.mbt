// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Four unsigned whole numbers.
#derive(Eq, Hash)
pub(all) struct UVec4 {
  /// The x component.
  x : UInt32
  /// The y component.
  y : UInt32
  /// The z component.
  z : UInt32
  /// The fourth component.
  w : UInt32
}

///|
pub extend UVec4 with Eq::{equal, not_equal}

///|
pub extend UVec4 with Hash::{hash, hash_combine}

///|
/// The quadruple `(x, y, z, w)`.
pub fn UVec4::new(x : UInt32, y : UInt32, z : UInt32, w : UInt32) -> UVec4 {
  { x, y, z, w, }
}

///|
/// The same value in all four components.
pub fn UVec4::splat(value : UInt32) -> UVec4 {
  { x: value, y: value, z: value, w: value, }
}

///|
/// Zero in every component.
pub fn UVec4::zero() -> UVec4 {
  { x: 0, y: 0, z: 0, w: 0, }
}

///|
/// One in every component.
pub fn UVec4::one() -> UVec4 {
  { x: 1, y: 1, z: 1, w: 1, }
}

///|
/// The dot product.
pub fn UVec4::dot(self : UVec4, other : UVec4) -> UInt32 {
  self.x * other.x + self.y * other.y + self.z * other.z + self.w * other.w
}

///|
/// The component-wise smaller of the two.
pub fn UVec4::min(self : UVec4, other : UVec4) -> UVec4 {
  {
    x: self.x.min(other.x),
    y: self.y.min(other.y),
    z: self.z.min(other.z),
    w: self.w.min(other.w),
  }
}

///|
/// The component-wise larger of the two.
pub fn UVec4::max(self : UVec4, other : UVec4) -> UVec4 {
  {
    x: self.x.max(other.x),
    y: self.y.max(other.y),
    z: self.z.max(other.z),
    w: self.w.max(other.w),
  }
}

///|
/// The quadruple with every component pinned between `low` and `high`.
pub fn UVec4::clamp(self : UVec4, low : UVec4, high : UVec4) -> UVec4 {
  {
    x: self.x.clamp(min=low.x, max=high.x),
    y: self.y.clamp(min=low.y, max=high.y),
    z: self.z.clamp(min=low.z, max=high.z),
    w: self.w.clamp(min=low.w, max=high.w),
  }
}

///|
/// The components in order, `[x, y, z, w]`.
pub fn UVec4::to_array(self : UVec4) -> FixedArray[UInt32] {
  [self.x, self.y, self.z, self.w]
}

///|
/// The same values as a floating-point vector, exactly.
pub fn UVec4::as_vec4(self : UVec4) -> Vec4 {
  {
    x: Float::from_uint(self.x),
    y: Float::from_uint(self.y),
    z: Float::from_uint(self.z),
    w: Float::from_uint(self.w),
  }
}

///|
pub impl Add for UVec4 with fn add(self, other) {
  {
    x: self.x + other.x,
    y: self.y + other.y,
    z: self.z + other.z,
    w: self.w + other.w,
  }
}

///|
pub extend UVec4 with Add::{add}

///|
pub impl Sub for UVec4 with fn sub(self, other) {
  {
    x: self.x - other.x,
    y: self.y - other.y,
    z: self.z - other.z,
    w: self.w - other.w,
  }
}

///|
pub extend UVec4 with Sub::{sub}

///|
pub impl Mul for UVec4 with fn mul(self, other) {
  {
    x: self.x * other.x,
    y: self.y * other.y,
    z: self.z * other.z,
    w: self.w * other.w,
  }
}

///|
pub extend UVec4 with Mul::{mul}

///|
pub impl Div for UVec4 with fn div(self, other) {
  {
    x: self.x / other.x,
    y: self.y / other.y,
    z: self.z / other.z,
    w: self.w / other.w,
  }
}

///|
pub extend UVec4 with Div::{div}

///|
pub impl Show for UVec4 with fn output(self, logger) {
  logger.write_string("UVec4(\{self.x}, \{self.y}, \{self.z}, \{self.w})")
}

///|
pub extend UVec4 with Show::{output, to_string}

///|
pub impl Debug for UVec4 with fn to_repr(self) {
  @debug.Repr::ctor("UVec4", [
    (Some("x"), @debug.Repr::integer(self.x.to_string())),
    (Some("y"), @debug.Repr::integer(self.y.to_string())),
    (Some("z"), @debug.Repr::integer(self.z.to_string())),
    (Some("w"), @debug.Repr::integer(self.w.to_string())),
  ])
}

///|
pub extend UVec4 with Debug::{to_repr}
