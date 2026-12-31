// 对已支持的二维轮廓做几何辅助检查，不能判断完整可加工性。
//
// 检查在**展开之后**的世界坐标折线上做：块引用已经摊平、曲线已经
// 离散——检查不该关心「这条线在哪个块的哪一层引用里」。需要原始
// 实体信息的地方（句柄、半径），`Placed` 里带着源实体。
//
// 每条发现带严重程度：Info 只是说明情况、Warn 影响加工质量、
// Fatal 表示本工具要求优先修正的输入或几何问题。
//
// **这一层只报告，不修改。** 替用户改图纸（自动闭合、删重复线）
// 是另一个产品——工具把问题指出来，改不改归设计者。
//
// 整个检查是**保守**的：报出来的可以人工核对，漏报的直接切废件。
// 所以措辞宁可偏「确认一下」，不替用户下「没问题」的定论。

///|
/// 发现的严重程度。
pub(all) enum Severity {
  /// 辅助信息
  Info
  /// 需要使用者复核的问题或覆盖限制
  Warn
  /// 严重输入或几何问题
  Fatal
}

///|
/// 一条发现。
pub(all) struct Finding {
  /// 检查项名字（`退化几何` / `文字未转曲线` / …），报告按它分组
  check : String
  severity : Severity
  message : String
}

///|
/// 检查报告。
pub(all) struct Report {
  findings : Array[Finding]
}

///|
/// 统计某个严重程度的条数。
pub fn Report::count(self : Report, severity : Severity) -> Int32 {
  let mut n = 0
  for f in self.findings {
    let hit = match (f.severity, severity) {
      (Info, Info) | (Warn, Warn) | (Fatal, Fatal) => true
      _ => false
    }
    if hit {
      n = n + 1
    }
  }
  n
}

///|
/// 有没有致命问题。
pub fn Report::has_fatal(self : Report) -> Bool {
  self.count(Fatal) > 0
}

///|
/// 是否存在输入恢复、覆盖限制、未转轮廓文字或无效检查参数。
/// 只描述本次所选检查的完整性，不表示完整 DXF 兼容或可加工性。
/// 保留 Finding 原来的分类，避免调用方依赖解析文字来判断完整性。
pub fn Report::has_incomplete_checks(self : Report) -> Bool {
  self.findings.any(f => {
    match f.check {
      "解析" | "检查覆盖" | "文字未转曲线" | "参数" => true
      _ => false
    }
  })
}

///|
/// 一句话结论。**检查项有限，没问题不等于万事大吉**——措辞上
/// 不替用户打包票。
pub fn Report::verdict(self : Report) -> String {
  let fatal = self.count(Fatal)
  let summary = if fatal > 0 {
    "本次检查发现 \{fatal} 个严重问题，请修正并复核图纸。"
  } else {
    let warn = self.count(Warn)
    if warn > 0 {
      "本次检查发现 \{warn} 个警告，请复核图纸与加工条件。"
    } else {
      "本次已覆盖的检查项没发现问题；不构成可加工保证，请确认单位、材料、刀具和工艺。"
    }
  }
  if self.has_incomplete_checks() {
    "检查不完整：存在未解析、未转换或未能检查的内容。\{summary}"
  } else {
    summary
  }
}

///|
/// 检查参数。
pub(all) struct CheckOptions {
  /// 离散 / 重合判定的容差
  tol : Double
  /// 同图层不同实体的折线距离低于此值时提示；不测单实体窄颈。
  ///
  /// **0 表示不查这条**——净距合不合格取决于材料与工艺
  ///（1 毫米的钢和 1 毫米的纸板不是一回事，激光和铣刀也不是），
  /// 没有能通用的默认值，必须由调用方给。
  min_gap : Double
}

///|
/// 严重程度的中文标签。
pub fn severity_label(sev : Severity) -> String {
  match sev {
    Info => "提示"
    Warn => "警告"
    Fatal => "致命"
  }
}

///|
/// 报告 → 纯文本：每条发现一行 `[严重程度] [检查项] 说明`，
/// 末尾是统计和结论。CLI 和网页版都从这里取排版——两边永远不会打架。
pub fn Report::to_text(self : Report) -> String {
  let sb = StringBuilder()
  if self.findings.length() == 0 {
    sb.write_string("（没有发现）\n")
  } else {
    for f in self.findings {
      sb.write_string(
        "[\{severity_label(f.severity)}] [\{f.check}] \{f.message}\n",
      )
    }
  }
  sb.write_string(
    "致命 \{self.count(Fatal)} · 警告 \{self.count(Warn)} · 提示 \{self.count(Info)}\n",
  )
  sb.write_string(self.verdict())
  sb.to_string()
}

