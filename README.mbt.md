# dxfkit：接口与实现边界

**MoonBit ASCII DXF R12 记录读取与二维轮廓辅助检查库**。本文对应未发布候选模块版本 0.3.6。安装、CLI 和版本对应关系见[README](README.md)，扩展检查见[候选验证](docs/acceptance-0.3.6.md)。

## 模型与纸空间

开发分支的检查和联合分析默认在展开前选择模型空间。用 `Drawing::space_counts()` 查看模型、纸空间及不明确的记录数量，用 `Drawing::to_space_svg(tol, PaperSpace(layout))` 单独预览一个纸空间。普通展开仍可用于访问整份图纸。严格结果可调用 `Report::passes_strict()`。

## R12 读取和 WCS

`Report::status()` 区分完成、完成且有发现、检查不完整和参数错误。`Finding::diagnostic()` 提供稳定类别、级别和消息，`InputOrExpansion` 汇总既有输入和展开警告。

`ReadDocument::read_status()` 报告无扫描结果、带警告或读取完成。`ReadDocument::diagnostics()` 将扫描警告和其余读取/结构/配置警告按阶段归类，避免常规路径重复报告扫描警告。

`Drawing::check_with_tolerances({ curve, plane, comparison }, min_gap)` 分开指定离散、WCS 平面及几何比较容差。`Drawing::check_with_budgets()` 同时接收展开和候选预算。`Drawing::svg_with_limit(tol, max_bytes)` 超限返回 `SvgByteLimit`，默认限额为 32 MiB UTF-8。

`ReadDocument::audit_r12_fields()` 对部分常用实体、已声明表项和本地 XDATA 句柄返回原始记录下标、组码和问题类别。`complete` 表示声明范围内的审计执行完毕，审计结果见 `findings`。`read_document_with_legacy_decoder` 和 `TagStream::with_legacy_decoder` 接收可信同步回调，为未内置的旧代码页提供字符串解码。回调返回 `None` 后扫描器会保留降级文本并告警。

`ReadDocument::r12_semantics()` 为 AC1009 返回空间折线和网格拓扑、SHAPE 参数、MVIEW、标注块和局部属性关联。`entries` 和 `findings` 均可回查 `records`，而 `complete` 表示本次遍历有没有受读取诊断或诊断预算影响。块内坐标在其所属空间中表示，需要图纸中的块变换时继续使用 `expand_world()`。详见[实体与关联矩阵](docs/r12-profile.md)。

- `FittedMesh` 分开给出控制框和已存 WCS 样点。`quad(m,n)` 返回样点格四角，按闭合方向接缝。只有控制框的输入仍可读取，曲面采样为空。
- `r12_cell_attributes(insert_record, row, column)` 按零起始行列查询一个单元。已存 ATTRIB 的位置只加网格偏移，常量 ATTDEF 使用含块基点的完整实例变换。结果附记录下标、锚点、对齐点与文字基向量，坐标位于该 INSERT 所在空间。
- `r12_dimension_picture(record_index, tol)` 返回保存的标注图块、DIMSTYLE 记录关联、ACAD/DSTYLE 覆盖及已放置的图元。支持组 12 偏移和图块里的嵌套箭头，不参与二维轮廓检查。相关案例见[独立消费验证](examples/r12-semantics/README.md)。
- `R12FittedMesh::refit(m,n)` 按明确的结点和闭合约定生成 WCS 样点，返回可继续调用 `quad()` 的网格，原样点保持可用。
- `r12_layout_attribute(cell, shape)` 接收经调用方字体整形的单行字形路径。库处理居中、基线与垂直对齐、Fit/Aligned、倾斜、镜像及所在空间的仿射变换。字体文件名只随 STYLE 传给回调。
- `r12_recompute_dimension(record, tol, definition=edited)` 由当前定义点重算量值、十进制标签和基本线/弧。距离单位沿用原图，角度量值为弧度，显示标签使用度。返回结果可供应用更新自己的标注图层。
- `load_r12_truetype(bytes)` 和 `load_r12_shx(bytes)` 将调用方提供的字体字节转成可供 `r12_layout_attribute()` 使用的字形路径。支持 Unicode cmap 4/12、TrueType 二次轮廓和 XY 或实际轮廓点附件，以及 SHX shapes 1.0/1.1、Unicode SHX 和受限横排／竖排 BIGFONT。`bigfont_run()` 和 `bigfont_vertical_run()` 接收调用方的双字节映射，竖排轨迹可传给 `r12_layout_vertical_attribute()`。`r12_positioned_fonts()` 按视觉顺序组合同一段落中的字体回退。库不会打开图纸中的字体路径。
- 编辑器保存 `R12DimensionBinding` 后，可用 `r12_refresh_bound_dimension()` 从最新文档按句柄更新定义点。支持顶层线段、圆、圆弧和点的指定特征，缺失和歧义会返回错误。`r12_render_dimension()` 可生成尺寸线、延伸线、箭头或短划及文字参数，`custom_arrows` 返回本地箭头图块的 WCS 图元。直线标注可传测量后的文字宽度以获得短跨距布局。重算支持线性尺寸的十进制容差、极限值和替代单位。`R12DimensionUpdate::layout_text()` 按调用方测量结果返回堆叠文本位置与尺寸。`r12_avoid_dimension_labels()` 在 WCS XY 内避开整图的已提供障碍，返回本轮可用的位置或保留原位置并注明原因。
- `R12FittedMesh::compare_refit()` 对文件保存的 WCS 样点逐索引输出误差及超差计数。它需要同一文件的控制框和采样网格。

