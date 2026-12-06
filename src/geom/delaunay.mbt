///|
/// Triangle with CCW vertex indices `(a, b, c)` into the `Delaunay::points` array.
pub(all) struct Triangle {
  /// First vertex index.
  a : Int32
  /// Second vertex index.
  b : Int32
  /// Third vertex index.
  c : Int32
}

///|
/// Result of 2D Delaunay triangulation.
pub(all) struct Delaunay {
  /// Input point set.
  points : Array[@f64.Vec2]
  /// Triangulation faces in CCW order.
  triangles : Array[Triangle]
  /// Unique undirected edge pairs `(u, v)` with `u < v`.
  edges : Array[(Int32, Int32)]
}

///|
fn same_edge(e1 : (Int32, Int32), e2 : (Int32, Int32)) -> Bool {
  (e1.0 == e2.0 && e1.1 == e2.1) || (e1.0 == e2.1 && e1.1 == e2.0)
}

///|
fn make_ccw(
  pts : Array[@f64.Vec2],
  a : Int32,
  b : Int32,
  c : Int32,
) -> Triangle {
  if orient(pts[a], pts[b], pts[c]) >= 0.0 {
    { a, b, c, }
  } else {
    { a, b: c, c: b, }
  }
}

///|
/// Computes 2D Delaunay triangulation of `points` using Bowyer–Watson incremental insertion.
pub fn delaunay(points : ArrayView[@f64.Vec2]) -> Delaunay {
  let n = points.length()
  let out_pts : Array[@f64.Vec2] = Array::makei(n, i => points[i])
  if n < 3 {
    let edges : Array[(Int32, Int32)] = if n == 2 { [(0, 1)] } else { [] }
    return { points: out_pts, triangles: [], edges, }
  }
  let mut min_x = out_pts[0].x
  let mut max_x = out_pts[0].x
  let mut min_y = out_pts[0].y
  let mut max_y = out_pts[0].y
  for p in out_pts {
    if p.x < min_x {
      min_x = p.x
    }
    if p.x > max_x {
      max_x = p.x
    }
    if p.y < min_y {
      min_y = p.y
    }
    if p.y > max_y {
      max_y = p.y
    }
  }
  let dx = max_x - min_x
  let dy = max_y - min_y
  let delta = @cmp.maximum(@cmp.maximum(dx, dy), 1.0)
  let mid_x = (min_x + max_x) * 0.5
  let mid_y = (min_y + max_y) * 0.5
  let all_pts = out_pts.copy()
  let s0 = all_pts.length()
  all_pts.push(@f64.Vec2::new(mid_x - 20.0 * delta, mid_y - 20.0 * delta))
  let s1 = all_pts.length()
  all_pts.push(@f64.Vec2::new(mid_x + 20.0 * delta, mid_y - 20.0 * delta))
  let s2 = all_pts.length()
  all_pts.push(@f64.Vec2::new(mid_x, mid_y + 20.0 * delta))
  let mut tris : Array[Triangle] = [make_ccw(all_pts, s0, s1, s2)]
  for i in 0..<n {
    let p = all_pts[i]
    let bad : Array[Triangle] = []
    let good : Array[Triangle] = []
    for t in tris {
      if incircle(all_pts[t.a], all_pts[t.b], all_pts[t.c], p) > 1.0e-12 {
        bad.push(t)
      } else {
        good.push(t)
      }
    }
    let poly_edges : Array[(Int32, Int32)] = []
    for t in bad {
      let es = [(t.a, t.b), (t.b, t.c), (t.c, t.a)]
      for e in es {
        let mut shared = false
        for other in bad {
          if other.a == t.a && other.b == t.b && other.c == t.c {
            continue
          }
          let oes = [(other.a, other.b), (other.b, other.c), (other.c, other.a)]
          for oe in oes {
            if same_edge(e, oe) {
              shared = true
              break
            }
          }
          if shared {
            break
          }
        }
        if !shared {
          poly_edges.push(e)
        }
      }
    }
    tris = good
    for e in poly_edges {
      if orient(all_pts[e.0], all_pts[e.1], p).abs() > eps {
        tris.push(make_ccw(all_pts, e.0, e.1, i))
      }
    }
  }
  let final_tris : Array[Triangle] = []
  let edge_set : Map[(Int32, Int32), Unit] = Map([])
  for t in tris {
    if t.a < n && t.b < n && t.c < n {
      final_tris.push(t)
      for pair in [(t.a, t.b), (t.b, t.c), (t.c, t.a)] {
        let u = if pair.0 < pair.1 { pair.0 } else { pair.1 }
        let v = if pair.0 < pair.1 { pair.1 } else { pair.0 }
        edge_set[(u, v)] = ()
      }
    }
  }
  let edges : Array[(Int32, Int32)] = []
  edge_set.each(fn(k, _) { edges.push(k) })
  edges.sort()
  { points: out_pts, triangles: final_tris, edges, }
}
