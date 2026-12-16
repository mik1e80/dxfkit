# dxfkit 0.3.2 发布验证

[固定源码](https://github.com/mik1e80/dxfkit/tree/v0.3.2) · [同提交部署记录](https://github.com/mik1e80/dxfkit/actions/runs/49119439332)

截至 2026-12-16，Mooncakes 索引中未找到 0.3.2。以下命令验证源码。[独立注册表验证](../examples/consumer/README.md)使用 0.3.1，不能证明 0.3.2 的安装或新功能。

本版修复文件直接截断或异常进入下一段时遗漏的 ENDTAB、ENDBLK 和 SEQEND 诊断。若结构遍历因警告数到达上限而停止，报告检查不完整，避免凭未访问的后缀推断 EOF 缺失。正常闭合的嵌套结构保留原有行为。

在仓库根目录执行以下定向验证。网页用例同时检查缺失 SEQEND 的提示及同图有效圆形的可见性。

```sh
moon test r12_read_test.mbt r12_structure_test.mbt check_wbtest.mbt --target wasm --deny-warn
moon test r12_read_test.mbt --target js --deny-warn
node scripts/verify-completeness.cjs
node scripts/verify-consumer.cjs --r12
```

将 v0.3.2 解引用到源码提交，与[演示版本](https://mik1e80.github.io/dxfkit/dist/release.json)和[验证记录](https://mik1e80.github.io/dxfkit/verification.json)的 source_commit 比较。线上记录随部署变化。本次使用 targeted-r12 定向验证，历史四后端完整验收见 [0.3.0](acceptance-0.3.0.md)。