当前0.3.6候选默认启用`ReadLimits::default()`；可用`scan_tags_with_limits`、`read_document_with_limits`或`TagStream::with_limits`指定读取预算。超限保留部分扫描结果及明确警告，不可当完整文件；流式调用者见`is_limited()`应停止喂入。

结构诊断现由`build_drawing`统一附到`Drawing.warnings`，因此`check`、`check_with_limits`与`analyze`均会报告。`Drawing::check_with_budget(opt, GeometryBudget)`给拓扑/相交/净距设置共享候选访问预算；展开预算独立，`CheckOptions`旧字段保持兼容。`Record::try_double/try_int`以`Ok(None)`表示缺失、`Err`表示类型错误；`require_*`也拒绝缺失，宽松`get_*`/`as_*`仅供旧调用方兼容。`try_int`接收I16/I32，不静默截断浮点/64位值。

新业务使用`Entity::flatten_checked`取得错误原因；`Geometry::flatten_checked`为无实体坐标语义的局部入口。旧`flatten`和`spline_points`的回退结果不应用作完整检查证据。文字标签的字高为面积尺度近似，旋转/镜像/剪切、宽高和字形未忠实渲染；AC1009 的阵列属性位置可由独立的读取 API 查询，文字标签仍为简化预览。XY数值域、各阶段预算及共用容差边界见[SECURITY](SECURITY.md)。

单条多段线/样条内部或段分组达到诊断预算时会停止派生解析，并明确报告不完整；原始source/records仍保留其对应视图，不把恢复出的几何当完整验证。详细资源和模型边界见[维护记录](docs/maintenance-20261116.md)、[兼容性](docs/compatibility.md)及[模型验证层次](docs/testing.md)。

```moonbit nocheck
///|
test "R12 document and WCS API" {
  let doc = @dxfkit.read_document(
    b"0\nSECTION\n2\nHEADER\n9\n$ACADVER\n1\nAC1009\n0\nENDSEC\n0\nSECTION\n2\nENTITIES\n0\nPOINT\n10\n2\n20\n3\n30\n4\n0\nENDSEC\n0\nEOF\n",
  )
  assert_true(doc.profile is @dxfkit.R12)
  assert_eq(doc.read_warnings.length(), 0)
  let world = doc.drawing.expand_world(0.01)
  match world.placed[0].flat {
    @dxfkit.Dot3(at~) => assert_eq(at.z, 4.0)
    _ => fail("expected WCS point")
  }
}
```

`ReadDocument.source` 保留完整源字节；`records` 保留扫描器输出中的控制记录、组码顺序、重复字段、未知类型及 XDATA。`read_warnings` 诊断读取/结构和版本范围，不把几何未实现混入读取状态。`ConformanceProfile::R12` 表示按 `$ACADVER=AC1009` 选择配置，不是全部必填字段、编码与语义均符合标准的证明。

`Ocs::from_extrusion()` 检查并归一化方向；`to_wcs()` 保留标高。`Drawing::expand_world()` / `expand_world_with_limits()` 返回 WCS XYZ 和 `InsertInstance` 路径（外到内，行列从 0 开始），阵列间距随旋转、不随块缩放。LINE、POINT、3DFACE 已是 WCS，不再按其挤出方向旋转坐标。详见[R12 矩阵](docs/r12-profile.md)。

