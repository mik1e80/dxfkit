# dxfkit 0.3.6：发布与验收证据

本文件记录 0.3.6 实际发布及门禁，不宣称具有完整 R12 符合性。0.3.5 保留原标签与原始证据。版本号不能替代 Git SHA、注册表压缩包摘要或站点部署来源。

## 新增数值边界

两个 10×10 AC1009 闭合正方形分别从 `(a,a)` 与 `(a+9.999,a+9.999)` 开始。在 `a=1e12` 时输入表示仍保留正重叠（0.0009765625）。旧版的绝对坐标舍入包络掩盖交叉。轴平行垂直边用严格端点范围比较，不以绘图容差忽略真实内部交叉。测试同时覆盖原点、正负平移、接点、错开和实体顺序。一般方向的符号使用浮点过滤及精确 BigInt 行列式回退；符号符合内部交叉但落入浮点接触包络时标记检查覆盖不完整；这是一项保守判定，不承诺精确数学曲线的全部交点。

## 可复现的验收顺序

1. 在干净候选 SHA 下，核对 `moon version --all` 与 `reproduction.json`，使用固定依赖。RC3 直接使用固定版本化 SDK/Core 归档，按[安装门禁](../.github/actions/install-moonbit/action.yml)核对摘要后方可解包执行；不匹配即停止安装，不自动更新摘要。
2. 运行 `node scripts/verify-reproduction.cjs --fresh`，检查真实机器记录 `passed=true`、`full_suite_run=true`、`source_dirty=false` 和同提交 SHA；在 GitHub 手动选择完整验收及跨平台完整检查。候选跟踪的浏览器 JS 必须与从固定编译器实际重建的产物一致，CI 会拒绝未更新的跟踪产物。
3. 按[发布流程](release-process.md)核对打包清单、LICENSE、第三方声明与依赖许可证，在独立工程从实际候选包验证。同一提交版本及来源核实后再部署；新标签不覆盖旧标签。
4. 只有正式发布后再修改已发布版本标记与安装指令；独立验证注册表包与站点 source_commit。47 份外部语料的完整整图独立真值仍是 0/47，局部独立对照不能替代完整验证。

## xclip 的跨平台数值证据

既有 RC3 候选曾在 Windows Native 观察 4 对舍入范围内候选，而 Windows Wasm、Linux 和 macOS 的历史重放为 6 对。非轴对齐旋转后，已表示的二进制端点可能相差一个 ULP；不将固定 6 强加给不同实际输入，不按操作系统放宽门禁。新增 `conformance/xclip_oracle.mbt`，从公共 `expand_model` 获得当前执行端点，独立穷举同层候选对，以精确 dyadic 整数行列式与平方距离（非生产 sweep、非浮点方向筛选）核对报告中确认交叉和数值不确定数；45 对明确交叉、0 自交、是否有不确定及全部报告告警级别仍严格断言。用 `moon run conformance --target native -- --xclip-oracle` 或 Wasm 查询每对索引和四端点二进制位。Linux 本地两后端复算 232 段、45 明确、6 不确定，六组端点位完全相同；另重放六组固定二进制端点并核对独立有理数计算得到的一 ULP 反例；新增故意删除数值覆盖警告的负对照。正式发布源码的 Windows Native 独立复算为 232 段、45 明确、4 不确定、0 自交；相同提交的 Windows、Linux、macOS 完整 CI 均成功。该验证不证明变换或整图的外部几何真值，不改变裁剪及外参范围。

历史一页 PDF 换用有授权的 Noto Sans CJK SC 字体子集并携带 OFL-1.1，历史 0.2.1 证据身份维持不变。

## 浏览器编译产物确定性

