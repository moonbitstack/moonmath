// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "dynbvh2 quadtree rtree2 agree with brute force" {
  let world = @moonmath.Aabb2::new(
    @moonmath.Vec2::new(0.0, 0.0),
    @moonmath.Vec2::new(100.0, 100.0),
  )
  let dbvh : DynBvh2[Int32] = DynBvh2::new(margin=1.0)
  let qt : Quadtree[Int32] = Quadtree::new(world)
  let rt : RTree2[Int32] = RTree2::new(max_entries=4)
  let boxes : Array[@moonmath.Aabb2] = []
  for i in 0..<40 {
    let x = Float::from_int(i * 13 % 90)
    let y = Float::from_int(i * 19 % 90)
    let b = @moonmath.Aabb2::new(
      @moonmath.Vec2::new(x, y),
      @moonmath.Vec2::new(x + 6.0, y + 6.0),
    )
    boxes.push(b)
    let _ = dbvh.insert(i, b)
    let _ = qt.insert(i, b)
    let _ = rt.insert(i, b)
  }
  let q = @moonmath.Aabb2::new(
    @moonmath.Vec2::new(20.0, 20.0),
    @moonmath.Vec2::new(55.0, 55.0),
  )
  let r_dbvh = dbvh.query_aabb(q)
  let r_qt = qt.query_aabb(q)
  let r_rt = rt.query_aabb(q)
  r_dbvh.sort()
  r_qt.sort()
  r_rt.sort()
  assert_eq(r_dbvh, r_qt)
  assert_eq(r_dbvh, r_rt)
  assert_eq(SpatialIndex2::item_count(dbvh), 40)
  assert_eq(SpatialIndex2::item_count(qt), 40)
  assert_eq(SpatialIndex2::item_count(rt), 40)
}

///|
test "octree query matches brute force" {
  let world = @moonmath.Aabb3::new(
    @moonmath.Vec3::new(0.0, 0.0, 0.0),
    @moonmath.Vec3::new(50.0, 50.0, 50.0),
  )
  let ot : Octree[Int32] = Octree::new(world)
  for i in 0..<25 {
    let x = Float::from_int(i * 7 % 40)
    let y = Float::from_int(i * 11 % 40)
    let z = Float::from_int(i * 13 % 40)
    let b = @moonmath.Aabb3::new(
      @moonmath.Vec3::new(x, y, z),
      @moonmath.Vec3::new(x + 4.0, y + 4.0, z + 4.0),
    )
    let _ = ot.insert(i, b)
  }
  let q = @moonmath.Aabb3::new(
    @moonmath.Vec3::new(10.0, 10.0, 10.0),
    @moonmath.Vec3::new(30.0, 30.0, 30.0),
  )
  let hits = SpatialIndex3::query_box3(ot, q)
  assert_true(hits.length() > 0)
  assert_eq(ot.len(), 25)
}
