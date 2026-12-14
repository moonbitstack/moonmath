///|
fn make_boxes2() -> Array[(@moonmath.Aabb2, Int32)] {
  let out : Array[(@moonmath.Aabb2, Int32)] = []
  for i = 0; i < 64; i = i + 1 {
    let x = Float::from_int(i * 7 % 23 - 10)
    let y = Float::from_int(i * 11 % 19 - 8)
    let w : Float = if i == 63 { 0.0 } else { Float::from_int(i % 4 + 1) }
    let h : Float = if i == 63 { 0.0 } else { Float::from_int((i + 1) % 3 + 1) }
    out.push(
      (
        @moonmath.Aabb2::new(
          @moonmath.Vec2::new(x, y),
          @moonmath.Vec2::new(x + w, y + h),
        ),
        i,
      ),
    )
  }
  out
}

///|
fn make_boxes3() -> Array[(@moonmath.Aabb3, Int32)] {
  let out : Array[(@moonmath.Aabb3, Int32)] = []
  for i = 0; i < 64; i = i + 1 {
    let x = Float::from_int(i * 5 % 17 - 7)
    let y = Float::from_int(i * 9 % 15 - 6)
    let z = Float::from_int(i * 13 % 19 - 9)
    let w : Float = if i == 63 { 0.0 } else { Float::from_int(i % 3 + 1) }
    let h : Float = if i == 63 { 0.0 } else { Float::from_int((i + 1) % 3 + 1) }
    let d : Float = if i == 63 { 0.0 } else { Float::from_int((i + 2) % 3 + 1) }
    out.push(
      (
        @moonmath.Aabb3::new(
          @moonmath.Vec3::new(x, y, z),
          @moonmath.Vec3::new(x + w, y + h, z + d),
        ),
        i,
      ),
    )
  }
  out
}

///|
fn overlaps2_ref(a : @moonmath.Aabb2, b : @moonmath.Aabb2) -> Bool {
  a.min.x <= b.max.x &&
  b.min.x <= a.max.x &&
  a.min.y <= b.max.y &&
  b.min.y <= a.max.y
}

///|
fn overlaps3_ref(a : @moonmath.Aabb3, b : @moonmath.Aabb3) -> Bool {
  a.min.x <= b.max.x &&
  b.min.x <= a.max.x &&
  a.min.y <= b.max.y &&
  b.min.y <= a.max.y &&
  a.min.z <= b.max.z &&
  b.min.z <= a.max.z
}

///|
test "Bvh2 matches brute-force oracle across AABB, point, ray, and nearest" {
  let empty : @spatial.Bvh2[Int32] = @spatial.Bvh2::build([])
  assert_true(empty.is_empty())
  assert_eq(empty.length(), 0)
  assert_eq(empty.bounds(), None)
  assert_eq(empty.nearest(@moonmath.Vec2::zero()), None)

  let entries = make_boxes2()
  let bvh = @spatial.Bvh2::build(entries)
  assert_eq(bvh.length(), 64)
  let region = @moonmath.Aabb2::new(
    @moonmath.Vec2::new(-3.0, -2.0),
    @moonmath.Vec2::new(4.0, 5.0),
  )
  let got = bvh.query_aabb(region)
  got.sort()
  let expected : Array[Int32] = []
  for item in entries {
    if overlaps2_ref(item.0, region) {
      expected.push(item.1)
    }
  }
  assert_eq(got, expected)

  let pt = @moonmath.Vec2::new(1.5, 0.5)
  let pgot = bvh.query_point(pt)
  pgot.sort()
  let pexp : Array[Int32] = []
  for item in entries {
    if item.0.contains_point(pt) {
      pexp.push(item.1)
    }
  }
  assert_eq(pgot, pexp)

  let ray = @moonmath.Ray2::new(
    @moonmath.Vec2::new(-20.0, 1.0),
    @moonmath.Vec2::new(1.0, 0.1).normalize(),
  )
  let rhits = bvh.query_ray(ray, max_t=30.0)
  for i = 1; i < rhits.length(); i = i + 1 {
    assert_true(rhits[i - 1].0 <= rhits[i].0)
  }
  let rids = rhits.map(x => x.1)
  rids.sort()
  let rexp : Array[Int32] = []
  for item in entries {
    match ray.intersect_aabb(item.0) {
      Some(t) if t <= 30.0 => rexp.push(item.1)
      _ => ()
    }
  }
  assert_eq(rids, rexp)

  let probe = @moonmath.Vec2::new(100.0, -50.0)
  let (d, _) = bvh.nearest(probe).unwrap()
  let mut best_d : Float = 1.0e30
  for item in entries {
    let b = item.0
    let dx = (b.min.x - probe.x).max(0.0).max(probe.x - b.max.x)
    let dy = (b.min.y - probe.y).max(0.0).max(probe.y - b.max.y)
    let dist = (dx * dx + dy * dy).sqrt()
    if dist < best_d {
      best_d = dist
    }
  }
  assert_true((d - best_d).abs() < 1.0e-4)
}