///|
/// 加工前检查。
///
/// `tol` 既是离散容差、也是判定尺度（重合、闭合都拿它比）。
pub fn Drawing::check(self : Drawing, opt : CheckOptions) -> Report {
  if !positive_tolerance(opt.tol) ||
    !finite_number(opt.min_gap) ||
    opt.min_gap < 0.0 {
    return self.check_expansion(opt, { placed: [], warnings: [], })
  }
  self.check_expansion(opt, self.expand_model(opt.tol))
}

///|
/// 按显式图纸预算检查；预算截断原因进入检查不完整报告。
pub fn Drawing::check_with_limits(
  self : Drawing,
  opt : CheckOptions,
  limits : ExpandLimits,
) -> Report {
  if !positive_tolerance(opt.tol) ||
    !finite_number(opt.min_gap) ||
    opt.min_gap < 0.0 {
    return self.check_expansion(opt, { placed: [], warnings: [], })
  }
  self.check_expansion(opt, self.expand_model_with_limits(opt.tol, limits))
}

///|
/// Opt-in model-space review. Adds inter-layer gaps, parallel neck
/// candidates and uncertain curved contacts to the standard checks.
pub fn Drawing::check_extended(
  self : Drawing,
  opt : CheckOptions,
  budget~ : GeometryBudget = GeometryBudget::default(),
) -> Report {
  if !positive_tolerance(opt.tol) ||
    !finite_number(opt.min_gap) ||
    opt.min_gap < 0.0 {
    return self.check(opt)
  }
  self.check_expansion(opt, self.expand_model(opt.tol), budget~, extended=true)
}

///|
fn Drawing::check_expansion(
  self : Drawing,
  opt : CheckOptions,
  exp : Expansion,
  budget~ : GeometryBudget = GeometryBudget::default(),
  curve_error? : Double,
  extended~ : Bool = false,
) -> Report {
  let tol = opt.tol
  let findings : Array[Finding] = []
  if !positive_tolerance(tol) ||
    !finite_number(opt.min_gap) ||
    opt.min_gap < 0.0 {
    return {
      findings: [
        {
          check: "参数",
          severity: Fatal,
          message: "容差必须是正的有限数字，最小净距必须是非负有限数字",
        },
      ],
    }
  }
  // 展开过程中的问题（缺块、循环引用）本身就是检查结论
  for w in exp.warnings {
    findings.push({ check: "解析", severity: Warn, message: w, })
  }
  if !preview_range_ok(exp) ||
    tol < 1.0e-100 ||
    tol > 1.0e100 ||
    opt.min_gap > 1.0e100 {
    findings.push({
      check: "检查覆盖",
      severity: Warn,
      message: "几何数值或预览资源超出安全范围；XY检查与SVG未完成",
    })
    return { findings, }
  }
  // 已解码不等于已检查几何。不能让未支持实体或空图纸得到无问题结论。
  let unsupported : Array[(String, Int32)] = []
  let tables = self.section("TABLES").map(parse_tables)
  let mut outlines = 0
  for p in exp.placed {
    match p.flat {
      Outline(points~, ..) =>
        if points.length() >= 2 && !is_uncut_layer(tables, p.layer) {
          outlines = outlines + 1
        }
      _ => ()
    }
    match p.entity.geom {
      Face(..) =>
        if !((p.entity.kind() == "SOLID" || p.entity.kind() == "TRACE") &&
          p.flat is Outline(..)) {
          bump(unsupported, p.entity.kind())
        }
      Hatch(..) | Dimension(..) | Unknown => bump(unsupported, p.entity.kind())
      _ => ()
    }
  }
  for item in unsupported {
    findings.push({
      check: "检查覆盖",
      severity: Warn,
      message: "\{item.1} 个 \{item.0} 实体的轮廓未参与检查；保留记录不表示已验证几何",
    })
  }
  if outlines == 0 {
    findings.push({
      check: "检查覆盖",
      severity: Warn,
      message: "没有可检查的二维轮廓；空文件、文字或未支持实体不能作为检查通过的依据",
    })
  }
  // 退化几何：逐条看，每条都要能定位（图层 + 句柄）
  for p in exp.placed {
    check_degenerate(p, findings)
  }
  // 文字和图层按图层汇总——不然一份图纸几百条文字会刷屏
  check_texts(exp.placed, findings)
  check_layers(tables, exp.placed, findings)
  let work : CheckWork = {
    remaining: budget.max_candidates,
    stopped: budget.max_candidates <= 0,
  }
  if !work.stopped {
    check_closure(exp.placed, tables, tol, findings, work)
  }
  if !work.stopped {
    let segments = index_layer_segments(
      exp.placed,
      tables,
      curve_error.unwrap_or(tol),
    )
    check_crossings(segments, tol, findings, work)
    if !work.stopped {
      check_min_gap(segments, opt, findings, work)
    }
    if extended && !work.stopped {
      check_extra_contacts(segments, opt, findings, work)
    }
  }
  if work.stopped {
    findings.push({
      check: "检查覆盖",
      severity: Warn,
      message: "几何候选对达到资源上限；后续拓扑/相交/净距检查未完成",
    })
  }
  { findings, }
}

