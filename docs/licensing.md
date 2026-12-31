# 许可适用范围与贡献规则

根目录[LICENSE](../LICENSE)是项目自身代码、文档、网页界面及自建模型的Apache-2.0许可文本。本页解释文件范围与维护流程，不修改该许可证，也不增加禁止商用、强制署名展示、收费授权或额外免责协议。Apache-2.0中的许可授予、分发条件和免责声明以原文为准。

| 内容 | 许可及权利来源 | 分发时保留的证据 |
| --- | --- | --- |
| 项目自身MoonBit代码、界面、文档和自建测试输入 | Apache-2.0；贡献者应有权提交 | LICENSE、文件中的已有版权说明、提交历史 |
| ezdxf第三方DXF语料 | MIT；不重新标为项目原创或Apache-2.0 | [MIT全文及范围](../THIRD_PARTY_NOTICES.md)、[逐文件清单](../testdata/ezdxf/MANIFEST.json) |
| ezdxf类型区间、bulge等移植/核对参考 | 按第三方声明区分实现移植和格式/数学参考；相关MIT声明继续保留 | 原始来源及涉及文件，不将参考关系写成全部算法原创 |
| 自建参数模型、R12模型、原生CAD源及导出 | Apache-2.0；是项目自建，不是客户或第三方生产图纸 | [模型索引](testing.md)、生成/导出设置、设计依据、已有哈希清单 |
| MoonBit Core编译代码 | 按固定SDK所附许可与NOTICE | [Core许可](../web/licenses/moonbit-core.LICENSE)、[NOTICE](../web/licenses/moonbit-core.NOTICE)，网站构建携带副本 |
| WHATWG 双字节编码索引 | 纳入源码的映射数据采用 BSD-3-Clause | [上游许可证](../web/licenses/whatwg-encoding.LICENSE)随浏览器产物分发，生成来源见[第三方声明](../THIRD_PARTY_NOTICES.md) |
| moonbitlang/x、moonbitlang/async | 按依赖自身Apache-2.0许可，固定版本见[复现配置](../reproduction.json) | 包来源、版本及原有版权；不宣称项目拥有依赖版权 |
| [自建 R12 字体和样式案例](../examples/r12-semantics/README.md) | 字体、DXF、适配脚本及自建字体的整形数据采用 Apache-2.0 | HarfBuzz、bidi-js、unicode-properties 的 npm 包各使用自身 MIT 许可，系统 Arial 字体和外部 CAD 图纸仅作本地核对或索引，仓库无这些原件 |
| 一页历史 PDF 内嵌 Noto Sans CJK SC Regular/Bold 子集 | SIL OFL-1.1 | [OFL 全文](../output/pdf/NotoSansCJK-OFL.txt)、[来源与摘要](../THIRD_PARTY_NOTICES.md#一页历史-pdf-的字体) |
| 构建期 Acorn 8.19.0 (未修改发行文件) | MIT | [原许可](../scripts/vendor/acorn/LICENSE)、[固定来源和哈希](../scripts/vendor/acorn/provenance.json)；不加入网页运行时 |
| FreeCAD、OpenSCAD、QCAD、NotoCAD、编译器和其他开发工具 | 仅记录实际使用的外部工具；不把工具本身改为项目许可证 | 工具版本、下载来源和导出设置；本仓库不分发CAD应用二进制 |

47 份历史语料的原始下载提交未记录。逐文件清单已核对导入前的固定上游快照 `7c64bce52c9d60b9db2dad4d2793c1168c8d3f64`，并记录路径、blob、哈希及匹配方式。44 份字节一致，3 份仅有换行差异。新增第三方输入须先核实再分发授权，并记录上游提交、路径、许可和本地哈希。

生成文件沿用其合法来源的权利状态：格式转换、CAD导出或AI辅助不会自动消除第三方权利，也不能代替来源核实。文档引用资料不代表获得整篇转载权。新增图片、字体、客户图纸、参考实现或生成器时，分别记录其许可，不把根目录许可证当作覆盖一切的声明。

项目不要求额外CLA或DCO。贡献者按[CONTRIBUTING](../CONTRIBUTING.md)确认提交权利，保留上游声明，说明修改范围；不得公开秘密或未获授权的生产图纸。贡献规则不追溯更改既有第三方许可。

本工具输出的是声明范围内的辅助检查结果。记录保留、几何重建和加工判断的边界见[兼容性](compatibility.md)；这是能力说明，不是对Apache-2.0授权的额外限制。敏感输入及漏洞按[SECURITY](../SECURITY.md)处理。
