// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

// Integer vectors: grid cells, pixel coordinates, tile indices. They are here
// for the arithmetic a layout or a tilemap does — adding an offset, clamping to
// a viewport, comparing two cells — and not for the arithmetic a renderer does,
// which wants `Vec2` and `Vec3`.
//
// `Int` is 32 bits, which is what pixel coordinates need and no more; `UInt` is
// the same width unsigned, for sizes and indices that cannot be negative.

///|
/// Two whole numbers: a grid cell or a pixel coordinate.
///
/// Division is integer division and truncates towards zero, and dividing by
/// zero aborts, as it does for `Int` itself.
#derive(Eq, Hash)
pub(all) struct IVec2 {
  /// The x component.
  x : Int32
  /// The y component.
  y : Int32
}

///|
pub extend IVec2 with Eq::{equal, not_equal}

///|
pub extend IVec2 with Hash::{hash, hash_combine}

///|
/// The pair `(x, y)`.
pub fn IVec2::new(x : Int32, y : Int32) -> IVec2 {
  { x, y, }
}

///|
/// The same value in both components.
pub fn IVec2::splat(value : Int32) -> IVec2 {
  { x: value, y: value, }
}

///|
/// The origin of the grid.
pub fn IVec2::zero() -> IVec2 {
  { x: 0, y: 0, }
}

///|
/// One in both components: the step between neighbouring cells.
pub fn IVec2::one() -> IVec2 {
  { x: 1, y: 1, }
}

///|
/// The dot product, in whole numbers.
pub fn IVec2::dot(self : IVec2, other : IVec2) -> Int32 {
  self.x * other.x + self.y * other.y
}

///|
/// The component-wise smaller of the two.
pub fn IVec2::min(self : IVec2, other : IVec2) -> IVec2 {
  { x: self.x.min(other.x), y: self.y.min(other.y), }
}

///|
/// The component-wise larger of the two.
pub fn IVec2::max(self : IVec2, other : IVec2) -> IVec2 {
  { x: self.x.max(other.x), y: self.y.max(other.y), }
}

///|
/// The pair with every component pinned between `low` and `high`, inclusive.
pub fn IVec2::clamp(self : IVec2, low : IVec2, high : IVec2) -> IVec2 {
  {
    x: self.x.clamp(min=low.x, max=high.x),
    y: self.y.clamp(min=low.y, max=high.y),
  }
}

///|
/// The pair with every component replaced by its absolute value.
pub fn IVec2::abs(self : IVec2) -> IVec2 {
  { x: self.x.abs(), y: self.y.abs(), }
}

///|
/// The components in order, `[x, y]`.
pub fn IVec2::to_array(self : IVec2) -> FixedArray[Int32] {
  [self.x, self.y]
}

///|
/// The same cell as a floating-point vector, exactly.
pub fn IVec2::as_vec2(self : IVec2) -> Vec2 {
  { x: Float::from_int(self.x), y: Float::from_int(self.y), }
}

///|
/// The cell a floating-point position falls in, truncated towards zero.
///
/// Truncation rather than rounding, because a pixel coordinate of `-0.5` is in
/// cell `0` when the cell is counted from the point, and the caller that wants
/// the floor asks for `floor` first.
pub fn IVec2::from_vec2(value : Vec2) -> IVec2 {
  { x: value.x.to_int(), y: value.y.to_int(), }
}

///|
pub impl Add for IVec2 with fn add(self, other) {
  { x: self.x + other.x, y: self.y + other.y, }
}

///|
pub extend IVec2 with Add::{add}

///|
pub impl Sub for IVec2 with fn sub(self, other) {
  { x: self.x - other.x, y: self.y - other.y, }
}

///|
pub extend IVec2 with Sub::{sub}

///|
pub impl Mul for IVec2 with fn mul(self, other) {
  { x: self.x * other.x, y: self.y * other.y, }
}

///|
pub extend IVec2 with Mul::{mul}

///|
pub impl Div for IVec2 with fn div(self, other) {
  { x: self.x / other.x, y: self.y / other.y, }
}

///|
pub extend IVec2 with Div::{div}

///|
pub impl Neg for IVec2 with fn neg(self) {
  { x: -self.x, y: -self.y, }
}

///|
pub extend IVec2 with Neg::{neg}

///|
pub impl Show for IVec2 with fn output(self, logger) {
  logger.write_string("IVec2(\{self.x}, \{self.y})")
}

///|
pub extend IVec2 with Show::{output, to_string}

///|
pub impl Debug for IVec2 with fn to_repr(self) {
  @debug.Repr::ctor("IVec2", [
    (Some("x"), @debug.Repr::integer(self.x.to_string())),
    (Some("y"), @debug.Repr::integer(self.y.to_string())),
  ])
}