///|
/// 退化几何：半径非正的圆 / 弧、单点或空轮廓、零长度线段。
fn check_degenerate(p : Placed, findings : Array[Finding]) -> Unit {
  // 半径只有展开前的实体看得到（离散之后就只剩点列了）
  match p.entity.geom {
    Circle(radius~, ..) => check_radius(p, "圆", radius, findings)
    Arc(radius~, ..) => check_radius(p, "圆弧", radius, findings)
    _ => ()
  }
  match p.flat {
    Outline(points~, closed~) => {
      let n = points.length()
      if n == 0 {
        findings.push({
          check: "退化几何",
          severity: Warn,
          message: "\{where_of(p)}有一条空轮廓",
        })
      } else if n == 1 {
        // 圆 / 弧的单点轮廓已经在半径检查里报过，别重复
        let kind = p.entity.kind()
        if !(kind == "CIRCLE" || kind == "ARC") {
          findings.push({
            check: "退化几何",
            severity: Warn,
            message: "\{where_of(p)}有只有一个点的轮廓（\{kind}）",
          })
        }
      } else {
        let segs = if closed { n } else { n - 1 }
        let mut zeros = 0
        let mut i = 0
        while i < segs {
          if same_point_at_roundoff(points[i], points[(i + 1) % n]) {
            zeros = zeros + 1
          }
          i = i + 1
        }
        // A self-crossing ring can have non-collinear edges and zero signed
        // area. Its crossing is reported separately by the topology check.
        if closed && !has_noncollinear_points(points) {
          findings.push({
            check: "退化几何",
            severity: Warn,
            message: "\{where_of(p)}的闭合轮廓没有可确认的非零面积",
          })
        }
        if zeros > 0 {
          findings.push({
            check: "退化几何",
            severity: Warn,
            message: "\{where_of(p)}的轮廓里有 \{zeros} 段零长度线段",
          })
        }
      }
    }
    _ => ()
  }
}

///|
// Allow a few floating-point operations of rounding independently of drawing tolerance.
let geometry_roundoff : Double = 3.552713678800501e-15

///|
fn same_point_at_roundoff(a : Vec2, b : Vec2) -> Bool {
  (a.x - b.x).abs() <= a.x.abs().max(b.x.abs()) * geometry_roundoff &&
  (a.y - b.y).abs() <= a.y.abs().max(b.y.abs()) * geometry_roundoff
}

///|
fn has_noncollinear_points(points : Array[Vec2]) -> Bool {
  let origin = points[0]
  let mut axis = Vec2::zero()
  let mut axis_scale = 0.0
  for point in points {
    let offset = point.sub(origin)
    let scale = offset.x.abs().max(offset.y.abs())
    if scale > axis_scale {
      axis = offset
      axis_scale = scale
    }
  }
  if axis_scale == 0.0 {
    return false
  }
  let x = axis.x / axis_scale
  let y = axis.y / axis_scale
  for point in points {
    let offset = point.sub(origin)
    let scale = offset.x.abs().max(offset.y.abs())
    if scale > 0.0 {
      // Normalize each vector before forming the products to avoid underflow.
      let lhs = x * (offset.y / scale)
      let rhs = y * (offset.x / scale)
      if (lhs - rhs).abs() > (lhs.abs() + rhs.abs()) * geometry_roundoff {
        return true
      }
    }
  }
  false
}

///|
fn check_radius(
  p : Placed,
  what : String,
  radius : Double,
  findings : Array[Finding],
) -> Unit {
  if radius < 0.0 {
    findings.push({
      check: "退化几何",
      severity: Fatal,
      message: "\{where_of(p)}的\{what}半径是负数（\{radius}），需要修正几何定义",
    })
  } else if radius == 0.0 {
    findings.push({
      check: "退化几何",
      severity: Warn,
      message: "\{where_of(p)}的\{what}半径是 0——退化成一个点",
    })
  }
}

