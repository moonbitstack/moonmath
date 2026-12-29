// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Two unsigned whole numbers: a size, a count, a pixel coordinate that cannot
/// be negative.
///
/// There is no `Neg` here for the obvious reason: a negative size is not a
/// size. Subtraction is present and wraps, as `UInt` subtraction does.
#derive(Eq, Hash)
pub(all) struct UVec2 {
  /// The x component.
  x : UInt32
  /// The y component.
  y : UInt32
}

///|
pub extend UVec2 with Eq::{equal, not_equal}

///|
pub extend UVec2 with Hash::{hash, hash_combine}

///|
/// The pair `(x, y)`.
pub fn UVec2::new(x : UInt32, y : UInt32) -> UVec2 {
  { x, y, }
}

///|
/// The same value in both components.
pub fn UVec2::splat(value : UInt32) -> UVec2 {
  { x: value, y: value, }
}

///|
/// Zero in both components: an empty size.
pub fn UVec2::zero() -> UVec2 {
  { x: 0, y: 0, }
}

///|
/// One in both components.
pub fn UVec2::one() -> UVec2 {
  { x: 1, y: 1, }
}

///|
/// The dot product.
pub fn UVec2::dot(self : UVec2, other : UVec2) -> UInt32 {
  self.x * other.x + self.y * other.y
}

///|
/// The component-wise smaller of the two.
pub fn UVec2::min(self : UVec2, other : UVec2) -> UVec2 {
  { x: self.x.min(other.x), y: self.y.min(other.y), }
}

///|
/// The component-wise larger of the two.
pub fn UVec2::max(self : UVec2, other : UVec2) -> UVec2 {
  { x: self.x.max(other.x), y: self.y.max(other.y), }
}

///|
/// The pair with every component pinned between `low` and `high`, inclusive.
pub fn UVec2::clamp(self : UVec2, low : UVec2, high : UVec2) -> UVec2 {
  {
    x: self.x.clamp(min=low.x, max=high.x),
    y: self.y.clamp(min=low.y, max=high.y),
  }
}

///|
/// The components in order, `[x, y]`.
pub fn UVec2::to_array(self : UVec2) -> FixedArray[UInt32] {
  [self.x, self.y]
}

///|
/// The same size as a floating-point vector, exactly.
pub fn UVec2::as_vec2(self : UVec2) -> Vec2 {
  { x: Float::from_uint(self.x), y: Float::from_uint(self.y), }
}

///|
pub impl Add for UVec2 with fn add(self, other) {
  { x: self.x + other.x, y: self.y + other.y, }
}

///|
pub extend UVec2 with Add::{add}

///|
pub impl Sub for UVec2 with fn sub(self, other) {
  { x: self.x - other.x, y: self.y - other.y, }
}

///|
pub extend UVec2 with Sub::{sub}

///|
pub impl Mul for UVec2 with fn mul(self, other) {
  { x: self.x * other.x, y: self.y * other.y, }
}

///|
pub extend UVec2 with Mul::{mul}

///|
pub impl Div for UVec2 with fn div(self, other) {
  { x: self.x / other.x, y: self.y / other.y, }
}

///|
pub extend UVec2 with Div::{div}

///|
pub impl Show for UVec2 with fn output(self, logger) {
  logger.write_string("UVec2(\{self.x}, \{self.y})")
}

///|
pub extend UVec2 with Show::{output, to_string}

///|
pub impl Debug for UVec2 with fn to_repr(self) {
  @debug.Repr::ctor("UVec2", [
    (Some("x"), @debug.Repr::integer(self.x.to_string())),
    (Some("y"), @debug.Repr::integer(self.y.to_string())),
  ])
}

///|
pub extend UVec2 with Debug::{to_repr}

///|
/// Three unsigned whole numbers.
#derive(Eq, Hash)
pub(all) struct UVec3 {
  /// The x component.
  x : UInt32
  /// The y component.
  y : UInt32
  /// The z component.
  z : UInt32
}

///|
pub extend UVec3 with Eq::{equal, not_equal}

///|
pub extend UVec3 with Hash::{hash, hash_combine}

///|
/// The triple `(x, y, z)`.
pub fn UVec3::new(x : UInt32, y : UInt32, z : UInt32) -> UVec3 {
  { x, y, z, }
}

///|
/// The same value in all three components.
pub fn UVec3::splat(value : UInt32) -> UVec3 {
  { x: value, y: value, z: value, }
}

///|
/// Zero in every component.
pub fn UVec3::zero() -> UVec3 {
  { x: 0, y: 0, z: 0, }
}

///|
/// One in every component.
pub fn UVec3::one() -> UVec3 {
  { x: 1, y: 1, z: 1, }
}

///|
/// The dot product.
pub fn UVec3::dot(self : UVec3, other : UVec3) -> UInt32 {
  self.x * other.x + self.y * other.y + self.z * other.z
}

///|
/// The component-wise smaller of the two.
pub fn UVec3::min(self : UVec3, other : UVec3) -> UVec3 {
  { x: self.x.min(other.x), y: self.y.min(other.y), z: self.z.min(other.z), }
}

///|
/// The component-wise larger of the two.
pub fn UVec3::max(self : UVec3, other : UVec3) -> UVec3 {
  { x: self.x.max(other.x), y: self.y.max(other.y), z: self.z.max(other.z), }
}

///|
/// The triple with every component pinned between `low` and `high`, inclusive.
pub fn UVec3::clamp(self : UVec3, low : UVec3, high : UVec3) -> UVec3 {
  {
    x: self.x.clamp(min=low.x, max=high.x),
    y: self.y.clamp(min=low.y, max=high.y),
    z: self.z.clamp(min=low.z, max=high.z),
  }
}

///|
/// The components in order, `[x, y, z]`.
pub fn UVec3::to_array(self : UVec3) -> FixedArray[UInt32] {
  [self.x, self.y, self.z]
}

///|
/// The same values as a floating-point vector, exactly.
pub fn UVec3::as_vec3(self : UVec3) -> Vec3 {
  {
    x: Float::from_uint(self.x),
    y: Float::from_uint(self.y),
    z: Float::from_uint(self.z),
  }
}

///|
pub impl Add for UVec3 with fn add(self, other) {
  { x: self.x + other.x, y: self.y + other.y, z: self.z + other.z, }
}

///|
pub extend UVec3 with Add::{add}

///|
pub impl Sub for UVec3 with fn sub(self, other) {
  { x: self.x - other.x, y: self.y - other.y, z: self.z - other.z, }
}

///|
pub extend UVec3 with Sub::{sub}

///|
pub impl Mul for UVec3 with fn mul(self, other) {
  { x: self.x * other.x, y: self.y * other.y, z: self.z * other.z, }
}

///|
pub extend UVec3 with Mul::{mul}

///|
pub impl Div for UVec3 with fn div(self, other) {
  { x: self.x / other.x, y: self.y / other.y, z: self.z / other.z, }
}

///|
pub extend UVec3 with Div::{div}

///|
pub impl Show for UVec3 with fn output(self, logger) {
  logger.write_string("UVec3(\{self.x}, \{self.y}, \{self.z})")
}

///|
pub extend UVec3 with Show::{output, to_string}

///|
pub impl Debug for UVec3 with fn to_repr(self) {
  @debug.Repr::ctor("UVec3", [
    (Some("x"), @debug.Repr::integer(self.x.to_string())),
    (Some("y"), @debug.Repr::integer(self.y.to_string())),
    (Some("z"), @debug.Repr::integer(self.z.to_string())),
  ])
}

///|
pub extend UVec3 with Debug::{to_repr}