Windows RC3 全套测试曾全部通过，但构建产物文本比较发现 29 行的浮点**字面量拼写**不同，例如 `1e+012` 与 `1e+12`、`6.2831853071795862` 与 `6.28318530717958623`；逐值比较得到相同 binary64，未发现非数字差异。当前构建保留真实编译器输出，并使用固定 MIT Acorn 8.19.0 解析，仅将有限十进制 Number token 规范为同一 JS round-trip 拼写；再次解析，逐 token 校验八字节 IEEE-754 值和全部非数字字节（含注释、字符串、正则、模板原文、标识符、运算符、空白均严格保留）。变异测试确认改变数值实值、字符串、注释、空白、正负运算符无法被消除；保留 BigInt/进制字面量，处理成员访问与负零。跟踪 bundle 的字节比对和实际浏览器 smoke 均保留，原始/规范化 SHA-256 写入 release.json；生成的文件仍来自本次编译，不复制旧产物。Acorn 仅开发期使用，其未修改发布文件、MIT 和原始哈希见第三方声明。

已将失败日志的 29 行实际 Windows 差异逐位置重放到同一原始 Linux bundle：两次原始字节 SHA-256 分别为 Linux `60b3ce8687c159f63efbf6e00aedd39c886511e4584f897f4d87267f40a4a745`、Windows 日志重放 `b1f31bfa4868d1da67f8cef2a3f24373063bd4d7c4f5e1aa284cf175e89f5dda`；对 120608 个 token 核验后规范化输出都为 `7580c28e30eefdf9f3a4c3a75c569eebf29d536faee4244ec3f23b4da4d50c5c`，再次规范不变。当时 Windows 哈希是根据完整差异日志重放；随后正式发布源码在 Windows 实机 RC3/Node 24.22.1 重建得到相同原始与规范化摘要，35 个十进制 token 改写、120608 个 token 核验；跟踪 bundle 字节比对、Browser/Worker smoke 及独立 25 LINE/50 XY 端点对照通过。Linux 原始构建中有 39 个十进制 token 改写。

## 正式发布身份与复核

- 发布源码：[GitHub f25aa58c186320a4eefd188e6d1b26c7a7d3bff7](https://github.com/mik1e80/dxfkit/tree/f25aa58c186320a4eefd188e6d1b26c7a7d3bff7)，Git tree `a997eb8aee79a71996e35c7636b2f03900445c04`。完整 [Windows / Linux / macOS CI](https://github.com/mik1e80/dxfkit/actions/runs/52979417111) 全部成功；[定向检查](https://github.com/mik1e80/dxfkit/actions/runs/52979417193) 与[维护检查](https://github.com/mik1e80/dxfkit/actions/runs/52979417184) 成功。Native/Wasm 各 431/431、JS/Wasm-GC 各 414/414，外部语料 14/14 回归，16/16 变异检测。完整独立整图几何真值仍为 0/47。
- 注册表：[Mooncakes 0.3.6](https://mooncakes.io/docs/mik1e80/dxfkit%400.3.6)；`moon view mik1e80/dxfkit@0.3.6 --json` 返回最新版本 0.3.6、未撤回，创建时间 2026-12-31 14:17:08 UTC。公开归档 SHA-256 `b3f8c625285a14378c9eb5e01e7d30cdb8a350c056bd43e65d744ea4999aa7b2`；从 [注册表下载](https://download.mooncakes.io/user/mik1e80/dxfkit/0.3.6.zip) 独立复核摘要相同，578/578 文件内容与发布源码 Git blob 逐一一致。
- 注册表索引执行 `moon update` 后，在临时独立工程无 moon.work、无本地库副本分别执行 `node scripts/verify-consumer.cjs --registry --r12 --target native` 与 `--target wasm`，两目标均为 9/9，实际解析模块 mik1e80/dxfkit 0.3.6，来源 registry。涵盖 R12/OCS 阵列、BricsCAD 原件、布局和严格失败路径。发布前候选包的独立消费证据与本次实际注册表复核分别记录。
- 本记录是在发布后补充；归档中的 README/验收文件保留当时发布前的文字。后续说明提交不会改写或重新上传已发布的 0.3.6。未建立 v0.3.6 GitHub 标签或 GitHub 二进制发布，固定 Git 源码身份使用完整 SHA；Pages 仍以其实际部署记录的 source_commit 为准，不把源码或包发布当作站点已更新。