///|
/// 文字未转轮廓：不检查字形几何，下游软件的处理方式由使用者确认。
fn check_texts(placed : Array[Placed], findings : Array[Finding]) -> Unit {
  let counts : Array[(String, Int32)] = []
  for p in placed {
    let is_text = match p.entity.kind() {
      "TEXT" | "MTEXT" | "ATTRIB" | "ATTDEF" => true
      _ => false
    }
    if is_text {
      bump(counts, p.layer)
    }
  }
  for c in counts {
    findings.push({
      check: "文字未转曲线",
      severity: Warn,
      message: "图层「\{c.0}」上有 \{c.1} 处文字：文字尚未转换为轮廓，本工具不检查字形几何，请确认下游软件的文字处理方式。",
    })
  }
}

///|
/// 图层相关的提醒：关闭 / 冻结的图层上有东西、引用了图层表里没有的图层。
fn check_layers(
  tables : Tables?,
  placed : Array[Placed],
  findings : Array[Finding],
) -> Unit {
  let tables = match tables {
    Some(t) => t
    None => return
  }
  let defined : Map[String, Bool] = Map([])
  let mut duplicates = 0
  for l in tables.layers {
    let key = l.name.to_upper()
    if defined.contains(key) {
      duplicates += 1
      continue
    }
    defined[key] = true
    let mut status = ""
    if l.is_off() {
      status = "关闭"
    } else if l.frozen {
      status = "冻结"
    }
    if status == "" {
      continue
    }
    let mut n = 0
    for p in placed {
      if p.layer.to_upper() == key {
        n = n + 1
      }
    }
    if n > 0 {
      findings.push({
        check: "图层",
        severity: Info,
        message: "图层「\{l.name}」是\{status}的，上面有 \{n} 条实体：本工具在部分几何检查中跳过该关闭/冻结图层，请确认下游软件的实际处理方式。",
      })
    }
  }
  if duplicates > 0 {
    findings.push({
      check: "检查覆盖",
      severity: Warn,
      message: "图层表有 \{duplicates} 条重复定义，名称按不区分大小写比较",
    })
  }
  // 引用了图层表里没有的图层：引用完整性问题
  let unknown : Array[(String, Int32)] = []
  for p in placed {
    if p.layer != "" && tables.layer(p.layer) is None {
      bump(unknown, p.layer)
    }
  }
  for u in unknown {
    findings.push({
      check: "图层",
      severity: Warn,
      message: "图层「\{u.0}」不在图层表里，但有 \{u.1} 条实体引用它",
    })
  }
}

///|
/// 轮廓闭合：同层开放折线建立端点等价图，按连通分量和度数判读。
///
/// 为什么不标致命：**判断不了意图**——轮廓件缺一段确实会散架，
/// 但刻线、折弯线和有意留的开口本来就是开口。报出来让人确认，
/// 比替用户下结论诚实。
///
/// 本工具的闭合检查跳过关闭 / 冻结图层；这不推断下游软件或机床行为。
///
/// 候选端点沿X扫掠并扣减共享预算；分叉不以贪心顺序猜测连接。
fn check_closure(
  placed : Array[Placed],
  tables : Tables?,
  tol : Double,
  findings : Array[Finding],
  work : CheckWork,
) -> Unit {
  let by_layer : Map[String, Array[(Vec2, Vec2)]] = Map([])
  let names : Array[String] = []
  for p in placed {
    if p.flat is Outline(points~, closed=false) &&
      points.length() >= 2 &&
      !is_uncut_layer(tables, p.layer) {
      let edge = (points[0], points[points.length() - 1])
      let layer = p.layer.to_upper()
      match by_layer.get(layer) {
        Some(edges) => edges.push(edge)
        None => {
          by_layer[layer] = [edge]
          names.push(layer)
        }
      }
    }
  }
  for layer in names {
    let edges = by_layer[layer]
    let (open_count, worst_gap, at, branched) = endpoint_topology(
      edges, tol, work,
    )
    if work.stopped {
      return
    }
    if branched {
      findings.push({
        check: "轮廓连接",
        severity: Warn,
        message: "图层「\{layer}」存在分叉或多重端点连接；不能视为普通闭合环",
      })
    }
    if open_count > 0 {
      let description = if branched {
        "非简单闭合环的连通分量（开放或分叉）"
      } else {
        "轮廓没闭合"
      }
      findings.push({
        check: "轮廓闭合",
        severity: Warn,
        message: "图层「\{layer}」上有 \{open_count} 处\{description}——端点间距样本 \{worst_gap}（(\{at.x}, \{at.y}) 附近）；若用于封闭区域切割，请确认端点连接；开放刀路需按工艺判断",
      })
    }
  }
}

// ── 自相交与重复切割 ────────────────────────────────────────────────────
//
// 两条检查都要「线段和线段比」，朴素两两配对是 O(n²)——图纸上千条
// 线段就顶不住了。做法是按 min_x 排序后扫掠：每段只需要和 min_x
// 落在自己 x 区间内的段比（再加 y 方向的包围盒粗筛），
// 典型图纸上候选对是线性的。

