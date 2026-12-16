// 白盒测试：加工前检查（退化几何、文字未转曲线、图层提醒）。
//
// `drawing_of` / `drawing_utf8` 定义在 `structure_wbtest.mbt`。

///|
/// 找某个检查项的第一条发现。
fn first_of(report : Report, check : String) -> Finding? {
  for f in report.findings {
    if f.check == check {
      return Some(f)
    }
  }
  None
}

///|
test "文字未转曲线：按图层汇总" {
  let d = drawing_utf8(
    "0\nSECTION\n2\nTABLES\n0\nTABLE\n2\nLAYER\n" +
    "0\nLAYER\n100\nAcDbLayerTableRecord\n2\n标注\n70\n0\n62\n7\n" +
    "0\nLAYER\n100\nAcDbLayerTableRecord\n2\n轮廓\n70\n0\n62\n7\n" +
    "0\nENDTAB\n0\nENDSEC\n" +
    "0\nSECTION\n2\nENTITIES\n" +
    "0\nTEXT\n8\n标注\n10\n0.0\n20\n0.0\n40\n1.0\n1\nA\n" +
    "0\nTEXT\n8\n标注\n10\n1.0\n20\n0.0\n40\n1.0\n1\nB\n" +
    "0\nLWPOLYLINE\n8\n轮廓\n100\nAcDbPolyline\n70\n1\n" +
    "10\n0.0\n20\n0.0\n10\n1.0\n20\n0.0\n10\n1.0\n20\n1.0\n" +
    "0\nENDSEC\n0\nEOF\n",
  )
  let r = d.check({ tol: 0.01, min_gap: 0.0, })
  assert_eq(r.count(Warn), 1)
  let f = match first_of(r, "文字未转曲线") {
    Some(f) => f
    None => fail("没报文字")
  }
  assert_true(f.message.contains("标注"))
  assert_true(f.message.contains("2"))
}

///|
test "半径非正的圆：负的致命、零的警告" {
  let d = drawing_utf8(
    "0\nSECTION\n2\nENTITIES\n" +
    "0\nCIRCLE\n5\n1A\n10\n0.0\n20\n0.0\n40\n-2.0\n" +
    "0\nCIRCLE\n5\n1B\n10\n5.0\n20\n0.0\n40\n0.0\n" +
    "0\nENDSEC\n0\nEOF\n",
  )
  let r = d.check({ tol: 0.01, min_gap: 0.0, })
  assert_eq(r.count(Fatal), 1)
  // 零半径的报「退化成一个点」；单点轮廓不重复报
  assert_eq(r.count(Warn), 1)
  assert_true(r.has_fatal())
  assert_true(r.verdict().contains("严重问题"))
}

///|
test "零长度线段被报出" {
  // 两个重合的顶点接一条线
  let d = drawing_utf8(
    "0\nSECTION\n2\nENTITIES\n" +
    "0\nLWPOLYLINE\n100\nAcDbPolyline\n70\n0\n" +
    "10\n0.0\n20\n0.0\n10\n0.0\n20\n0.0\n10\n1.0\n20\n0.0\n" +
    "0\nENDSEC\n0\nEOF\n",
  )
  let r = d.check({ tol: 0.01, min_gap: 0.0, })
  let f = match first_of(r, "退化几何") {
    Some(f) => f
    None => fail("没报退化几何")
  }
  assert_true(f.message.contains("零长度"))
}

///|
test "冻结图层上的实体给提示" {
  // 冻结层保留图层提示。整图没有参与检查的轮廓时，另报覆盖警告。
  let d = drawing_utf8(
    "0\nSECTION\n2\nTABLES\n0\nTABLE\n2\nLAYER\n" +
    "0\nLAYER\n100\nAcDbLayerTableRecord\n2\n辅助\n70\n1\n62\n7\n" +
    "0\nENDTAB\n0\nENDSEC\n" +
    "0\nSECTION\n2\nENTITIES\n" +
    "0\nLINE\n8\n辅助\n10\n0.0\n20\n0.0\n11\n1.0\n21\n0.0\n" +
    "0\nENDSEC\n0\nEOF\n",
  )
  let r = d.check({ tol: 0.01, min_gap: 0.0, })
  assert_eq(r.count(Info), 1)
  assert_eq(r.count(Warn), 1)
  assert_true(first_of(r, "图层").unwrap().message.contains("冻结"))
  assert_true(first_of(r, "检查覆盖") is Some(_))
  assert_false(r.passes_strict())
}

