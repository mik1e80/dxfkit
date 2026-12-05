# 十二月验收场景矩阵

以下是 40 个场景的断言入口。专项测试与已有相关回归共用固定的 MoonBit 1.0 RC1。每项关注可观察的结果、归属或几何量。采用完整 CI 的实际结果判断指定提交是否通过。

## A. 实体与布局归属

| 编号 | 场景与预期 | 证据 |
| --- | --- | --- |
| A01 | 模型空间闭合矩形严格通过 | [正常矩形及端点](../../space_wbtest.mbt) |
| A02 | 三条模型线保留开口 | [检查入口](../../space_wbtest.mbt) |
| A03 | 同层纸空间线不能填上模型开口 | [修复前后对照](baseline.md) |
| A04 | 纸空间闭合、模型空间为空时严格失败 | [纸空间独占](../../space_wbtest.mbt) |
| A05 | 模型与纸空间完全重合，检查结果保持一致 | [空间不变量](../../space_wbtest.mbt) |
| A06 | 纸空间交叉不产生模型交叉告警 | [空间不变量](../../space_wbtest.mbt) |
| A07 | 纸空间近邻不触发模型净距告警 | [空间不变量](../../space_wbtest.mbt) |
| A08 | 实体缺失组码 67 或显式为 0 时可正确进入模型空间 | [正常及重叠案例](../../space_wbtest.mbt) |
| A09 | 67 非法或归属冲突时排除并诊断 | [错误字段](../../space_wbtest.mbt) |
| A10 | 活动和非活动纸空间布局分别预览 | [布局原件及独立对照](../../examples/space-validation/README.md) |

## B. 块、阵列与坐标

| 编号 | 场景与预期 | 证据 |
| --- | --- | --- |
| B01 | 模型 INSERT 展开到期望位置 | [基点与平移](../../expand_wbtest.mbt) |
| B02 | 纸空间 INSERT 不进入模型检查 | [纸空间块](../../space_wbtest.mbt) |
| B03 | 2×2 INSERT 展开四个单元、16 条模型边 | [阵列及端点](../../examples/space-validation/README.md) |
| B04 | 纸空间阵列不消耗模型展开预算 | [大阵列](../../space_wbtest.mbt) |
| B05 | 嵌套块继承 INSERT 的空间与实例上下文 | [嵌套共享块](../../space_wbtest.mbt) |
| B06 | 模型和纸空间共享块，实例独立 | [每布局 WCS 线段对照](../../examples/space-validation/README.md) |
| B07 | 非默认 OCS 与阵列组合的 XY 端点正确 | [2×2 导出模型](../../examples/space-validation/README.md) |
| B08 | 负缩放、旋转、非默认 OCS 与嵌套组合的 WCS 端点正确 | [空间测试](../../space_wbtest.mbt)、[嵌套变换](../../expand_wbtest.mbt) |
| B09 | 布局块被普通 INSERT 引用时拒绝展开 | [布局块反例](../../space_wbtest.mbt) |
| B10 | INSERT 和 ATTRIB 的空间冲突导致严格失败 | [属性归属](../../space_wbtest.mbt) |

## C. 几何可靠性

| 编号 | 场景与预期 | 证据 |
| --- | --- | --- |
| C01 | 四条模型 LINE 组成正常闭环 | [矩形控制组](../../space_wbtest.mbt) |
| C02 | 四条 LINE 组成蝴蝶形，报告跨实体交叉 | [蝴蝶形](../../space_wbtest.mbt) |
| C03 | 一条 POLYLINE 的自交可检出 | [单实体蝴蝶形](../../checker_accuracy_wbtest.mbt) |
| C04 | 相邻边反向折返触发重叠告警 | [折返输入](../../space_wbtest.mbt) |
| C05 | 普通共享端点接触不误判为穿越或重叠 | [端点及长度](../../checker_accuracy_wbtest.mbt) |
| C06 | T 型端点连接报告分叉 | [T 型测试](../../space_wbtest.mbt) |
| C07 | 容差传递形成多重连接时失败 | [端点歧义](../../space_wbtest.mbt) |
| C08 | 两圆净距明显不足时告警 | [曲线阈值下方](../../space_wbtest.mbt) |
| C09 | 净距阈值落入离散误差区间时诊断为不完整 | [曲线阈值边界](../../space_wbtest.mbt) |
| C10 | 只有关闭或冻结层时严格失败 | [空有效轮廓](../../space_wbtest.mbt) |

## D. 限额与异常输入

| 编号 | 场景与预期 | 证据 |
| --- | --- | --- |
| D01 | 65 MiB 输入在分配图纸前拒绝 | [CLI 大文件用例](../../cli/smoke.cjs) |
| D02 | 超长分片行有上限和诊断 | [读入预算](../../security_wbtest.mbt) |
| D03 | 多空间记录诊断有上限，读取记录总量受限 | [归属诊断上限](../../space_wbtest.mbt)、[读取限额](../../security_wbtest.mbt) |
| D04 | 超大纸空间阵列不触发模型展开 | [阵列预算](../../space_wbtest.mbt) |
| D05 | 循环 BLOCK 引用截断并诊断 | [循环展开](../../expand_wbtest.mbt) |
| D06 | NaN、正负无穷坐标不能产生可通过的轮廓 | [非有限坐标](../../space_wbtest.mbt) |
| D07 | 极端有限尺度拒绝完整结论 | [浮点边界与预览](../../security_wbtest.mbt) |
| D08 | 冲突的重复 67 不猜测归属 | [重复字段](../../space_wbtest.mbt) |
| D09 | 破损 POLYLINE 或 ATTRIB 序列有结构诊断 | [R12 序列证据](../../r12_structure_test.mbt) |
| D10 | 几何候选对超预算时严格失败 | [候选预算](../../space_wbtest.mbt) |

所有行均限定在所列断言。
