// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// A 2-component boolean mask vector for branchless comparisons and selection.
#derive(Eq, Hash)
pub(all) struct BVec2 {
  /// The x lane mask.
  x : Bool
  /// The y lane mask.
  y : Bool
}

///|
/// Builds a `BVec2` from two lane masks.
pub fn BVec2::new(x : Bool, y : Bool) -> BVec2 {
  { x, y, }
}

///|
/// Broadcasts `value` to both lanes.
pub fn BVec2::splat(value : Bool) -> BVec2 {
  { x: value, y: value, }
}

///|
/// Returns `true` if any lane is `true`.
pub fn BVec2::any(self : BVec2) -> Bool {
  self.x || self.y
}

///|
/// Returns `true` if all lanes are `true`.
pub fn BVec2::all(self : BVec2) -> Bool {
  self.x && self.y
}

///|
/// Returns `true` if no lane is `true`.
pub fn BVec2::none(self : BVec2) -> Bool {
  !self.any()
}

///|
/// Packs the two lane booleans into bits `0..1`.
pub fn BVec2::bitmask(self : BVec2) -> UInt32 {
  (if self.x { 1U } else { 0U }) | (if self.y { 2U } else { 0U })
}

///|
/// Lane-wise logical NOT.
pub fn BVec2::bit_not(self : BVec2) -> BVec2 {
  { x: !self.x, y: !self.y, }
}

///|
/// Lane-wise logical AND.
pub fn BVec2::bit_and(self : BVec2, other : BVec2) -> BVec2 {
  { x: self.x && other.x, y: self.y && other.y, }
}

///|
/// Lane-wise logical OR.
pub fn BVec2::bit_or(self : BVec2, other : BVec2) -> BVec2 {
  { x: self.x || other.x, y: self.y || other.y, }
}

///|
/// Lane-wise logical XOR.
pub fn BVec2::bit_xor(self : BVec2, other : BVec2) -> BVec2 {
  { x: self.x != other.x, y: self.y != other.y, }
}

///|
/// Selects components from `if_true` where the mask lane is `true`, otherwise `if_false`.
pub fn BVec2::select(self : BVec2, if_true : Vec2, if_false : Vec2) -> Vec2 {
  {
    x: if self.x {
      if_true.x
    } else {
      if_false.x
    },
    y: if self.y {
      if_true.y
    } else {
      if_false.y
    },
  }
}

///|
/// Lane-wise equality comparison returning a `BVec2` mask.
pub fn Vec2::cmpeq(self : Vec2, other : Vec2) -> BVec2 {
  { x: self.x == other.x, y: self.y == other.y, }
}

///|
/// Lane-wise less-than comparison returning a `BVec2` mask.
pub fn Vec2::cmplt(self : Vec2, other : Vec2) -> BVec2 {
  { x: self.x < other.x, y: self.y < other.y, }
}

///|
/// Selects components from `if_true` or `if_false` according to `mask`.
pub fn Vec2::select(mask : BVec2, if_true : Vec2, if_false : Vec2) -> Vec2 {
  mask.select(if_true, if_false)
}

///|
pub impl Show for BVec2 with fn output(self, logger) {
  logger.write_string("BVec2(\{self.x}, \{self.y})")
}

///|
/// A 3-component boolean mask vector for branchless comparisons and selection.
#derive(Eq, Hash)
pub(all) struct BVec3 {
  /// The x lane mask.
  x : Bool
  /// The y lane mask.
  y : Bool
  /// The z lane mask.
  z : Bool
}

///|
/// Builds a `BVec3` from three lane masks.
pub fn BVec3::new(x : Bool, y : Bool, z : Bool) -> BVec3 {
  { x, y, z, }
}

///|
/// Broadcasts `value` to all three lanes.
pub fn BVec3::splat(value : Bool) -> BVec3 {
  { x: value, y: value, z: value, }
}

///|
/// Returns `true` if any lane is `true`.
pub fn BVec3::any(self : BVec3) -> Bool {
  self.x || self.y || self.z
}

///|
/// Returns `true` if all lanes are `true`.
pub fn BVec3::all(self : BVec3) -> Bool {
  self.x && self.y && self.z
}

///|
/// Returns `true` if no lane is `true`.
pub fn BVec3::none(self : BVec3) -> Bool {
  !self.any()
}

///|
/// Packs the three lane booleans into bits `0..2`.
pub fn BVec3::bitmask(self : BVec3) -> UInt32 {
  (if self.x { 1U } else { 0U }) |
  (if self.y { 2U } else { 0U }) |
  (if self.z { 4U } else { 0U })
}

///|
/// Lane-wise logical NOT.
pub fn BVec3::bit_not(self : BVec3) -> BVec3 {
  { x: !self.x, y: !self.y, z: !self.z, }
}

///|
/// Lane-wise logical AND.
pub fn BVec3::bit_and(self : BVec3, other : BVec3) -> BVec3 {
  { x: self.x && other.x, y: self.y && other.y, z: self.z && other.z, }
}

///|
/// Lane-wise logical OR.
pub fn BVec3::bit_or(self : BVec3, other : BVec3) -> BVec3 {
  { x: self.x || other.x, y: self.y || other.y, z: self.z || other.z, }
}

///|
/// Lane-wise logical XOR.
pub fn BVec3::bit_xor(self : BVec3, other : BVec3) -> BVec3 {
  { x: self.x != other.x, y: self.y != other.y, z: self.z != other.z, }
}