///|
test "展开失败进检查报告" {
  // 引用不存在的块是解析级的问题，也必须出现在结论里
  let d = drawing_utf8(
    "0\nSECTION\n2\nENTITIES\n0\nINSERT\n10\n0.0\n20\n0.0\n2\n没有\n" +
    "0\nENDSEC\n0\nEOF\n",
  )
  let r = d.check({ tol: 0.01, min_gap: 0.0, })
  assert_eq(r.count(Warn), 2)
  assert_true(first_of(r, "解析").unwrap().message.contains("没有"))
  assert_true(first_of(r, "检查覆盖") is Some(_))
}

///|
test "干净图纸零发现" {
  let d = drawing_utf8(
    "0\nSECTION\n2\nENTITIES\n" +
    "0\nLWPOLYLINE\n100\nAcDbPolyline\n70\n1\n" +
    "10\n0.0\n20\n0.0\n10\n10.0\n20\n0.0\n10\n10.0\n20\n5.0\n" +
    "10\n0.0\n20\n5.0\n" +
    "0\nENDSEC\n0\nEOF\n",
  )
  let r = d.check({ tol: 0.01, min_gap: 0.0, })
  assert_eq(r.findings.length(), 0)
  assert_true(r.verdict().contains("没发现问题"))
}

// ── 轮廓闭合 ────────────────────────────────────────────────────────────

///|
test "首尾相接的线段串成闭合轮廓" {
  // 三条线拼一个三角形，端点在容差内对上——不该报
  let d = drawing_utf8(
    "0\nSECTION\n2\nENTITIES\n" +
    "0\nLINE\n10\n0.0\n20\n0.0\n11\n1.0\n21\n0.0\n" +
    "0\nLINE\n10\n1.0\n20\n0.0\n11\n1.0\n21\n1.0\n" +
    "0\nLINE\n10\n1.0\n20\n1.0\n11\n0.0\n21\n0.0\n" +
    "0\nENDSEC\n0\nEOF\n",
  )
  let r = d.check({ tol: 0.001, min_gap: 0.0, })
  assert_eq(r.count(Fatal), 0)
  assert_eq(r.count(Warn), 0)
}

///|
test "缺一边的轮廓被报出，缝宽对得上" {
  // 三角形缺一条斜边：两个松散端点是 (0,0) 和 (1,1)，缝 = √2
  let d = drawing_utf8(
    "0\nSECTION\n2\nENTITIES\n" +
    "0\nLINE\n10\n0.0\n20\n0.0\n11\n1.0\n21\n0.0\n" +
    "0\nLINE\n10\n1.0\n20\n0.0\n11\n1.0\n21\n1.0\n" +
    "0\nENDSEC\n0\nEOF\n",
  )
  let r = d.check({ tol: 0.001, min_gap: 0.0, })
  assert_eq(r.count(Warn), 1)
  let f = first_of(r, "轮廓闭合").unwrap()
  assert_true(f.message.contains("1 处"))
  assert_true(f.message.contains("1.41"))
}

///|
test "不同图层不串链" {
  // 两条线端点重合但在不同图层——串链只在图层内部做，
  // 两边各自是一条没闭合的轮廓
  let d = drawing_utf8(
    "0\nSECTION\n2\nTABLES\n0\nTABLE\n2\nLAYER\n" +
    "0\nLAYER\n100\nAcDbLayerTableRecord\n2\n甲\n70\n0\n62\n7\n" +
    "0\nLAYER\n100\nAcDbLayerTableRecord\n2\n乙\n70\n0\n62\n7\n" +
    "0\nENDTAB\n0\nENDSEC\n" +
    "0\nSECTION\n2\nENTITIES\n" +
    "0\nLINE\n8\n甲\n10\n0.0\n20\n0.0\n11\n1.0\n21\n0.0\n" +
    "0\nLINE\n8\n乙\n10\n1.0\n20\n0.0\n11\n2.0\n21\n0.0\n" +
    "0\nENDSEC\n0\nEOF\n",
  )
  let r = d.check({ tol: 0.001, min_gap: 0.0, })
  assert_eq(r.count(Warn), 2)
}