///|
pub extend IVec2 with Debug::{to_repr}

///|
/// Three whole numbers: a cell in a voxel grid.
#derive(Eq, Hash)
pub(all) struct IVec3 {
  /// The x component.
  x : Int32
  /// The y component.
  y : Int32
  /// The z component.
  z : Int32
}

///|
pub extend IVec3 with Eq::{equal, not_equal}

///|
pub extend IVec3 with Hash::{hash, hash_combine}

///|
/// The triple `(x, y, z)`.
pub fn IVec3::new(x : Int32, y : Int32, z : Int32) -> IVec3 {
  { x, y, z, }
}

///|
/// The same value in all three components.
pub fn IVec3::splat(value : Int32) -> IVec3 {
  { x: value, y: value, z: value, }
}

///|
/// The origin of the grid.
pub fn IVec3::zero() -> IVec3 {
  { x: 0, y: 0, z: 0, }
}

///|
/// One in every component.
pub fn IVec3::one() -> IVec3 {
  { x: 1, y: 1, z: 1, }
}

///|
/// The dot product, in whole numbers.
pub fn IVec3::dot(self : IVec3, other : IVec3) -> Int32 {
  self.x * other.x + self.y * other.y + self.z * other.z
}

///|
/// The component-wise smaller of the two.
pub fn IVec3::min(self : IVec3, other : IVec3) -> IVec3 {
  { x: self.x.min(other.x), y: self.y.min(other.y), z: self.z.min(other.z), }
}

///|
/// The component-wise larger of the two.
pub fn IVec3::max(self : IVec3, other : IVec3) -> IVec3 {
  { x: self.x.max(other.x), y: self.y.max(other.y), z: self.z.max(other.z), }
}

///|
/// The triple with every component pinned between `low` and `high`, inclusive.
pub fn IVec3::clamp(self : IVec3, low : IVec3, high : IVec3) -> IVec3 {
  {
    x: self.x.clamp(min=low.x, max=high.x),
    y: self.y.clamp(min=low.y, max=high.y),
    z: self.z.clamp(min=low.z, max=high.z),
  }
}

///|
/// The triple with every component replaced by its absolute value.
pub fn IVec3::abs(self : IVec3) -> IVec3 {
  { x: self.x.abs(), y: self.y.abs(), z: self.z.abs(), }
}

///|
/// The components in order, `[x, y, z]`.
pub fn IVec3::to_array(self : IVec3) -> FixedArray[Int32] {
  [self.x, self.y, self.z]
}

///|
/// The same cell as a floating-point vector, exactly.
pub fn IVec3::as_vec3(self : IVec3) -> Vec3 {
  {
    x: Float::from_int(self.x),
    y: Float::from_int(self.y),
    z: Float::from_int(self.z),
  }
}

///|
/// The cell a floating-point position falls in, truncated towards zero.
pub fn IVec3::from_vec3(value : Vec3) -> IVec3 {
  { x: value.x.to_int(), y: value.y.to_int(), z: value.z.to_int(), }
}

///|
pub impl Add for IVec3 with fn add(self, other) {
  { x: self.x + other.x, y: self.y + other.y, z: self.z + other.z, }
}

///|
pub extend IVec3 with Add::{add}

///|
pub impl Sub for IVec3 with fn sub(self, other) {
  { x: self.x - other.x, y: self.y - other.y, z: self.z - other.z, }
}

///|
pub extend IVec3 with Sub::{sub}

///|
pub impl Mul for IVec3 with fn mul(self, other) {
  { x: self.x * other.x, y: self.y * other.y, z: self.z * other.z, }
}

///|
pub extend IVec3 with Mul::{mul}

///|
pub impl Div for IVec3 with fn div(self, other) {
  { x: self.x / other.x, y: self.y / other.y, z: self.z / other.z, }
}

///|
pub extend IVec3 with Div::{div}

///|
pub impl Neg for IVec3 with fn neg(self) {
  { x: -self.x, y: -self.y, z: -self.z, }
}

///|
pub extend IVec3 with Neg::{neg}

///|
pub impl Show for IVec3 with fn output(self, logger) {
  logger.write_string("IVec3(\{self.x}, \{self.y}, \{self.z})")
}

///|
pub extend IVec3 with Show::{output, to_string}

///|
pub impl Debug for IVec3 with fn to_repr(self) {
  @debug.Repr::ctor("IVec3", [
    (Some("x"), @debug.Repr::integer(self.x.to_string())),
    (Some("y"), @debug.Repr::integer(self.y.to_string())),
    (Some("z"), @debug.Repr::integer(self.z.to_string())),
  ])
}

///|
pub extend IVec3 with Debug::{to_repr}
