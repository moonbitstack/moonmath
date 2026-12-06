///|
/// Clipped Voronoi cell for site `site` with vertices in CCW order.
pub(all) struct VoronoiCell {
  /// Index into `VoronoiDiagram::sites`.
  site : Int32
  /// Polygon vertices in CCW order.
  vertices : Array[@f64.Vec2]
}

///|
/// Clipped 2D Voronoi diagram over a finite bounding box.
pub(all) struct VoronoiDiagram {
  /// Input generator sites.
  sites : Array[@f64.Vec2]
  /// One clipped cell per site.
  cells : Array[VoronoiCell]
}

///|
/// Computes the Voronoi diagram of `sites` clipped to `bounds` `(min_corner, max_corner)` via exact bisector half-plane intersection.
pub fn voronoi(
  sites : ArrayView[@f64.Vec2],
  bounds? : (@f64.Vec2, @f64.Vec2),
) -> VoronoiDiagram {
  let n = sites.length()
  let out_sites : Array[@f64.Vec2] = Array::makei(n, i => sites[i])
  if n == 0 {
    return { sites: [], cells: [], }
  }
  let (bmin, bmax) = match bounds {
    Some(b) => b
    None => {
      let mut min_x = out_sites[0].x
      let mut max_x = out_sites[0].x
      let mut min_y = out_sites[0].y
      let mut max_y = out_sites[0].y
      for s in out_sites {
        if s.x < min_x {
          min_x = s.x
        }
        if s.x > max_x {
          max_x = s.x
        }
        if s.y < min_y {
          min_y = s.y
        }
        if s.y > max_y {
          max_y = s.y
        }
      }
      let pad = @cmp.maximum(@cmp.maximum(max_x - min_x, max_y - min_y), 1.0)
      (
        @f64.Vec2::new(min_x - pad, min_y - pad),
        @f64.Vec2::new(max_x + pad, max_y + pad),
      )
    }
  }
  let box_corners = [
    bmin,
    @f64.Vec2::new(bmax.x, bmin.y),
    bmax,
    @f64.Vec2::new(bmin.x, bmax.y),
  ]
  let box_planes = [
    HalfPlane::from_points(box_corners[0], box_corners[1]),
    HalfPlane::from_points(box_corners[1], box_corners[2]),
    HalfPlane::from_points(box_corners[2], box_corners[3]),
    HalfPlane::from_points(box_corners[3], box_corners[0]),
  ]
  let cells : Array[VoronoiCell] = []
  for i in 0..<n {
    let si = out_sites[i]
    let planes : Array[HalfPlane] = box_planes.copy()
    for j in 0..<n {
      if i == j {
        continue
      }
      let sj = out_sites[j]
      let dx = sj.x - si.x
      let dy = sj.y - si.y
      if dx * dx + dy * dy <= eps * eps {
        continue
      }
      let mid = @f64.Vec2::new((si.x + sj.x) * 0.5, (si.y + sj.y) * 0.5)
      // Left normal of (-dy, dx) points toward si.
      planes.push({ origin: mid, dir: @f64.Vec2::new(-dy, dx), })
    }
    let verts = half_plane_intersection(planes)
    cells.push({ site: i, vertices: verts, })
  }
  { sites: out_sites, cells, }
}
