// Independent exact dyadic oracle for the *represented* WCS segment endpoints
// of xclip.dxf. It uses an unsorted exhaustive pair enumeration and integer
// determinants/distance comparisons, never check.mbt's predicates or sweep.
// This is not a complete external CAD geometry truth or clipping validation.
// Math/transform results may vary by an ULP across native libm and Wasm.

///|
priv struct OraclePoint {
  x : @bigint.BigInt
  y : @bigint.BigInt
}

///|
priv struct OracleSegment {
  a : @dxfkit.Vec2
  b : @dxfkit.Vec2
  a_exact : OraclePoint
  b_exact : OraclePoint
  owner : Int32
  edge : Int32
  count : Int32
  closed : Bool
  layer : String
}

///|
// Convert binary64 to an exact dyadic integer in units of 2^-1074.
// Read sign separately from exponent/fraction; preserve any subnormal.
fn dyadic_integer(x : Double) -> @bigint.BigInt {
  let bits = x.reinterpret_as_int64()
  let exponent = ((bits >> 52) & 0x7ffL).to_int()
  let fraction = bits & 0xfffffffffffffL
  if exponent == 0 {
    @bigint.BigInt::from_int64(if bits < 0L { -fraction } else { fraction })
  } else {
    let significand = fraction | 0x10000000000000L
    let signed = if bits < 0L { -significand } else { significand }
    @bigint.BigInt::from_int64(signed).shl(exponent - 1)
  }
}

///|
fn oracle_point(p : @dxfkit.Vec2) -> OraclePoint {
  { x: dyadic_integer(p.x), y: dyadic_integer(p.y), }
}

///|
fn oracle_det(
  a : OraclePoint,
  b : OraclePoint,
  c : OraclePoint,
) -> @bigint.BigInt {
  a.x * (b.y - c.y) + b.x * (c.y - a.y) + c.x * (a.y - b.y)
}

///|
fn oracle_opposite(a : @bigint.BigInt, b : @bigint.BigInt) -> Bool {
  let zero = @bigint.BigInt::from_int(0)
  (a < zero && b > zero) || (a > zero && b < zero)
}

///|
// Exact squared distance to *closed* segment. Compare against the specified
// endpoint magnitude times 2^-48; no square roots or rounded projections.
fn oracle_near(
  p : OraclePoint,
  a : OraclePoint,
  b : OraclePoint,
  scale_squared : @bigint.BigInt,
) -> Bool {
  let dx = b.x - a.x
  let dy = b.y - a.y
  let px = p.x - a.x
  let py = p.y - a.y
  let q = dx * dx + dy * dy
  let t = px * dx + py * dy
  let zero = @bigint.BigInt::from_int(0)
  if t <= zero {
    return (px * px + py * py).shl(96) <= scale_squared
  }
  if t >= q {
    let ux = p.x - b.x
    let uy = p.y - b.y
    return (ux * ux + uy * uy).shl(96) <= scale_squared
  }
  let cross = dx * py - dy * px
  (cross * cross).shl(96) <= scale_squared * q
}

///|
fn oracle_segment_pair(a : OracleSegment, b : OracleSegment) -> (Bool, Bool) {
  // Strict interior intersection iff the two pairs of exact determinants
  // have opposite signs. This also rejects exact shared endpoints and overlaps.
  if !oracle_opposite(
      oracle_det(a.a_exact, a.b_exact, b.a_exact),
      oracle_det(a.a_exact, a.b_exact, b.b_exact),
    ) ||
    !oracle_opposite(
      oracle_det(b.a_exact, b.b_exact, a.a_exact),
      oracle_det(b.a_exact, b.b_exact, a.b_exact),
    ) {
    return (false, false)
  }
  // Orthogonal axis-aligned comparisons have no transformed endpoint
  // uncertainty in this contract; independent determinant above still applies.
  if (a.a.y == a.b.y && b.a.x == b.b.x) || (a.a.x == a.b.x && b.a.y == b.b.y) {
    return (true, false)
  }
  let mut scale = 0.0
  for p in [a.a, a.b, b.a, b.b] {
    scale = scale.max(p.x.abs()).max(p.y.abs())
  }
  let s = dyadic_integer(scale)
  let s2 = s * s
  if oracle_near(a.a_exact, b.a_exact, b.b_exact, s2) ||
    oracle_near(a.b_exact, b.a_exact, b.b_exact, s2) ||
    oracle_near(b.a_exact, a.a_exact, a.b_exact, s2) ||
    oracle_near(b.b_exact, a.a_exact, a.b_exact, s2) {
    (false, true)
  } else {
    (true, false)
  }
}

///|
fn oracle_bits(p : @dxfkit.Vec2) -> String {
  "\{p.x.reinterpret_as_int64()}/\{p.y.reinterpret_as_int64()}"
}

///|
// Return confirmed inter-entity count, uncertain pair identities with all
// represented endpoint bits, self-crossed outline count and segment count.
fn xclip_oracle(
  drawing : @dxfkit.Drawing,
) -> (Int32, Array[String], Int32, Int32) {
  let segments : Array[OracleSegment] = []
  let tables = drawing.section("TABLES").map(@dxfkit.parse_tables)
  for owner, p in drawing.expand_model(0.05).placed {
    if tables is Some(t) {
      if t.layer(p.layer) is Some(l) {
        if !l.is_enabled_for_checks() {
          continue
        }
      }
    }
    guard p.flat is @dxfkit.Outline(points~, closed~) else { continue }
    if points.length() < 2 {
      continue
    }
    let count = if closed { points.length() } else { points.length() - 1 }
    for edge in 0..<count {
      let a = points[edge]
      let b = points[(edge + 1) % points.length()]
      segments.push({
        a,
        b,
        a_exact: oracle_point(a),
        b_exact: oracle_point(b),
        owner,
        edge,
        count,
        closed,
        layer: p.layer.to_upper(),
      })
    }
  }
  let mut definite = 0
  let uncertain : Array[String] = []
  let self : Map[Int32, Bool] = Map([])
  for i in 0..<segments.length() {
    let a = segments[i]
    for j in (i + 1)..<segments.length() {
      let b = segments[j]
      if a.layer != b.layer {
        continue
      }
      if a.owner == b.owner {
        let delta = b.edge - a.edge
        if delta == 1 || (a.closed && delta == a.count - 1) {
          continue
        }
      }
      // A proper crossing cannot exist for disjoint *exact* boxes.
      // No expansion by the user tolerance; this is distinct from the sweep.
      if a.a.x.max(a.b.x) < b.a.x.min(b.b.x) ||
        b.a.x.max(b.b.x) < a.a.x.min(a.b.x) ||
        a.a.y.max(a.b.y) < b.a.y.min(b.b.y) ||
        b.a.y.max(b.b.y) < a.a.y.min(a.b.y) {
        continue
      }
      let (cross, ambiguous) = oracle_segment_pair(a, b)
      if cross {
        if a.owner == b.owner {
          self[a.owner] = true
        } else {
          definite += 1
        }
      }
      if ambiguous {
        uncertain.push(
          "\{a.owner}:\{a.edge}/\{b.owner}:\{b.edge} [\{oracle_bits(a.a)},\{oracle_bits(a.b)};\{oracle_bits(b.a)},\{oracle_bits(b.b)}]",
        )
      }
    }
  }
  (definite, uncertain, self.length(), segments.length())
}