当前 `Drawing::expand()` 和 `Entity::flatten_checked()` 只把转换后落在 WCS Z=0（容差内）的轮廓交给 XY 检查；其他平面保留世界坐标并拒绝二维结论。`Geometry::flatten_checked()` 仍是没有实体 OCS/来源身份的局部几何接口，调用方不得把它当作 WCS 转换入口。

## 安装与兼容版本

已发布的 0.3.5 修复大坐标下的斜线交叉漏检；0.3.6 候选进一步强化数值边界并迁移 RC3。保留 0.3.4 引入的 Drawing::check_extended，并保留之前版本的闭环净距修复。安装命令如下。

```sh
moon add mik1e80/dxfkit@0.3.5
```

包导入名为 `mik1e80/dxfkit`；独立使用不依赖网页或本库源码工作区。注册表消费验证命令为 `node scripts/verify-consumer.cjs --registry --r12`，同时断言版本、注册表来源与 R12 接口行为。

既有 0.1.1 提供七类核心轮廓实体、受限二维 SOLID/TRACE 边界和普通 INSERT。0.2.0 新增的 R12 读取、OCS/WCS 与阵列展开使用上文的接口。0.2.1 修复 BricsCAD V20 原生拟合网格的顶点角色读取，验证见[原件与 56 点对照](examples/r12-semantics/legacy-cad/README.md)；逐字段输入、输出、限制与案例见[交付范围](docs/delivery-scope.md)，追加行为见[补充几何审查](docs/review-cases.md)。

## 为什么选择这个范围

DXF 图纸交换与脚本处理是已有需求，Python ezdxf 是成熟参照。dxfkit 的交付目标是可复用的 MoonBit 读取与几何接口，附带可验证的检查示例。它不保证图纸可加工，也不以“生态唯一”或功能数量作为正确性的证据。

## 读取与数据模型

```moonbit nocheck
let scan = @dxfkit.scan_tags(bytes)
let drawing = @dxfkit.build_drawing(scan)
let entities = drawing.entities()
let report = drawing.check({ tol: 0.05, min_gap: 0.5 })
println(report.to_text())
let svg = drawing.to_svg(0.05)
```

`TagScan` 返回 tag、诊断与编码；`Drawing` 保存段、记录、子类与警告。`Entities` 保存已解码实体及未解码记录。未知实体不自动丢弃，但本项目不提供写回或字节级无损往返承诺。

支持不同时期 ASCII DXF 的组码和子类写法。47 个回归文件包含 AC1006、AC1009 到 AC1032 的示例，这不表示支持这些版本的全部实体与语义。

数值异常保留文本并警告。整数使用整数解析，64 位值不经 Double 舍入。0.3.6候选内置 UTF-8、CP1252 和 ANSI_936 双字节解码。TagStream 从 1 KiB 开始按需扩大探测窗口，到 64 KiB 仍无法确定编码时发出警告。缺少声明且字符串中有非 ASCII 字节时也会提示 CP1252 回退。`decide_encoding` 只返回编码，不返回诊断。

## 几何与离散

`bounds()` 是原始解码数据的几何包围估计，不代表通过 checked 合法性验证；非法 ELLIPSE 仍可能得到包围估计。可靠几何处理须先使用 `flatten_checked()`，本轮不新增 bounds_checked API。

当前 main 要求显式 SPLINE 次数（71），缺失不再默认三次；明确拒绝 Closed/Periodic 标志，以及非空但不等于控制点数的权重数组；无权重才按全 1。ELLIPSE 轴比接收 `(0,1]`。多段线非零宽度/厚度保留中心线并报告不完整；缺 ENDBLK 按下一块或段末恢复且警告。完整修订见[本轮记录](docs/advisor-review-20261022.md)。

核心轮廓为 LINE、CIRCLE、ARC、ELLIPSE、LWPOLYLINE、普通二维 POLYLINE、受限 SPLINE。POINT 和文字用于位置或简化预览；SOLID/TRACE 在下述受限范围内支持二维边界；HATCH、DIMENSION、3DFACE 等保留已有字段，不能据此认为它们的轮廓已参与检查。

ELLIPSE 的 11/21/31 是相对圆心长轴向量。普通 POLYLINE 不接受拟合、空间和网格语义；损坏顶点保留记录并拒绝整条轮廓，避免拼接出新形状。裸 `Geometry::Face` 不携带 SOLID/TRACE/3DFACE 身份，调用其 `flatten()` / `flatten_checked()` 返回 Empty。SOLID/TRACE 应使用 `Entity::flatten_checked(tol)`，当前 main 会转换 OCS，仅将零厚度且转换后在 WCS Z=0 检查平面的边界交给二维检查；3DFACE 仍报告二维未覆盖。

