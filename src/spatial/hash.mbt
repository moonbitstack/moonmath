// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
fn floor_cell(value : Float, inv_cell : Float) -> Int32 {
  (value * inv_cell).floor().to_int()
}

///|
#derive(Eq, Hash)
priv struct Cell2 {
  cx : Int32
  cy : Int32
}

///|
#derive(Eq, Hash)
priv struct Cell3 {
  cx : Int32
  cy : Int32
  cz : Int32
}

///|
/// A uniform 2D spatial hash grid for dynamic broad-phase overlap queries.
pub struct SpatialHash2[T] {
  priv inv_cell : Float
  priv items : Array[(@moonmath.Aabb2, T)]
  priv cells : Map[Cell2, Array[Int32]]
}

///|
/// Create an empty 2D spatial hash grid with the given positive `cell_size`.
pub fn[T] SpatialHash2::new(cell_size~ : Float) -> SpatialHash2[T] {
  let cs : Float = if cell_size <= 0.0 { 1.0 } else { cell_size }
  { inv_cell: 1.0 / cs, items: [], cells: Map([]), }
}

///|
/// Insert `(bounds, payload)` into every grid cell overlapped by `bounds`.
pub fn[T] SpatialHash2::insert(
  self : SpatialHash2[T],
  bounds : @moonmath.Aabb2,
  item : T,
) -> Unit {
  let id = self.items.length()
  self.items.push((bounds, item))
  let x0 = floor_cell(bounds.min.x, self.inv_cell)
  let y0 = floor_cell(bounds.min.y, self.inv_cell)
  let x1 = floor_cell(bounds.max.x, self.inv_cell)
  let y1 = floor_cell(bounds.max.y, self.inv_cell)
  for cx = x0; cx <= x1; cx = cx + 1 {
    for cy = y0; cy <= y1; cy = cy + 1 {
      let key : Cell2 = { cx, cy, }
      match self.cells.get(key) {
        Some(bucket) => bucket.push(id)
        None => self.cells[key] = [id]
      }
    }
  }
}

///|
/// Remove all entries from the 2D spatial hash grid.
pub fn[T] SpatialHash2::clear(self : SpatialHash2[T]) -> Unit {
  self.items.clear()
  self.cells.clear()
}

///|
/// Number of entries currently stored in the 2D spatial hash grid.
pub fn[T] SpatialHash2::length(self : SpatialHash2[T]) -> Int32 {
  self.items.length()
}

///|
/// Return all deduplicated payloads whose bounds overlap `region`.
pub fn[T] SpatialHash2::query_aabb(
  self : SpatialHash2[T],
  region : @moonmath.Aabb2,
) -> Array[T] {
  let out : Array[T] = []
  let seen : Map[Int32, Bool] = Map([])
  let x0 = floor_cell(region.min.x, self.inv_cell)
  let y0 = floor_cell(region.min.y, self.inv_cell)
  let x1 = floor_cell(region.max.x, self.inv_cell)
  let y1 = floor_cell(region.max.y, self.inv_cell)
  for cx = x0; cx <= x1; cx = cx + 1 {
    for cy = y0; cy <= y1; cy = cy + 1 {
      match self.cells.get({ cx, cy, }) {
        Some(bucket) =>
          for id in bucket {
            if seen.contains(id) {
              continue
            }
            seen[id] = true
            let (b, item) = self.items[id]
            if aabb2_overlaps(b, region) {
              out.push(item)
            }
          }
        None => ()
      }
    }
  }
  out
}

///|
/// Return all payloads whose bounds contain `point`.
pub fn[T] SpatialHash2::query_point(
  self : SpatialHash2[T],
  point : @moonmath.Vec2,
) -> Array[T] {
  let out : Array[T] = []
  let cx = floor_cell(point.x, self.inv_cell)
  let cy = floor_cell(point.y, self.inv_cell)
  match self.cells.get({ cx, cy, }) {
    Some(bucket) =>
      for id in bucket {
        let (b, item) = self.items[id]
        if b.contains_point(point) {
          out.push(item)
        }
      }
    None => ()
  }
  out
}

///|
/// Return all unique overlapping `(a, b)` pairs in insertion order.
pub fn[T] SpatialHash2::pairs(self : SpatialHash2[T]) -> Array[(T, T)] {
  let out : Array[(T, T)] = []
  let seen : Map[(Int32, Int32), Bool] = Map([])
  for _, bucket in self.cells {
    let len = bucket.length()
    for i = 0; i < len; i = i + 1 {
      let a = bucket[i]
      for j = i + 1; j < len; j = j + 1 {
        let b = bucket[j]
        let (lo, hi) = if a < b { (a, b) } else { (b, a) }
        if seen.contains((lo, hi)) {
          continue
        }
        seen[(lo, hi)] = true
        if aabb2_overlaps(self.items[lo].0, self.items[hi].0) {
          out.push((self.items[lo].1, self.items[hi].1))
        }
      }
    }
  }
  out
}

