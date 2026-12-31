# 第三方内容声明

## 曲线与几何算法

`spline.mbt` 使用 Boehm 节点插入和 de Casteljau 细分，参见 Piegl 与 Tiller 的 [The NURBS Book](https://doi.org/10.1007/978-3-642-59223-2)。[独立参考点](examples/r12-validation/external/reference.mbt)按 de Boor 递推计算。线段方向、点线距离和投影区间按向量叉积、点积及欧氏距离实现。以上是数学方法说明，仓库未分发书籍内容。下文单列来自 ezdxf 的代码与语料。

字体格式核对参考 [ezdxf 的 unifont 子形字节序讨论](https://github.com/mozman/ezdxf/issues/1468)和 [OpenType glyf 格式说明](https://learn.microsoft.com/en-us/typography/opentype/spec/glyf)。本地验证用的 BricsCAD 字体归相应权利人所有，不随仓库或发布包分发。仓库中的合成字体样例见[来源和用途](examples/r12-semantics/README.md)。

本项目自己的代码是 Apache-2.0（见 [LICENSE](LICENSE)）。下面这些内容来自别处，
按各自的许可证使用。

统一的[许可适用范围](docs/licensing.md)和[模型来源/验证索引](docs/testing.md)区分项目自建内容、第三方语料、参考实现及构建工具；这些说明不替换或修改下面的原许可文本。

项目Apache-2.0不将第三方语料或代码重新授权。来源按实际用途区分：第1节为测试语料，第2节为格式/公式与实现移植参考，第3节为构建/运行依赖；浏览器携带的core代码另带上游LICENSE和NOTICE。`tag.mbt`类型区间与`flatten.mbt`的bulge移植保留ezdxf来源及MIT全文，不笼统宣称全部算法独立原创。新增材料应固定上游提交、路径、blob、日期与本地哈希；历史 47 份文件已核对导入前的上游匹配快照，原下载版本未记录。

维护门禁将浏览器分发的core LICENSE/NOTICE与固定编译器SDK实际文件按LF规范化后比较，变更工具链须重新核对。0.3.5 RC3 候选以固定版本化 SDK/Core 归档摘要为门禁；附带 Core LICENSE 与 NOTICE 按实际 RC3 文件重新核对，历史版本声明不替换。x/async的固定版本及来源由`reproduction.json`与依赖图核对；这不是全面供应链/CVE安全审计。贡献与授权规则见[CONTRIBUTING](CONTRIBUTING.md)。

---

## 1. DXF 测试语料

十二月[空间验证说明](examples/space-validation/README.md)及[原件清单](examples/space-validation/provenance.json)记录 01 手工最小图、02 ezdxf 生成的双布局图和 03 BricsCAD V20.1.08 导出的 R12 图。三份自建模型及项目编写的命令按 [Apache-2.0](LICENSE) 分发。复核另用的 viewports.dxf 属于下列 ezdxf 语料，QCAD 图见[原生 CAD 说明](examples/cad-ocs/README.md)。仓库不分发 BricsCAD 或其 SDK。

其他自建模型、字体、整形工具和外部依赖见[许可范围](docs/licensing.md)、[测试索引](docs/testing.md)和[字体案例](examples/r12-semantics/README.md)。

[逐文件来源及许可清单](testdata/ezdxf/MANIFEST.json)记录47个原始文件的本地SHA-256、来源路径、MIT和首次导入日期；并逐文件记录匹配快照、上游 blob、原始 SHA-256 和匹配方式。[FreeCAD、QCAD 与 NotoCAD 原生导出证据](examples/cad-ocs/README.md)来自项目自建模型，按 Apache-2.0 分发。CAD 软件及其扩展按其自身条款使用，安装包不随本项目分发。六个自建AC1009模型另见[专用许可](examples/r12-validation/LICENSE.md)及[来源清单](examples/r12-validation/provenance.json)，不混用第三方MIT身份。

**位置**：`testdata/ezdxf/`（47 个 `.dxf` 文件）

**来源**：[mozman/ezdxf](https://github.com/mozman/ezdxf) 的 `examples_dxf/` 目录。
收录的是原文件，未做任何修改。

本轮保留现有语料字节，逐文件来源路径、大小、SHA-256 及实际验证层次见[第三方图纸案例表](docs/corpus-validation.md)。本仓库首次收录提交为 6f5d18250170d52921e9cc35cee583c045355ab5；原下载提交未记录。已逐文件核对导入前的 [ezdxf 固定快照](https://github.com/mozman/ezdxf/tree/7c64bce52c9d60b9db2dad4d2793c1168c8d3f64/examples_dxf)，44 份原始字节一致，3 份仅有换行差异。

**用途**：真实文件回归测试。自己造的测试数据干净规整，测不出真实世界的问题——
前导空白、三种换行、老版本的格式差异、退化的几何、第三方导出器的怪写法，
这些都只有真实文件才覆盖得到。

**许可证**：MIT。完整文本见下。

```
MIT License

Copyright (c) 2020 Manfred Moitzi

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

---

## 2. ezdxf（API、格式资料与公式参考）

格式与坐标规则另参照 Autodesk [R12 DXF Reference](https://forums.autodesk.com/autodesk/attachments/autodesk/autocad-lt-forum-en/25135/1/DXF%20Reference.pdf)、[任意轴算法](https://help.autodesk.com/cloudhelp/2020/ENU/AutoCAD-DXF/files/GUID-E19E5B42-0CC7-4EBA-B29F-5E1D595149EE.htm)及[坐标系统分类](https://help.autodesk.com/cloudhelp/2024/ENU/AutoCAD-DXF/files/GUID-D99F1509-E4E4-47A3-8691-92EA07DC88F5.htm)。对应实现和验证范围见 [R12 矩阵](docs/r12-profile.md)。这些资料仅用作规范参考，未随库重新分发，下面的 MIT 条款仅适用于相应的 ezdxf 内容。

**来源**：[ezdxf](https://ezdxf.mozman.at/) —— Python 的 DXF 读写框架，MIT 许可证
（文本同上）。

**使用方式**：项目记录了 API、格式资料和 bulge 换算公式的参考关系。
下列资料不作为原创算法声明；本项目采用 MoonBit 实现。

具体参考了这些地方（列出来是为了如实说明设计来源）：

- 能力清单（读写哪些版本、ASCII 与二进制、未知 tag 保留、流式遍历）——
  用来确定本项目该覆盖什么
- 组码 → 数据类型的区间划分（二进制格式要用），照 `lldxf/types.py` 核对
- 二进制 DXF 的字节布局（22 字节魔数、两种组码编码、各类型的字节数），
  照 `lldxf/tagger.py` 核对
- **bulge（凸度）→ 圆弧的换算公式**，照 `math/bulge.py` 移植成
  MoonBit（`flatten.mbt`）。那个文件的公式源头是 Lee Mac 的
  Bulge to Arc 推导；移植时逐行核对过。换算公式本身是数学事实，
  这里照实说明出处
- 样条权重的组码与加载顺序，照 `entities/spline.py` 的
  `load_spline_data` 核对（组码是格式规范的一部分，核对是为了不出错）

本次样条离散采用标准的 Boehm 节点插入与 de Casteljau 细分。
原有 de Boor 求值保留在测试中，作为不同算法路径的误差对照。

ezdxf 的版权与完整 MIT 条款已在上一节保留，随项目分发。

---

## 3. 依赖

**库本体（仓库根包）只用 MoonBit 自带的核心库**（`moonbitlang/core`），
没有任何第三方依赖。这一点是刻意的——三端都能跑，网页版才能是同一份代码
编译出来的。

| 依赖 | 用途 | 用在哪 | 许可证 |
| --- | --- | --- | --- |
| `moonbitlang/x` | 读文件（`fs`）；命令行退出码（`sys`） | `conformance/`、`cli/` 及独立 `examples/consumer/` 工程；库本体和网页版不使用 | Apache-2.0 |
| `moonbitlang/async` | 分块读文件及可选验证脚本的文件/子进程接口 | `cli/` 的 `stats` 与 `.mbtx` 开发脚本；核心库不使用 | Apache-2.0 |


## 4. ANSI_936 编码映射

ANSI_936 解码器使用 [WHATWG 固定提交的双字节映射索引](https://github.com/whatwg/encoding/blob/be17ac5c49881336538acfc7b40dba3c8009144b/index-gb18030.txt)。索引 SHA-256 为 `746b3c55f1a8ec4b90b451f384437a17fd37cd51cd668456a28071a758d10784`。运行 `moon run scripts/generate-gbk-table.mbtx <index-file>` 可重新生成 MoonBit 映射表。版权与适用于纳入源码部分的 BSD-3-Clause 条款见[上游完整许可](web/licenses/whatwg-encoding.LICENSE)。网页打包携带该许可。

## 浏览器分发补充

网页包含 MoonBit core 编译代码；完整上游许可及附带声明保存在 web/licenses/moonbit-core.LICENSE 和 web/licenses/moonbit-core.NOTICE，构建时随站点复制，保留其中第三方来源及免责声明。网页界面和示例模型由本项目编写。

## 一页历史 PDF 的字体

`output/pdf/dxfkit-submission-one-page.pdf` 的 0.2.1 历史说明仅重排字体，保留原发布源码和 CI 身份。当前 PDF 内嵌开源 Noto Sans CJK SC Regular/Bold 字体子集，原字体来源 [Noto CJK](https://github.com/notofonts/noto-cjk)，版权 © 2014–2021 Adobe（Debian 上游包另列 Google Corporation），SIL Open Font License 1.1；[全文与声明](output/pdf/NotoSansCJK-OFL.txt)随 PDF 分发。源 TTC 的 SHA-256 分别为 `b76b0433203017ca80401b2ee0dd69350349871c4b19d504c34dbdd80541690a`、`faa5f3656a78b2e2d450d27fe8382c778bc2b6bb5ea29c986664a6a435056ceb`，与字体内 OFL 元数据核对；只内嵌所需子集、不分发完整 TTC。可运行 `python scripts/build-submission-pdf.py --font-dir <已核验的Noto字体目录>`（PyMuPDF/fonttools），哈希不符拒绝重建。历史标签保持原状，当前发布与网页均携带 OFL 声明。

## 开发工具：Acorn JavaScript 解析器

`scripts/vendor/acorn/acorn.js` 是 [Acorn 8.19.0](https://github.com/acornjs/acorn) 官方 NPM 包的未修改 `dist/acorn.js`，用于构建阶段解析编译器输出的 JS token，**不随网页运行时代码加载**。MIT 许可及版权：[原 LICENSE](scripts/vendor/acorn/LICENSE)，[下载来源与完整性记录](scripts/vendor/acorn/provenance.json)。`scripts/canonicalize-compiled-js.cjs` 核对固定源码及许可 SHA-256，先解析实际产物、只规范等值 finite binary64 十进制 token，再解析并核对每个 token 及全部非数字字节；任何其他差异保留，由已有编译产物 diff 门禁失败。无运行时新增 MoonBit/NPM 依赖。