///|
/// 一条待检线段：两个端点 + 包围盒 + 身份（哪条折线的第几段）。
priv struct CutSeg {
  a : Vec2
  b : Vec2
  min_x : Double
  max_x : Double
  min_y : Double
  max_y : Double
  /// 属于第几条展开几何（数组下标）
  owner : Int32
  curve_error : Double
  /// 折线里的第几段
  seg : Int32
  /// 折线总段数（判断环绕相邻用）
  count : Int32
  closed : Bool
}

///|
/// 自相交（轮廓自己和自己交叉）与重复切割（线段重叠）。
///
/// - **自相交**只算「真正穿过」：交点严格在两段内部。端点相接不算
///   （可能是合法的连接点），共线重叠也不在这里报（归重复切割）。
/// - **重复切割**算共线重叠：同一刀会切两遍，激光会烧焦、铣刀多切一刀。
/// - 共线重叠也检查相邻段，以捕获反向折返。
/// - 只在会被切到的图层上查，和闭合检查一个口径。
fn check_crossings(
  layers : Array[(String, Array[CutSeg])],
  tol : Double,
  findings : Array[Finding],
  work : CheckWork,
) -> Unit {
  for (layer, segs) in layers {
    if segs.length() < 2 {
      continue
    }
    let self_crossed : Map[Int32, Bool] = Map([])
    let mut cross_pairs = 0
    let mut uncertain_cross_pairs = 0
    let mut dup_pairs = 0
    let mut dup_len = 0.0
    let mut dup_at = Vec2::zero()
    let mut dup_has = false
    let mut i = 0
    while i < segs.length() {
      let s = segs[i]
      let mut j = i + 1
      while j < segs.length() && segs[j].min_x <= s.max_x + tol {
        if !work.spend() {
          return
        }
        let t = segs[j]
        // y 方向粗筛
        if !(t.min_y > s.max_y + tol || s.min_y > t.max_y + tol) {
          if !(s.owner == t.owner && adjacent_segs(s, t)) {
            let (crossed, uncertain) = crossing_status(s.a, s.b, t.a, t.b)
            if crossed {
              if s.owner == t.owner {
                self_crossed[s.owner] = true
              } else {
                cross_pairs += 1
              }
            } else if uncertain {
              uncertain_cross_pairs += 1
            }
          }
          let over = overlap_length(s.a, s.b, t.a, t.b, tol)
          if over > tol {
            dup_pairs += 1
            dup_len += over
            if !dup_has {
              dup_at = s.a
              dup_has = true
            }
          }
        }
        j = j + 1
      }
      i = i + 1
    }
    if self_crossed.length() > 0 {
      findings.push({
        check: "自相交",
        severity: Warn,
        message: "图层「\{layer}」有 \{self_crossed.length()} 条轮廓自相交，请确认是否符合设计",
      })
    }
    if cross_pairs > 0 {
      findings.push({
        check: "轮廓交叉",
        severity: Warn,
        message: "图层「\{layer}」有 \{cross_pairs} 对来自不同实体的线段发生内部交叉",
      })
    }
    if uncertain_cross_pairs > 0 {
      findings.push({
        check: "检查覆盖",
        severity: Warn,
        message: "图层「\{layer}」有 \{uncertain_cross_pairs} 对候选交叉处于数值舍入范围；不能确定端点接触或内部交叉，请移近原点后复核",
      })
    }
    if dup_pairs > 0 {
      findings.push({
        check: "重复切割",
        severity: Warn,
        message: "图层「\{layer}」有 \{dup_pairs} 对线段重叠（共 \{dup_len} 长度，(\{dup_at.x}, \{dup_at.y}) 附近），请确认是否存在重复路径",
      })
    }
  }
}