- `Geometry::flatten_checked(tol)` 返回 `Result[Flat, String]`，是曲线的 checked 入口；整图展开使用保留身份的 Entity::flatten_checked。
- `spline_points_checked(degree, knots, control_points, weights, tol)` 支持连续、正权重 NURBS 的 XY 离散。
- `arc_from_bulge()` 用逆时针形式描述点集；多段线连接时根据 bulge 符号选择遍历方向，并保留精确原始端点。
- `Drawing::expand(tol)` 展开嵌套 INSERT，复合仿射变换并处理图层0继承；累计最大拉伸上界用于调整局部容差。
- `Drawing::declared_unit_label()` 只显示单位声明，不转换坐标或阈值。

样条通过 Boehm 节点插入分解为有理 Bézier 段，使用齐次 de Casteljau 细分。正权重下，曲线位于投影控制点的凸包中；用控制点到线段的距离判定细分，避免中点恰好落在弦上时漏掉曲线。椭圆由每段不超过90°的有理二次 Bézier 表示，复用同一离散过程。

资源边界：样条次数不超过32，输入控制点不超过4096；递归深度16，输出最多65536点。圆弧最多4096段。checked入口达到上限且不能满足容差时返回错误，而不是宣称已满足目标。Double 运算仍有舍入误差；这些限制不构成任意数值尺度的严格精确算术保证。

旧 `flatten()`、`spline_points()` 和 `ellipse_points()` 为兼容保留占位 / 空结果回退，调用方如需判断完整性应使用 checked 入口。

## 检查的实际语义

`Drawing::check(CheckOptions)` 返回 `Report`，每条 `Finding` 有检查项、严重程度和文字说明。

`Report::has_incomplete_checks()` 统一判断解析恢复、覆盖限制、文字未转轮廓或非法检查参数。报告结论明确标为“检查不完整”，即使同一文件中存在正常轮廓也保留这些原因；CLI `--strict` 因此失败。具体混合输入和自动断言见[完整性约定](docs/check-completeness.md)。普通的开放轮廓几何告警不自动等于检查覆盖缺失。

| 检查 | 实际覆盖 |
| --- | --- |
| 退化几何 | 非正圆半径、空或单点轮廓、零长度线段 |
| 闭合 | 同图层开放实体的端点串链与缝隙；不等于完整拓扑证明 |
| 自相交 | 同一实体内非相邻折线段的真交叉 |
| 轮廓交叉 | 同图层不同实体的折线段内部真交叉，端点闭合容差不豁免可分辨的真交叉 |
| 重复路径 | 同图层线段的共线重叠，排除同实体相邻段 |
| 最小净距 | 同图层不同实体的线段距离。仅两条开放路径实际共用的首尾端点可豁免，闭环接缝和内部采样点均参与检查 |
| 检查覆盖 | 未重建语义、无可检查轮廓、不适用的 WCS 平面、预算截断、解析与离散诊断 |
| 文字与图层 | 未转换的文字、图层引用和关闭 / 冻结状态提示 |

当前开发版将端点闭合容差与真交叉区分：两个不同端点即使在 tol 内，只要折线段内部发生可分辨交叉仍报告警告；轴平行垂直线段以严格区间比较处理可表示的内部交叉；非轴平行的候选交叉若落入数值舍入范围则报告检查覆盖不完整，不冒充真实交叉或接触。曲线仍是离散近似，不承诺精确曲线交点与所有相切情况。

净距不是材料最窄厚度。它不覆盖单实体窄颈、跨图层关系，也不能代替刀具半径补偿或热 / 力学分析。曲线先离散后比较，阈值附近的结论需考虑两侧离散误差。

关闭 / 冻结图层在部分几何检查中跳过，是本工具的筛选约定，不代表 CAM 一定按同样方式处理图层。

参数要求 `tol > 0`、`min_gap >= 0` 且有限。`min_gap = 0` 不检查净距。单位沿用图纸坐标，HEADER声明仅供使用者确认。

## 流式入口

`TagStream::new()` / `feed(Bytes)` / `finish()` 共用 ASCII 扫描状态机。跨块保留编码探测前缀、未完成行及组码状态。扫描警告会积累；不同调用方保留的输出也影响总内存。

CLI `stats` 分块读文件、统计 tag、段、版本、编码，不保存全量 tag 或实体。`scan_tags()` 则会保留所有 tag；`check` / `svg` 使用全量图纸，不能作为低内存几何检查入口。

## 使用与验证