///|
test "关闭图层上的缺口不报" {
  // 关闭层不参与闭合，这份图的严格结果因无有效轮廓而失败。
  let d = drawing_utf8(
    "0\nSECTION\n2\nTABLES\n0\nTABLE\n2\nLAYER\n" +
    "0\nLAYER\n100\nAcDbLayerTableRecord\n2\n废\n70\n0\n62\n-7\n" +
    "0\nENDTAB\n0\nENDSEC\n" +
    "0\nSECTION\n2\nENTITIES\n" +
    "0\nLINE\n8\n废\n10\n0.0\n20\n0.0\n11\n1.0\n21\n0.0\n" +
    "0\nENDSEC\n0\nEOF\n",
  )
  let r = d.check({ tol: 0.001, min_gap: 0.0, })
  assert_eq(r.count(Warn), 1)
  assert_eq(r.count(Info), 1)
  assert_true(first_of(r, "轮廓闭合") is None)
  assert_true(first_of(r, "检查覆盖") is Some(_))
  assert_false(r.passes_strict())
}

///|
test "闭合的多段线不参与串链" {
  let d = drawing_utf8(
    "0\nSECTION\n2\nENTITIES\n" +
    "0\nLWPOLYLINE\n100\nAcDbPolyline\n70\n1\n" +
    "10\n0.0\n20\n0.0\n10\n1.0\n20\n0.0\n10\n1.0\n20\n1.0\n" +
    "0\nENDSEC\n0\nEOF\n",
  )
  let r = d.check({ tol: 0.001, min_gap: 0.0, })
  assert_eq(r.findings.length(), 0)
}

// ── 自相交与重复切割 ────────────────────────────────────────────────────

///|
test "8 字形轮廓被报自相交" {
  // 闭合蝴蝶结：两条对角边在中点穿过（非相邻段）
  let d = drawing_utf8(
    "0\nSECTION\n2\nENTITIES\n" +
    "0\nLWPOLYLINE\n100\nAcDbPolyline\n70\n1\n" +
    "10\n0.0\n20\n0.0\n10\n2.0\n20\n2.0\n10\n2.0\n20\n0.0\n10\n0.0\n20\n2.0\n" +
    "0\nENDSEC\n0\nEOF\n",
  )
  let r = d.check({ tol: 0.001, min_gap: 0.0, })
  assert_eq(r.count(Warn), 1)
  assert_true(first_of(r, "自相交").unwrap().message.contains("1 条"))
}

///|
test "两条重合的线被报重复切割" {
  // 同一段线画两遍——串链会把它们串成一个零面积的环（不算开口），
  // 但重复切割必须报
  let d = drawing_utf8(
    "0\nSECTION\n2\nENTITIES\n" +
    "0\nLINE\n8\n轮廓\n10\n0.0\n20\n0.0\n11\n1.0\n21\n0.0\n" +
    "0\nLINE\n8\n轮廓\n10\n0.0\n20\n0.0\n11\n1.0\n21\n0.0\n" +
    "0\nENDSEC\n0\nEOF\n",
  )
  let r = d.check({ tol: 0.001, min_gap: 0.0, })
  assert_eq(r.count(Warn), 1)
  assert_true(first_of(r, "重复切割").unwrap().message.contains("1 对"))
}

///|
test "部分重叠也算重复切割" {
  let d = drawing_utf8(
    "0\nSECTION\n2\nENTITIES\n" +
    "0\nLINE\n10\n0.0\n20\n0.0\n11\n2.0\n21\n0.0\n" +
    "0\nLINE\n10\n1.0\n20\n0.0\n11\n3.0\n21\n0.0\n" +
    "0\nENDSEC\n0\nEOF\n",
  )
  let r = d.check({ tol: 0.001, min_gap: 0.0, })
  assert_true(first_of(r, "重复切割") is Some(_))
}

///|
test "相邻段不算重复，正常折线零发现" {
  let d = drawing_utf8(
    "0\nSECTION\n2\nENTITIES\n" +
    "0\nLWPOLYLINE\n100\nAcDbPolyline\n70\n1\n" +
    "10\n0.0\n20\n0.0\n10\n4.0\n20\n0.0\n10\n4.0\n20\n3.0\n10\n0.0\n20\n3.0\n" +
    "0\nENDSEC\n0\nEOF\n",
  )
  let r = d.check({ tol: 0.001, min_gap: 0.0, })
  assert_eq(r.findings.length(), 0)
}