///|
/// Build one index shared by self-intersection, overlap, and clearance.
fn index_layer_segments(
  placed : Array[Placed],
  tables : Tables?,
  curve_error : Double,
) -> Array[(String, Array[CutSeg])] {
  let index : Map[String, Array[CutSeg]] = Map([])
  let layers : Array[(String, Array[CutSeg])] = []
  for owner, p in placed {
    guard p.flat is Outline(points~, closed~) else { continue }
    let n = points.length()
    if n < 2 || is_uncut_layer(tables, p.layer) {
      continue
    }
    let key = p.layer.to_upper()
    let segs = match index.get(key) {
      Some(segs) => segs
      None => {
        let segs : Array[CutSeg] = []
        index[key] = segs
        layers.push((p.layer, segs))
        segs
      }
    }
    let error = match p.entity.geom {
      Circle(..) | Arc(..) | Ellipse(..) | Spline(..) => curve_error
      Polyline(vertices~, ..) if vertices.any(v => v.bulge != 0.0) =>
        curve_error
      _ => 0.0
    }
    let count = if closed { n } else { n - 1 }
    for i in 0..<count {
      let a = points[i]
      let b = points[(i + 1) % n]
      segs.push({
        a,
        b,
        min_x: a.x.min(b.x),
        max_x: a.x.max(b.x),
        min_y: a.y.min(b.y),
        max_y: a.y.max(b.y),
        owner,
        curve_error: error,
        seg: i,
        count,
        closed,
      })
    }
  }
  for (_, segs) in layers {
    segs.sort_by((a, b) => {
      if a.min_x < b.min_x {
        -1
      } else if a.min_x > b.min_x {
        1
      } else {
        0
      }
    })
  }
  layers
}

///|
/// 同一折线里的相邻段（闭合折线首尾相接的那对也算）。
fn adjacent_segs(s : CutSeg, t : CutSeg) -> Bool {
  let d = if s.seg > t.seg { s.seg - t.seg } else { t.seg - s.seg }
  if d == 1 {
    return true
  }
  s.closed && d == s.count - 1
}

///|
/// 两段**真正穿过**（交点严格在两段的内部）才算交叉。
/// 端点相接、共线重叠都不算——前者可能是合法的连接，
/// 后者归「重复切割」。返回 (确认交叉, 数值不确定)，不确定时由调用者汇总为覆盖警告。
fn crossing_status(a1 : Vec2, a2 : Vec2, b1 : Vec2, b2 : Vec2) -> (Bool, Bool) {
  // Orthogonal axis-aligned segments can use strict comparisons only:
  // neither subtracting world coordinates nor a scale-sized contact envelope
  // is required. This is exact for the represented XY endpoint coordinates.
  if a1.y == a2.y && b1.x == b2.x {
    return (
      a1.x.min(a2.x) < b1.x &&
      b1.x < a1.x.max(a2.x) &&
      b1.y.min(b2.y) < a1.y &&
      a1.y < b1.y.max(b2.y),
      false,
    )
  }
  if a1.x == a2.x && b1.y == b2.y {
    return (
      b1.x.min(b2.x) < a1.x &&
      a1.x < b1.x.max(b2.x) &&
      a1.y.min(a2.y) < b1.y &&
      b1.y < a1.y.max(a2.y),
      false,
    )
  }
  // Endpoint closure may use the drawing tolerance, but a strict geometric
  // crossing cannot be excused just because two otherwise distinct endpoints
  // are within that tolerance. Ambiguous numerical contact is reported as
  // incomplete, not silently accepted.
  let d1 = orient(a1, a2, b1)
  let d2 = orient(a1, a2, b2)
  let d3 = orient(b1, b2, a1)
  let d4 = orient(b1, b2, a2)
  if !(((d1 > 0.0 && d2 < 0.0) || (d1 < 0.0 && d2 > 0.0)) &&
    ((d3 > 0.0 && d4 < 0.0) || (d3 < 0.0 && d4 > 0.0))) {
    return (false, false)
  }
  // A transformed endpoint can round to either side of its incident segment.
  // Retain the numerical contact envelope to avoid reporting such joins as
  // proper crossings. It is independent of the user's drawing tolerance.
  let scale = a1.x
    .abs()
    .max(a1.y.abs())
    .max(a2.x.abs())
    .max(a2.y.abs())
    .max(b1.x.abs())
    .max(b1.y.abs())
    .max(b2.x.abs())
    .max(b2.y.abs())
  let roundoff = scale * geometry_roundoff
  if dist_to_segment(a1, b1, b2) <= roundoff ||
    dist_to_segment(a2, b1, b2) <= roundoff ||
    dist_to_segment(b1, a1, a2) <= roundoff ||
    dist_to_segment(b2, a1, a2) <= roundoff {
    return (false, true)
  }
  (true, false)
}

///|
/// Scale a finite binary64 by 2^1074, including subnormals.
fn exact_coordinate(x : Double) -> @bigint.BigInt {
  let bits = x.abs().reinterpret_as_int64()
  let exp = (bits >> 52).to_int()
  let fraction = bits & 0xfffffffffffffL
  let m = if exp == 0 { fraction } else { fraction + 0x10000000000000L }
  @bigint.BigInt::from_int64(if x < 0.0 { -m } else { m }).shl((exp - 1).max(0))
}