///|
/// Selects components from `if_true` where the mask lane is `true`, otherwise `if_false`.
pub fn BVec3::select(self : BVec3, if_true : Vec3, if_false : Vec3) -> Vec3 {
  {
    x: if self.x {
      if_true.x
    } else {
      if_false.x
    },
    y: if self.y {
      if_true.y
    } else {
      if_false.y
    },
    z: if self.z {
      if_true.z
    } else {
      if_false.z
    },
  }
}

///|
/// Lane-wise equality comparison returning a `BVec3` mask.
pub fn Vec3::cmpeq(self : Vec3, other : Vec3) -> BVec3 {
  { x: self.x == other.x, y: self.y == other.y, z: self.z == other.z, }
}

///|
/// Lane-wise less-than comparison returning a `BVec3` mask.
pub fn Vec3::cmplt(self : Vec3, other : Vec3) -> BVec3 {
  { x: self.x < other.x, y: self.y < other.y, z: self.z < other.z, }
}

///|
/// Selects components from `if_true` or `if_false` according to `mask`.
pub fn Vec3::select(mask : BVec3, if_true : Vec3, if_false : Vec3) -> Vec3 {
  mask.select(if_true, if_false)
}

///|
pub impl Show for BVec3 with fn output(self, logger) {
  logger.write_string("BVec3(\{self.x}, \{self.y}, \{self.z})")
}

///|
/// A 4-component boolean mask vector for branchless comparisons and selection.
#derive(Eq, Hash)
pub(all) struct BVec4 {
  /// The x lane mask.
  x : Bool
  /// The y lane mask.
  y : Bool
  /// The z lane mask.
  z : Bool
  /// The w lane mask.
  w : Bool
}

///|
/// Builds a `BVec4` from four lane masks.
pub fn BVec4::new(x : Bool, y : Bool, z : Bool, w : Bool) -> BVec4 {
  { x, y, z, w, }
}

///|
/// Broadcasts `value` to all four lanes.
pub fn BVec4::splat(value : Bool) -> BVec4 {
  { x: value, y: value, z: value, w: value, }
}

///|
/// Returns `true` if any lane is `true`.
pub fn BVec4::any(self : BVec4) -> Bool {
  self.x || self.y || self.z || self.w
}

///|
/// Returns `true` if all lanes are `true`.
pub fn BVec4::all(self : BVec4) -> Bool {
  self.x && self.y && self.z && self.w
}

///|
/// Returns `true` if no lane is `true`.
pub fn BVec4::none(self : BVec4) -> Bool {
  !self.any()
}

///|
/// Packs the four lane booleans into bits `0..3`.
pub fn BVec4::bitmask(self : BVec4) -> UInt32 {
  (if self.x { 1U } else { 0U }) |
  (if self.y { 2U } else { 0U }) |
  (if self.z { 4U } else { 0U }) |
  (if self.w { 8U } else { 0U })
}

///|
/// Lane-wise logical NOT.
pub fn BVec4::bit_not(self : BVec4) -> BVec4 {
  { x: !self.x, y: !self.y, z: !self.z, w: !self.w, }
}

///|
/// Lane-wise logical AND.
pub fn BVec4::bit_and(self : BVec4, other : BVec4) -> BVec4 {
  {
    x: self.x && other.x,
    y: self.y && other.y,
    z: self.z && other.z,
    w: self.w && other.w,
  }
}

///|
/// Lane-wise logical OR.
pub fn BVec4::bit_or(self : BVec4, other : BVec4) -> BVec4 {
  {
    x: self.x || other.x,
    y: self.y || other.y,
    z: self.z || other.z,
    w: self.w || other.w,
  }
}

///|
/// Lane-wise logical XOR.
pub fn BVec4::bit_xor(self : BVec4, other : BVec4) -> BVec4 {
  {
    x: self.x != other.x,
    y: self.y != other.y,
    z: self.z != other.z,
    w: self.w != other.w,
  }
}

///|
/// Selects components from `if_true` where the mask lane is `true`, otherwise `if_false`.
pub fn BVec4::select(self : BVec4, if_true : Vec4, if_false : Vec4) -> Vec4 {
  {
    x: if self.x {
      if_true.x
    } else {
      if_false.x
    },
    y: if self.y {
      if_true.y
    } else {
      if_false.y
    },
    z: if self.z {
      if_true.z
    } else {
      if_false.z
    },
    w: if self.w {
      if_true.w
    } else {
      if_false.w
    },
  }
}

///|
/// Lane-wise equality comparison returning a `BVec4` mask.
pub fn Vec4::cmpeq(self : Vec4, other : Vec4) -> BVec4 {
  {
    x: self.x == other.x,
    y: self.y == other.y,
    z: self.z == other.z,
    w: self.w == other.w,
  }
}

///|
/// Lane-wise less-than comparison returning a `BVec4` mask.
pub fn Vec4::cmplt(self : Vec4, other : Vec4) -> BVec4 {
  {
    x: self.x < other.x,
    y: self.y < other.y,
    z: self.z < other.z,
    w: self.w < other.w,
  }
}

///|
/// Selects components from `if_true` or `if_false` according to `mask`.
pub fn Vec4::select(mask : BVec4, if_true : Vec4, if_false : Vec4) -> Vec4 {
  mask.select(if_true, if_false)
}

///|
pub impl Show for BVec4 with fn output(self, logger) {
  logger.write_string("BVec4(\{self.x}, \{self.y}, \{self.z}, \{self.w})")
}
