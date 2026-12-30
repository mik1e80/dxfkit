///|
fn xyz(v : @dxfkit.Vec3) -> Array[Double] {
  [v.x, v.y, v.z]
}

///|
fn main raise {
  let dir = "testdata/ezdxf"
  for name in @fs.read_dir(dir) {
    if !name.has_suffix(".dxf") {
      continue
    }
    let path = if name.contains("/") || name.contains("\\") {
      name
    } else {
      dir + "/" + name
    }
    let scan = @dxfkit.scan_tags(@fs.read_file_to_bytes(path))
    let fields : Array[(Int32, Double)] = []
    for t in scan.tags {
      if t.value is @dxfkit.F64(v) {
        fields.push((t.code, v))
      }
    }
    let decoded : Array[(String, Array[Double])] = []
    for e in @dxfkit.build_drawing(scan).entities().entities {
      let data = match e.geom {
        Line(start~, end~) => xyz(start) + xyz(end)
        Point(at~) => xyz(at)
        Circle(center~, radius~) => xyz(center) + [radius]
        Arc(center~, radius~, start_angle~, end_angle~) =>
          xyz(center) + [radius, start_angle, end_angle]
        Ellipse(center~, major~, ratio~, start_param~, end_param~) =>
          xyz(center) + xyz(major) + [ratio, start_param, end_param]
        Face(corners~) => corners.map(xyz).flatten()
        Text(at~, ..) => xyz(at)
        Insert(at~, scale~, rotation~, ..) => xyz(at) + xyz(scale) + [rotation]
        Polyline(vertices~, closed~) if e.kind() == "LWPOLYLINE" =>
          [if closed { 1.0 } else { 0.0 }] +
          vertices.map(v => [v.at.x, v.at.y, v.bulge]).flatten()
        _ => continue
      }
      decoded.push((e.kind(), data))
    }
    println(@json.to_json((name, fields, decoded)).stringify())
  }
}