///|
/// Filter well-separated signs before using an exact integer determinant.
fn strict_side(a : Vec2, b : Vec2, c : Vec2) -> Int32 {
  let u = b.sub(a)
  let v = c.sub(a)
  let l = u.x * v.y
  let r = u.y * v.x
  let det = l - r
  if det.abs() > (l.abs() + r.abs()) * geometry_roundoff && det.abs() > 1.0e-290 {
    return if det > 0.0 { 1 } else { -1 }
  }
  if (a.x == b.x && a.x == c.x) || (a.y == b.y && a.y == c.y) {
    return 0
  }
  let x = exact_coordinate(a.x)
  let y = exact_coordinate(a.y)
  let left = (exact_coordinate(b.x) - x) * (exact_coordinate(c.y) - y)
  let right = (exact_coordinate(b.y) - y) * (exact_coordinate(c.x) - x)
  if left < right {
    -1
  } else if left > right {
    1
  } else {
    0
  }
}

///|
/// 叉积的符号判断点在直线的哪一侧。
fn orient(a : Vec2, b : Vec2, c : Vec2) -> Double {
  strict_side(a, b, c).to_double()
}

///|
/// 两段共线时重叠部分的长度；不共线（或离得太远）返回 0。
///
/// 判定：b 的两个端点到 a 所在直线的垂直距离都在容差内
///（直线段是线性的，端点贴线整段就贴线），
/// 再把两段投影到 a 的方向上取区间交。
fn overlap_length(
  a1 : Vec2,
  a2 : Vec2,
  b1 : Vec2,
  b2 : Vec2,
  tol : Double,
) -> Double {
  let dir = a2.sub(a1)
  let len = dir.length()
  if len <= tol {
    // a 自身就是零长度段——退化几何那条会报它
    return 0.0
  }
  let unit = dir.scale(1.0 / len)
  let normal = unit.perp()
  if b1.sub(a1).dot(normal).abs() > tol || b2.sub(a1).dot(normal).abs() > tol {
    return 0.0
  }
  let t1 = b1.sub(a1).dot(unit)
  let t2 = b2.sub(a1).dot(unit)
  let over = t1.max(t2).min(len) - t1.min(t2).max(0.0)
  if over < 0.0 {
    0.0
  } else {
    over
  }
}

// ── 最小间隙 ────────────────────────────────────────────────────────────
//
// 两条轮廓之间留的料太窄：激光会烧糊、铣刀会崩。对应 stlkit 里的
// 「壁厚」——那边是三维里量的，这边是在平面里量的净距。
//
// 判定上有两个分寸：
//
// - **只比不同实体之间**。一条折线自己相邻的段永远贴在一起
//  （离散之后更是如此），比它们没有意义；同一个实体的远亲段
//  （折回来自已贴近自己）这版不查——那是单条折线自身的形状问题，
//   报出来噪音大过价值。
// - **端点相接的不算**。一条轮廓常常由多条线首尾串成，
//   邻居之间「净距 0」是串接，不是缺陷。

///|
/// 最小间隙检查。`min_gap` 为 0 时不查（见 `CheckOptions`）。
fn check_min_gap(
  layers : Array[(String, Array[CutSeg])],
  opt : CheckOptions,
  findings : Array[Finding],
  work : CheckWork,
) -> Unit {
  if opt.min_gap <= 0.0 {
    return
  }
  for (layer, segs) in layers {
    if segs.length() < 2 {
      continue
    }
    let near : Map[Int64, Bool] = Map([])
    let uncertain : Map[Int64, Bool] = Map([])
    let max_error = segs.fold(
      (value : Double, seg) => value.max(seg.curve_error),
      init=0.0,
    )
    let mut worst = opt.min_gap
    let mut at = Vec2::zero()
    let mut i = 0
    while i < segs.length() {
      let s = segs[i]
      let mut j = i + 1
      while j < segs.length() &&
            segs[j].min_x <= s.max_x + opt.min_gap + s.curve_error + max_error {
        if !work.spend() {
          return
        }
        let t = segs[j]
        let error = s.curve_error + t.curve_error
        let search_gap = opt.min_gap + error
        if s.owner != t.owner &&
          !(t.min_y > s.max_y + search_gap || s.min_y > t.max_y + search_gap) {
          if !joined_open_ends(s, t) {
            let gap = segment_gap(s.a, s.b, t.a, t.b)
            if gap <= search_gap {
              let a = s.owner.min(t.owner).to_int64()
              let b = s.owner.max(t.owner).to_int64()
              let pair = (a << 32) | b
              if gap + error < opt.min_gap {
                near[pair] = true
                uncertain.remove(pair)
                if gap < worst {
                  worst = gap
                  at = s.a
                }
              } else if gap < search_gap && !near.contains(pair) {
                uncertain[pair] = true
              }
            }
          }
        }
        j = j + 1
      }
      i = i + 1
    }
    if uncertain.length() > 0 {
      findings.push({
        check: "检查覆盖",
        severity: Warn,
        message: "图层「\{layer}」有 \{uncertain.length()} 对实体的净距阈值落在曲线离散误差范围内；请缩小离散容差后复核",
      })
    }
    if near.length() > 0 {
      findings.push({
        check: "最小间隙",
        severity: Warn,
        message: "图层「\{layer}」有 \{near.length()} 对实体轮廓距离低于阈值——折线最小距离 \{worst}（(\{at.x}, \{at.y}) 附近）；请结合单位、离散容差与工艺复核",
      })
    }
  }
}

