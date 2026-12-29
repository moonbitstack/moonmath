// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Open contract for 2D spatial acceleration structures.
pub(open) trait SpatialIndex2 {
  fn item_count(Self) -> Int32
  fn query_box2(Self, @moonmath.Aabb2) -> Array[Int32]
}

///|
/// Open contract for 3D spatial acceleration structures.
pub(open) trait SpatialIndex3 {
  fn item_count(Self) -> Int32
  fn query_box3(Self, @moonmath.Aabb3) -> Array[Int32]
}