///|
test "不同图层不算重复" {
  let d = drawing_utf8(
    "0\nSECTION\n2\nTABLES\n0\nTABLE\n2\nLAYER\n" +
    "0\nLAYER\n100\nAcDbLayerTableRecord\n2\n甲\n70\n0\n62\n7\n" +
    "0\nLAYER\n100\nAcDbLayerTableRecord\n2\n乙\n70\n0\n62\n7\n" +
    "0\nENDTAB\n0\nENDSEC\n" +
    "0\nSECTION\n2\nENTITIES\n" +
    "0\nLWPOLYLINE\n8\n甲\n100\nAcDbPolyline\n70\n1\n" +
    "10\n0.0\n20\n0.0\n10\n1.0\n20\n0.0\n10\n1.0\n20\n1.0\n" +
    "0\nLWPOLYLINE\n8\n乙\n100\nAcDbPolyline\n70\n1\n" +
    "10\n0.0\n20\n0.0\n10\n1.0\n20\n0.0\n10\n1.0\n20\n1.0\n" +
    "0\nENDSEC\n0\nEOF\n",
  )
  let r = d.check({ tol: 0.001, min_gap: 0.0, })
  assert_true(first_of(r, "重复切割") is None)
  assert_true(first_of(r, "自相交") is None)
}

///|
test "报告排版：每条一行，末尾统计和结论" {
  let d = drawing_utf8(
    "0\nSECTION\n2\nENTITIES\n0\nCIRCLE\n10\n0.0\n20\n0.0\n40\n-1.0\n" +
    "0\nENDSEC\n0\nEOF\n",
  )
  let text = d.check({ tol: 0.01, min_gap: 0.0, }).to_text()
  assert_true(text.contains("[致命] [退化几何]"))
  assert_true(text.contains("需要修正几何定义"))
  assert_true(text.contains("致命 1 · 警告 0 · 提示 0"))
  assert_true(text.contains("严重问题"))
}

// ── 最小间隙 ────────────────────────────────────────────────────────────

///|
test "同心方框净距不足被报出" {
  // 外框 10×10、内框贴边留 0.9；要求的净距是 1 → 差一点点，报
  let d = drawing_utf8(
    "0\nSECTION\n2\nENTITIES\n" +
    "0\nLWPOLYLINE\n100\nAcDbPolyline\n70\n1\n" +
    "10\n0.0\n20\n0.0\n10\n10.0\n20\n0.0\n10\n10.0\n20\n10.0\n10\n0.0\n20\n10.0\n" +
    "0\nLWPOLYLINE\n100\nAcDbPolyline\n70\n1\n" +
    "10\n0.9\n20\n0.9\n10\n9.1\n20\n0.9\n10\n9.1\n20\n9.1\n10\n0.9\n20\n9.1\n" +
    "0\nENDSEC\n0\nEOF\n",
  )
  let r = d.check({ tol: 0.001, min_gap: 1.0, })
  assert_eq(r.count(Warn), 1)
  let f = first_of(r, "最小间隙").unwrap()
  assert_true(f.message.contains("1 对"))
  assert_true(f.message.contains("0.9"))
}

///|
test "净距够宽不报" {
  // 同样的方框，缝放宽到 1.2（要求 1）
  let d = drawing_utf8(
    "0\nSECTION\n2\nENTITIES\n" +
    "0\nLWPOLYLINE\n100\nAcDbPolyline\n70\n1\n" +
    "10\n0.0\n20\n0.0\n10\n10.0\n20\n0.0\n10\n10.0\n20\n10.0\n10\n0.0\n20\n10.0\n" +
    "0\nLWPOLYLINE\n100\nAcDbPolyline\n70\n1\n" +
    "10\n1.2\n20\n1.2\n10\n8.8\n20\n1.2\n10\n8.8\n20\n8.8\n10\n1.2\n20\n8.8\n" +
    "0\nENDSEC\n0\nEOF\n",
  )
  let r = d.check({ tol: 0.001, min_gap: 1.0, })
  assert_true(first_of(r, "最小间隙") is None)
}