///|
/// A uniform 3D spatial hash grid for dynamic broad-phase overlap queries.
pub struct SpatialHash3[T] {
  priv inv_cell : Float
  priv items : Array[(@moonmath.Aabb3, T)]
  priv cells : Map[Cell3, Array[Int32]]
}

///|
/// Create an empty 3D spatial hash grid with the given positive `cell_size`.
pub fn[T] SpatialHash3::new(cell_size~ : Float) -> SpatialHash3[T] {
  let cs : Float = if cell_size <= 0.0 { 1.0 } else { cell_size }
  { inv_cell: 1.0 / cs, items: [], cells: Map([]), }
}

///|
/// Insert `(bounds, payload)` into every grid cell overlapped by `bounds`.
pub fn[T] SpatialHash3::insert(
  self : SpatialHash3[T],
  bounds : @moonmath.Aabb3,
  item : T,
) -> Unit {
  let id = self.items.length()
  self.items.push((bounds, item))
  let x0 = floor_cell(bounds.min.x, self.inv_cell)
  let y0 = floor_cell(bounds.min.y, self.inv_cell)
  let z0 = floor_cell(bounds.min.z, self.inv_cell)
  let x1 = floor_cell(bounds.max.x, self.inv_cell)
  let y1 = floor_cell(bounds.max.y, self.inv_cell)
  let z1 = floor_cell(bounds.max.z, self.inv_cell)
  for cx = x0; cx <= x1; cx = cx + 1 {
    for cy = y0; cy <= y1; cy = cy + 1 {
      for cz = z0; cz <= z1; cz = cz + 1 {
        let key : Cell3 = { cx, cy, cz, }
        match self.cells.get(key) {
          Some(bucket) => bucket.push(id)
          None => self.cells[key] = [id]
        }
      }
    }
  }
}

///|
/// Remove all entries from the 3D spatial hash grid.
pub fn[T] SpatialHash3::clear(self : SpatialHash3[T]) -> Unit {
  self.items.clear()
  self.cells.clear()
}

///|
/// Number of entries currently stored in the 3D spatial hash grid.
pub fn[T] SpatialHash3::length(self : SpatialHash3[T]) -> Int32 {
  self.items.length()
}

///|
/// Return all deduplicated payloads whose bounds overlap `region`.
pub fn[T] SpatialHash3::query_aabb(
  self : SpatialHash3[T],
  region : @moonmath.Aabb3,
) -> Array[T] {
  let out : Array[T] = []
  let seen : Map[Int32, Bool] = Map([])
  let x0 = floor_cell(region.min.x, self.inv_cell)
  let y0 = floor_cell(region.min.y, self.inv_cell)
  let z0 = floor_cell(region.min.z, self.inv_cell)
  let x1 = floor_cell(region.max.x, self.inv_cell)
  let y1 = floor_cell(region.max.y, self.inv_cell)
  let z1 = floor_cell(region.max.z, self.inv_cell)
  for cx = x0; cx <= x1; cx = cx + 1 {
    for cy = y0; cy <= y1; cy = cy + 1 {
      for cz = z0; cz <= z1; cz = cz + 1 {
        match self.cells.get({ cx, cy, cz, }) {
          Some(bucket) =>
            for id in bucket {
              if seen.contains(id) {
                continue
              }
              seen[id] = true
              let (b, item) = self.items[id]
              if aabb3_overlaps(b, region) {
                out.push(item)
              }
            }
          None => ()
        }
      }
    }
  }
  out
}

///|
/// Return all payloads whose bounds contain `point`.
pub fn[T] SpatialHash3::query_point(
  self : SpatialHash3[T],
  point : @moonmath.Vec3,
) -> Array[T] {
  let out : Array[T] = []
  let cx = floor_cell(point.x, self.inv_cell)
  let cy = floor_cell(point.y, self.inv_cell)
  let cz = floor_cell(point.z, self.inv_cell)
  match self.cells.get({ cx, cy, cz, }) {
    Some(bucket) =>
      for id in bucket {
        let (b, item) = self.items[id]
        if b.contains_point(point) {
          out.push(item)
        }
      }
    None => ()
  }
  out
}

///|
/// Return all unique overlapping `(a, b)` pairs in insertion order.
pub fn[T] SpatialHash3::pairs(self : SpatialHash3[T]) -> Array[(T, T)] {
  let out : Array[(T, T)] = []
  let seen : Map[(Int32, Int32), Bool] = Map([])
  for _, bucket in self.cells {
    let len = bucket.length()
    for i = 0; i < len; i = i + 1 {
      let a = bucket[i]
      for j = i + 1; j < len; j = j + 1 {
        let b = bucket[j]
        let (lo, hi) = if a < b { (a, b) } else { (b, a) }
        if seen.contains((lo, hi)) {
          continue
        }
        seen[(lo, hi)] = true
        if aabb3_overlaps(self.items[lo].0, self.items[hi].0) {
          out.push((self.items[lo].1, self.items[hi].1))
        }
      }
    }
  }
  out
}
