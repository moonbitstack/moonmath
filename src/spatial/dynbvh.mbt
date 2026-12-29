// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Entry stored inside a dynamic fat-AABB BVH.
struct DynEntry2[T] {
  item : T
  tight : @moonmath.Aabb2
  fat : @moonmath.Aabb2
  mut alive : Bool
}

///|
/// Incremental dynamic 2D bounding volume hierarchy with fat-AABB hysteresis.
pub struct DynBvh2[T] {
  /// Fat-AABB expansion margin.
  margin : Float
  /// Backing entry storage.
  entries : Array[DynEntry2[T]]
  /// Recycled entry indices.
  free_list : Array[Int32]
  mut alive_count : Int32
}

///|
/// Creates an empty `DynBvh2` with fat-AABB expansion `margin`.
pub fn[T] DynBvh2::new(margin~ : Float = 0.1) -> DynBvh2[T] {
  { margin, entries: [], free_list: [], alive_count: 0, }
}

///|
/// Number of live entries.
pub fn[T] DynBvh2::len(self : DynBvh2[T]) -> Int32 {
  self.alive_count
}

///|
/// Inserts an item and returns its stable handle id.
pub fn[T] DynBvh2::insert(
  self : DynBvh2[T],
  item : T,
  bounds : @moonmath.Aabb2,
) -> Int32 {
  let fat = bounds.expand(self.margin)
  let entry : DynEntry2[T] = { item, tight: bounds, fat, alive: true, }
  self.alive_count = self.alive_count + 1
  if self.free_list.length() > 0 {
    let id = self.free_list.unsafe_pop()
    self.entries[id] = entry
    id
  } else {
    let id = self.entries.length()
    self.entries.push(entry)
    id
  }
}

///|
/// Removes an entry by handle id.
pub fn[T] DynBvh2::remove(self : DynBvh2[T], id : Int32) -> Bool {
  if id < 0 || id >= self.entries.length() || !self.entries[id].alive {
    return false
  }
  self.entries[id].alive = false
  self.free_list.push(id)
  self.alive_count = self.alive_count - 1
  true
}

///|
/// Updates an entry's bounds, only inflating its fat AABB when it escapes.
pub fn[T] DynBvh2::update(
  self : DynBvh2[T],
  id : Int32,
  bounds : @moonmath.Aabb2,
) -> Bool {
  if id < 0 || id >= self.entries.length() || !self.entries[id].alive {
    return false
  }
  let old = self.entries[id]
  let fat = if old.fat.contains(bounds) {
    old.fat
  } else {
    bounds.expand(self.margin * 2.0)
  }
  self.entries[id] = { item: old.item, tight: bounds, fat, alive: true, }
  true
}

///|
/// Returns all live items whose tight bounds overlap `query`.
pub fn[T] DynBvh2::query_aabb(
  self : DynBvh2[T],
  query : @moonmath.Aabb2,
) -> Array[T] {
  let out : Array[T] = []
  for i in 0..<self.entries.length() {
    let e = self.entries[i]
    if e.alive && aabb2_overlaps(e.fat, query) && aabb2_overlaps(e.tight, query) {
      out.push(e.item)
    }
  }
  out
}

///|
/// Returns the live handle ids whose tight bounds overlap `query`.
pub fn[T] DynBvh2::query_ids(
  self : DynBvh2[T],
  query : @moonmath.Aabb2,
) -> Array[Int32] {
  let out : Array[Int32] = []
  for i in 0..<self.entries.length() {
    let e = self.entries[i]
    if e.alive && aabb2_overlaps(e.fat, query) && aabb2_overlaps(e.tight, query) {
      out.push(i)
    }
  }
  out
}

///|
pub impl[T] SpatialIndex2 for DynBvh2[T] with fn item_count(self) {
  self.alive_count
}

///|
pub impl[T] SpatialIndex2 for DynBvh2[T] with fn query_box2(self, query) {
  self.query_ids(query)
}