///|
test "clearance between closed circles cannot be waived at tessellation vertices" {
  for
    (x, y) in [
      ("20.01", "0"),
      ("20.00695238", "0.34922265"),
      ("14.14920669", "14.14920669"),
      ("0", "20.01"),
      ("20.1", "0"),
      ("20.3", "0"),
    ] {
    let d = drawing_utf8(
      "0\nSECTION\n2\nHEADER\n9\n$ACADVER\n1\nAC1009\n0\nENDSEC\n0\nSECTION\n2\nENTITIES\n" +
      "0\nCIRCLE\n8\nCUT\n10\n0\n20\n0\n40\n10\n" +
      "0\nCIRCLE\n8\nCUT\n10\n" +
      x +
      "\n20\n" +
      y +
      "\n40\n10\n0\nENDSEC\n0\nEOF\n",
    )
    for tol in [0.05, 0.005] {
      let r = d.check({ tol, min_gap: 0.2, })
      assert_eq(r.passes_strict(), x == "20.3")
      if x == "20.3" {
        assert_true(r.findings.is_empty())
      } else if x == "20.1" && tol == 0.05 {
        assert_true(r.has_incomplete_checks())
      } else {
        assert_true(first_of(r, "最小间隙") is Some(_))
      }
    }
  }
}

///|
test "clearance at an interior polyline vertex is not an open path join" {
  let d = drawing_utf8(
    "0\nSECTION\n2\nENTITIES\n0\nLWPOLYLINE\n90\n3\n10\n0\n20\n0\n10\n5\n20\n0\n10\n10\n20\n0\n" +
    "0\nLINE\n10\n5\n20\n0.01\n11\n5\n21\n5\n0\nENDSEC\n0\nEOF\n",
  )
  assert_true(
    first_of(d.check({ tol: 0.05, min_gap: 0.2, }), "最小间隙") is Some(_),
  )
}

///|
test "clearance distinguishes a real gap between open ends from a shared endpoint" {
  let d = drawing_utf8(
    "0\nSECTION\n2\nENTITIES\n0\nLINE\n10\n0\n20\n0\n11\n5\n21\n0\n" +
    "0\nLINE\n10\n5\n20\n0.01\n11\n5\n21\n5\n0\nENDSEC\n0\nEOF\n",
  )
  assert_true(
    first_of(d.check({ tol: 0.05, min_gap: 0.2, }), "最小间隙") is Some(_),
  )
}

///|
test "端点相接的轮廓不算净距问题" {
  // L 形的两条线在拐角相接——那是串接，不是窄缝
  let d = drawing_utf8(
    "0\nSECTION\n2\nENTITIES\n" +
    "0\nLINE\n10\n0.0\n20\n0.0\n11\n5.0\n21\n0.0\n" +
    "0\nLINE\n10\n5.0\n20\n0.0\n11\n5.0\n21\n5.0\n" +
    "0\nENDSEC\n0\nEOF\n",
  )
  let r = d.check({ tol: 0.001, min_gap: 1.0, })
  assert_true(first_of(r, "最小间隙") is None)
}

///|
test "min_gap 为 0 时不查净距" {
  let d = drawing_utf8(
    "0\nSECTION\n2\nENTITIES\n" +
    "0\nLINE\n10\n0.0\n20\n0.0\n11\n10.0\n21\n0.0\n" +
    "0\nLINE\n10\n0.0\n20\n0.5\n11\n10.0\n21\n0.5\n" +
    "0\nENDSEC\n0\nEOF\n",
  )
  let r = d.check({ tol: 0.001, min_gap: 0.0, })
  assert_true(first_of(r, "最小间隙") is None)
}

///|
test "引用图层表里没有的图层" {
  let d = drawing_utf8(
    "0\nSECTION\n2\nTABLES\n0\nTABLE\n2\nLAYER\n" +
    "0\nLAYER\n100\nAcDbLayerTableRecord\n2\n0\n70\n0\n62\n7\n" +
    "0\nENDTAB\n0\nENDSEC\n" +
    "0\nSECTION\n2\nENTITIES\n" +
    "0\nLWPOLYLINE\n8\n幽灵\n100\nAcDbPolyline\n70\n1\n" +
    "10\n0.0\n20\n0.0\n10\n1.0\n20\n0.0\n10\n1.0\n20\n1.0\n" +
    "0\nENDSEC\n0\nEOF\n",
  )
  let r = d.check({ tol: 0.01, min_gap: 0.0, })
  assert_eq(r.count(Warn), 1)
  assert_true(first_of(r, "图层").unwrap().message.contains("幽灵"))
}