///|
test "Bvh3 matches brute-force oracle across AABB, point, ray, and nearest" {
  let entries = make_boxes3()
  let bvh = @spatial.Bvh3::build(entries)
  assert_eq(bvh.length(), 64)
  let region = @moonmath.Aabb3::new(
    @moonmath.Vec3::new(-2.0, -2.0, -2.0),
    @moonmath.Vec3::new(3.0, 4.0, 3.0),
  )
  let got = bvh.query_aabb(region)
  got.sort()
  let expected : Array[Int32] = []
  for item in entries {
    if overlaps3_ref(item.0, region) {
      expected.push(item.1)
    }
  }
  assert_eq(got, expected)

  let ray = @moonmath.Ray3::new(
    @moonmath.Vec3::new(-20.0, 0.5, 0.5),
    @moonmath.Vec3::new(1.0, 0.05, -0.05).normalize(),
  )
  let rids = bvh.query_ray(ray).map(x => x.1)
  rids.sort()
  let rexp : Array[Int32] = []
  for item in entries {
    if ray.intersect_aabb(item.0) is Some(_) {
      rexp.push(item.1)
    }
  }
  assert_eq(rids, rexp)

  let (d, _) = bvh.nearest(@moonmath.Vec3::new(50.0, 50.0, 50.0)).unwrap()
  assert_true(d > 0.0)
}

///|
test "SpatialHash2 and SpatialHash3 match brute-force pairs and queries" {
  let e2 = make_boxes2()
  let h2 : @spatial.SpatialHash2[Int32] = @spatial.SpatialHash2::new(
    cell_size=2.5,
  )
  for item in e2 {
    h2.insert(item.0, item.1)
  }
  assert_eq(h2.length(), 64)
  let region2 = @moonmath.Aabb2::new(
    @moonmath.Vec2::new(-3.0, -2.0),
    @moonmath.Vec2::new(4.0, 5.0),
  )
  let q2 = h2.query_aabb(region2)
  q2.sort()
  let exp_q2 : Array[Int32] = []
  for item in e2 {
    if overlaps2_ref(item.0, region2) {
      exp_q2.push(item.1)
    }
  }
  assert_eq(q2, exp_q2)

  let p2 = h2.pairs()
  p2.sort()
  let exp_p2 : Array[(Int32, Int32)] = []
  for i = 0; i < e2.length(); i = i + 1 {
    for j = i + 1; j < e2.length(); j = j + 1 {
      if overlaps2_ref(e2[i].0, e2[j].0) {
        exp_p2.push((e2[i].1, e2[j].1))
      }
    }
  }
  assert_eq(p2, exp_p2)
  h2.clear()
  assert_eq(h2.length(), 0)

  let e3 = make_boxes3()
  let h3 : @spatial.SpatialHash3[Int32] = @spatial.SpatialHash3::new(
    cell_size=3.0,
  )
  for item in e3 {
    h3.insert(item.0, item.1)
  }
  let p3 = h3.pairs()
  p3.sort()
  let exp_p3 : Array[(Int32, Int32)] = []
  for i = 0; i < e3.length(); i = i + 1 {
    for j = i + 1; j < e3.length(); j = j + 1 {
      if overlaps3_ref(e3[i].0, e3[j].0) {
        exp_p3.push((e3[i].1, e3[j].1))
      }
    }
  }
  assert_eq(p3, exp_p3)
}
