///|
test "use R12 records and OCS array from the published library" {
  let bytes = @fs.read_file_to_bytes("fixtures/ocs-array.dxf")
  let doc = @dxfkit.read_document(bytes)
  assert_true(doc.profile is @dxfkit.R12)
  assert_true(doc.read_status() is @dxfkit.ReadComplete)
  let world = doc.drawing.expand_world(0.01)
  assert_true(world.warnings.is_empty())
  assert_eq(world.placed.length(), 2)
  let last = world.placed[1]
  assert_eq(last.instances.length(), 1)
  assert_eq(last.instances[0].column, 1)
  guard last.flat is @dxfkit.Outline3(points~, closed=false) else {
    fail("expected an open WCS outline")
  }
  assert_eq(points.length(), 2)
  assert_true((points[1].x - 1.0).abs() < 1.0e-9)
  assert_true((points[1].y - 11.0).abs() < 1.0e-9)
  assert_true(points[1].z.abs() < 1.0e-9)
}

///|
test "read and compare the native BricsCAD R12 fitted mesh" {
  let bytes = @fs.read_file_to_bytes("fixtures/bricscad-v20-cubic-r12.dxf")
  let doc = @dxfkit.read_document(bytes)
  assert_true(doc.profile is @dxfkit.R12)
  assert_true(doc.read_status() is @dxfkit.ReadComplete)
  let meshes = doc.r12_semantics().entries.filter(entry => {
    entry.entity is @dxfkit.FittedMesh(_)
  })
  assert_eq(meshes.length(), 1)
  guard meshes[0].entity is @dxfkit.FittedMesh(mesh) else {
    fail("expected the native fitted polygon mesh")
  }
  assert_eq(mesh.controls.length(), 20)
  assert_eq((mesh.sample_m, mesh.sample_n), (8, 7))
  guard mesh.compare_refit(1.0e-12) is Ok(result) else {
    fail("expected a BricsCAD point comparison")
  }
  assert_eq(result.distances.length(), 56)
  assert_eq(result.outside_tolerance, 0)
}

///|
test "independent circles keep their clearance verdict under rotation" {
  let prefix = "0\nSECTION\n2\nHEADER\n9\n$ACADVER\n1\nAC1009\n0\nENDSEC\n0\nSECTION\n2\nENTITIES\n0\nCIRCLE\n8\nCUT\n10\n0\n20\n0\n40\n10\n0\nCIRCLE\n8\nCUT\n"
  for degrees in 0..<=90 {
    let angle = degrees.to_double() * @math.PI / 180.0
    for gap in [0.01, 0.10, 0.30] {
      let x = (20.0 + gap) * @math.cos(angle)
      let y = (20.0 + gap) * @math.sin(angle)
      let doc = @dxfkit.read_document(
        @utf8.encode(prefix + "10\n\{x}\n20\n\{y}\n40\n10\n0\nENDSEC\n0\nEOF\n"),
      )
      assert_true(doc.read_status() is @dxfkit.ReadComplete)
      for tol in [0.05, 0.005] {
        let r = doc.drawing.check({ tol, min_gap: 0.2, })
        let low = r.findings.any(f => {
          f.diagnostic().code is @dxfkit.InsufficientClearance
        })
        // At coarse tolerance the conservative chord-error band may overlap
        // the threshold. Require a clearance-specific warning in that case.
        let uncertain = tol == 0.05 &&
          r.has_incomplete_checks() &&
          r.findings.any(f => {
            f.check == "检查覆盖" && f.message.contains("净距阈值")
          })
        if gap == 0.30 {
          if !r.passes_strict() || !r.findings.is_empty() {
            fail(
              "false alarm at \{degrees} degrees, tol=\{tol}: \{r.to_text()}",
            )
          }
        } else if r.passes_strict() || r.has_fatal() || !(low || uncertain) {
          fail("gap=\{gap}, angle=\{degrees}, tol=\{tol}: \{r.to_text()}")
        }
      }
    }
  }
}

///|
test "ENTITIES count excludes the stored layout but both layouts remain visible" {
  let doc = @dxfkit.read_document(
    @fs.read_file_to_bytes("fixtures/layouts.dxf"),
  )
  let counts = doc.drawing.space_counts()
  assert_eq((counts.model, counts.paper, counts.unknown), (1, 1, 0))
  assert_true(counts.to_text().contains("仅 ENTITIES 顶层，合计 2 个"))
  for
    (scope, expected) in [
      (@dxfkit.ModelSpace, 16),
      (@dxfkit.PaperSpace("Layout1"), 4),
      (@dxfkit.PaperSpace("Sheet B"), 4),
    ] {
    let svg = doc.drawing.to_space_svg(0.05, scope)
    assert_eq(svg.split("<polyline ").count(), expected + 1)
  }
}