///|
/// Only the first and last vertices of open paths can form a path join.
/// Interior samples and the arbitrary seam of a closed curve are not ends.
fn joined_open_ends(s : CutSeg, t : CutSeg) -> Bool {
  if s.closed || t.closed {
    return false
  }
  let s_last = s.seg == s.count - 1
  let t_last = t.seg == t.count - 1
  (s.seg == 0 && t.seg == 0 && same_point_at_roundoff(s.a, t.a)) ||
  (s.seg == 0 && t_last && same_point_at_roundoff(s.a, t.b)) ||
  (s_last && t.seg == 0 && same_point_at_roundoff(s.b, t.a)) ||
  (s_last && t_last && same_point_at_roundoff(s.b, t.b))
}

///|
/// 两段之间的最小距离。相交（含端点接触）算 0——
/// 四个「端点到对方段」的距离对相交的段是给不出 0 的，得先判相交。
fn segment_gap(a1 : Vec2, a2 : Vec2, b1 : Vec2, b2 : Vec2) -> Double {
  if segments_intersect(a1, a2, b1, b2) {
    return 0.0
  }
  let d1 = dist_to_segment(a1, b1, b2)
  let d2 = dist_to_segment(a2, b1, b2)
  let d3 = dist_to_segment(b1, a1, a2)
  let d4 = dist_to_segment(b2, a1, a2)
  d1.min(d2).min(d3).min(d4)
}

///|
/// 两条线段是否相交（含端点接触、含共线重叠）——标准的方向判定。
fn segments_intersect(a1 : Vec2, a2 : Vec2, b1 : Vec2, b2 : Vec2) -> Bool {
  let d1 = orient(b1, b2, a1)
  let d2 = orient(b1, b2, a2)
  let d3 = orient(a1, a2, b1)
  let d4 = orient(a1, a2, b2)
  if ((d1 > 0.0 && d2 < 0.0) || (d1 < 0.0 && d2 > 0.0)) &&
    ((d3 > 0.0 && d4 < 0.0) || (d3 < 0.0 && d4 > 0.0)) {
    return true
  }
  // 共线情形：某个端点在另一条段上
  if d1 == 0.0 && on_segment(b1, b2, a1) {
    return true
  }
  if d2 == 0.0 && on_segment(b1, b2, a2) {
    return true
  }
  if d3 == 0.0 && on_segment(a1, a2, b1) {
    return true
  }
  if d4 == 0.0 && on_segment(a1, a2, b2) {
    return true
  }
  false
}

///|
/// 已知 p 在直线 ab 上，判断它在不在**线段** ab 的范围内（包围盒判定）。
fn on_segment(a : Vec2, b : Vec2, p : Vec2) -> Bool {
  p.x >= a.x.min(b.x) &&
  p.x <= a.x.max(b.x) &&
  p.y >= a.y.min(b.y) &&
  p.y <= a.y.max(b.y)
}

///|
/// 是否按本工具约定跳过该图层。图层表中没有的图层继续参与检查。
/// 不据此判断下游软件或机床是否处理该图层。
fn is_uncut_layer(tables : Tables?, name : String) -> Bool {
  match tables {
    Some(t) =>
      match t.layer(name) {
        Some(l) => !l.is_enabled_for_checks()
        None => false
      }
    None => false
  }
}

///|
/// 往 (名字, 计数) 表里加一。
fn bump(counts : Array[(String, Int32)], key : String) -> Unit {
  let mut i = 0
  while i < counts.length() {
    if counts[i].0 == key {
      counts[i] = (key, counts[i].1 + 1)
      return
    }
    i = i + 1
  }
  counts.push((key, 1))
}

///|
/// 发现的位置前缀：「图层「轮廓」句柄 2D 」（带尾空格，后面接「的…」）。
/// 没句柄就不提句柄。
fn where_of(p : Placed) -> String {
  let h = p.entity.handle()
  if h == "" {
    "图层「\{p.layer}」"
  } else {
    "图层「\{p.layer}」句柄 \{h} "
  }
}