`Layer::is_enabled_for_checks()` 只表示本工具默认筛选规则，旧 `is_machinable()` 文档弃用，保留为同义兼容接口，不判断能否加工；新代码使用前者，本版不添加会让旧调用在 `--deny-warn` 下失败的编译器弃用属性。`Drawing::expand_with_limits(tol, ExpandLimits)` 和 `check_with_limits` 支持图纸预算；默认展开上限为 10000 条放置记录、200000 点、100000 次访问，截断会标为不完整。`Drawing::analyze(options)` 使用同一 Expansion 生成 Report/SVG/单位；网页新增 `analyze` JSON 入口，旧 check/svg/svg_error 继续兼容。

完整公开签名见自动生成的 [pkg.generated.mbti](pkg.generated.mbti)；发布前运行 `node scripts/verify-maintenance.cjs`，核对格式及快照是否漂移。[公开 API 审阅](docs/public-api-review.md)说明兼容接口和 checked/unchecked 边界。

- 核心库仅依赖 MoonBit core；CLI / conformance 使用 `moonbitlang/x` 和 `moonbitlang/async` 的文件接口。
- 库支持 wasm / wasm-gc / JS / native；文件工具支持 wasm / native。
- CLI `--strict` 将警告也作为失败，便于批处理门禁；普通模式的0退出码不代表检查完全或可加工。
- 网页使用同一库编译产物，部署前重新构建并执行回归。
- SVG 数值使用 Double 往返表示，可含科学计数法；调用方不要依赖固定四位小数。
- `examples/library` 是同模块调用包；[`examples/consumer`](examples/consumer/README.md) 是独立模块工程，用公开 API 读取文件、提取实体、checked 离散和检查，已在仓库外以 Wasm、Native 验证。

验证命令见 [README.md](README.md#验证与开发)。几何正确性以明确反例、解析几何和独立de Boor密集采样验证；第三方文件读取成功、测试数量或汇总点数不能单独证明正确性。

逐实体坐标/尺寸/包围盒/误差和检查器正反例见[验收矩阵](docs/test-accuracy.md)。故障注入只作用于临时副本，验证列明的语义故障能被测试检出，不以“能够编译运行”替代判定正确。

外部语料另按文件记录[读取、实体字段解码和几何验证证据](docs/corpus-validation.md)。现有 47 张文件均没有逐图纸独立几何真值；产生点列或能执行检查仍只记为已运行不变量回归。

## SOLID / TRACE 的实体入口

`Entity::flatten_checked(tol)` 保留实体身份。SOLID/TRACE 的局部角点同 Z、零厚度时按 0→1→3→2 生成边界，再转换 OCS 并判断检查平面；标准三角形只输出一次重复的第三/第四点。原始 `Face.corners` 保持文件顺序，3DFACE 不统一重排。

此前这些类型仅保留元数据的边界已调整，详见[历史追加审查](docs/review-cases.md)和[当前 R12 迁移说明](docs/r12-profile.md)。裸 `Geometry::Face` 没有实体身份，其 flatten / checked 仍返回 Empty。非默认 OCS 本身不再是拒绝原因；转换后不适用 XY 检查平面或不支持的厚度仍报告不完整。省略第四角点的恢复会报告不完整，部分第四坐标拒绝。

## 暂未实现

二进制DXF、文件写回、通用编辑、全部R12必填字段和引用约束验证、完整HATCH边界、完整 CAD 标注样式、从 R12 文件恢复未保存的实体关联、厂商专用竖排 BIGFONT 指令、自动断行和全局最优布局、CFF 和字体指令执行、通用三维几何检查、刀路生成和参数化草图约束求解。OCS/WCS 与 INSERT 行列几何已实现，不再列作全未支持；受限实体和适用平面见矩阵。

## 来源

样条格式参考 [Autodesk SPLINE 文档](https://help.autodesk.com/cloudhelp/2026/ENU/AutoCAD-DXF/files/GUID-E1F884F8-AA90-4864-A215-3182D47A9C74.htm)；能力与公式参考 [ezdxf](https://ezdxf.readthedocs.io/en/stable/)；标准样条算法为节点插入、de Casteljau及de Boor。第三方版权、完整许可及已记录的参考关系见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。


INSERT 非默认 OCS 现进入三维变换链。倾斜几何保留在 `expand_world`，二维入口依据转换后的平面诊断，禁止静默丢掉 Z。二维检查对关联属性保留覆盖提示。AC1009 单元内属性位置可另用 `r12_cell_attributes()` 查询。
