///|
test "convex_hull, point_in_convex, clip_polygon" {
  let pts = [
    @f64.Vec2::new(0.0, 0.0),
    @f64.Vec2::new(4.0, 0.0),
    @f64.Vec2::new(4.0, 4.0),
    @f64.Vec2::new(0.0, 4.0),
    @f64.Vec2::new(2.0, 2.0),
    @f64.Vec2::new(2.0, 0.0),
    @f64.Vec2::new(1.0, 3.0),
  ]
  let hull = convex_hull(pts)
  assert_eq(hull.length(), 4)
  assert_true((polygon_area(hull) - 16.0).abs() < 1.0e-9)
  let c = polygon_centroid(hull).unwrap()
  assert_true((c.x - 2.0).abs() < 1.0e-9 && (c.y - 2.0).abs() < 1.0e-9)
  assert_true(point_in_convex(hull, @f64.Vec2::new(2.0, 2.0)))
  assert_false(point_in_convex(hull, @f64.Vec2::new(5.0, 2.0)))
  assert_true(point_in_polygon(hull, @f64.Vec2::new(4.0, 4.0)))

  let sub = [
    @f64.Vec2::new(-1.0, 1.0),
    @f64.Vec2::new(5.0, 1.0),
    @f64.Vec2::new(5.0, 3.0),
    @f64.Vec2::new(-1.0, 3.0),
  ]
  let clipped = clip_polygon(sub, hull)
  assert_true((polygon_area(clipped) - 8.0).abs() < 1.0e-9)
}

///|
test "rotating calipers and closest_pair match O(n^2) brute force" {
  let pts = [
    @f64.Vec2::new(0.0, 0.0),
    @f64.Vec2::new(3.0, 1.0),
    @f64.Vec2::new(5.0, 4.0),
    @f64.Vec2::new(1.0, 5.0),
    @f64.Vec2::new(-2.0, 3.0),
    @f64.Vec2::new(2.0, 2.5),
  ]
  let mut bf_max = 0.0
  let mut bf_min = @double.infinity
  for i in 0..<pts.length() {
    for j in (i + 1)..<pts.length() {
      let d = dist_sq(pts[i], pts[j]).sqrt()
      if d > bf_max {
        bf_max = d
      }
      if d < bf_min {
        bf_min = d
      }
    }
  }
  let (diam, _, _) = diameter_calipers(pts).unwrap()
  let (closest, _, _) = closest_pair(pts).unwrap()
  assert_true((diam - bf_max).abs() < 1.0e-9)
  assert_true((closest - bf_min).abs() < 1.0e-9)
  assert_true(width_calipers(pts) > 0.0)
  let rect = min_bounding_rect(pts).unwrap()
  assert_eq(rect.corners.length(), 4)
  for p in pts {
    assert_true(point_in_convex(rect.corners, p))
  }
  let mec = min_enclosing_circle(pts).unwrap()
  for p in pts {
    assert_true(dist_sq(mec.center, p).sqrt() <= mec.radius + 1.0e-6)
  }
}

///|
test "half_plane_intersection computes exact convex intersection" {
  let planes = [
    HalfPlane::from_points(@f64.Vec2::new(0.0, 0.0), @f64.Vec2::new(3.0, 0.0)),
    HalfPlane::from_points(@f64.Vec2::new(3.0, 0.0), @f64.Vec2::new(3.0, 2.0)),
    HalfPlane::from_points(@f64.Vec2::new(3.0, 2.0), @f64.Vec2::new(0.0, 2.0)),
    HalfPlane::from_points(@f64.Vec2::new(0.0, 2.0), @f64.Vec2::new(0.0, 0.0)),
  ]
  let poly = half_plane_intersection(planes)
  assert_eq(poly.length(), 4)
  assert_true((polygon_area(poly) - 6.0).abs() < 1.0e-9)
}

///|
test "delaunay satisfies empty circumcircle invariant and voronoi partitions bounding box" {
  let sites = [
    @f64.Vec2::new(0.0, 0.0),
    @f64.Vec2::new(4.0, 0.0),
    @f64.Vec2::new(4.0, 4.0),
    @f64.Vec2::new(0.0, 4.0),
    @f64.Vec2::new(1.7, 2.3),
    @f64.Vec2::new(2.8, 1.1),
  ]
  let del = delaunay(sites)
  assert_true(del.triangles.length() >= 4)
  for t in del.triangles {
    assert_true(orient(sites[t.a], sites[t.b], sites[t.c]) > 0.0)
    for k in 0..<sites.length() {
      if k != t.a && k != t.b && k != t.c {
        assert_true(
          incircle(sites[t.a], sites[t.b], sites[t.c], sites[k]) <= 1.0e-9,
        )
      }
    }
  }
  let vd = voronoi(
    sites,
    bounds=(@f64.Vec2::new(-1.0, -1.0), @f64.Vec2::new(5.0, 5.0)),
  )
  assert_eq(vd.cells.length(), sites.length())
  let mut total_area = 0.0
  for cell in vd.cells {
    let a = polygon_area(cell.vertices)
    assert_true(a > 0.0)
    total_area += a
    let ctr = polygon_centroid(cell.vertices).unwrap()
    let d_own = dist_sq(ctr, sites[cell.site])
    for j in 0..<sites.length() {
      assert_true(d_own <= dist_sq(ctr, sites[j]) + 1.0e-7)
    }
  }
  assert_true((total_area - 36.0).abs() < 1.0e-6)
}
