// 运行实际CLI验证示例、参数校验和退出码。
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const {spawnSync} = require('node:child_process');
const root = path.resolve(__dirname,'..');
function run(args,status,pattern) {
  const result = spawnSync('moon',['run','cli',...args],{cwd:root,encoding:'utf8',timeout:60000});
  if(result.error) throw result.error;
  const output = result.stdout + result.stderr;
  assert.equal(result.status,status,`${args.join(' ')}\n${output}`);
  if(pattern) assert.match(output,pattern);
  return output;
}
run(['check','examples/plate.dxf','--min-gap','0.5','--strict'],0,/不构成可加工保证/);
for(const tol of ['0.05','0.001']) {
  const crossed = run(['check','examples/regressions/near-corner-crossing-r12.dxf','--tol',tol,'--strict'],1,/轮廓交叉/);
  assert.match(crossed,/2 对来自不同实体/);
}
run(['check','examples/issues.dxf'],1,/重复切割/);
run(['check','examples/curves.dxf'],0,/轮廓闭合/);
run(['check','examples/curves.dxf','--strict'],1);
run(['check','examples/plate.dxf','--min-gap','8','--strict'],1,/最小间隙/);
run(['check','examples/plate.dxf','--tol','NaN'],2,/有限数字/);
run(['check','examples/plate.dxf','--tol','0'],2);
run(['check','examples/plate.dxf','--min-gap','-1'],2);
run(['check','examples/plate.dxf','--min-gap'],2,/缺少参数值/);
run(['svg','examples/plate.dxf','--tol','bad'],2);
run(['svg','examples/plate.dxf'],0,/<svg/);
run(['stats','examples/plate.dxf'],0,/警告 0 条/);
const spaceFixture = 'examples/space-validation/models/01-paper-masks-model-gap.dxf';
const spaceReport = run(['check',spaceFixture,'--space','model','--strict'],1,/1 处轮廓没闭合/);
assert.match(spaceReport,/模型空间 3 个实体，已隔离纸空间 1 个/);
run(['stats',spaceFixture,'--by-space'],0,/模型空间 3 个实体，已隔离纸空间 1 个/);
run(['stats','examples/space-validation/models/02-layout-and-shared-inserts.dxf','--by-space'],0,
  /模型空间 1 个实体，已隔离纸空间 1 个，归属不明确 0 个（仅 ENTITIES 顶层，合计 2 个，不含仅存于 BLOCKS 的布局）/);
assert(!run(['svg',spaceFixture,'--space','model'],0,/<svg/).includes('points="0,60 0,0"'));
assert(run(['svg',spaceFixture,'--space','paper'],0,/<svg/).includes('points="0,60 0,0"'));
run(['check','testdata/ezdxf/Minimal_DXF_AC1009.dxf','--strict'],1,/没有可检查的二维轮廓/);
  const coverage = run(['check','examples/coverage-limits.dxf','--strict'],1,/检查不完整/);
  assert(!coverage.includes('未转换 OCS'));
for (const kind of ['HATCH','DIMENSION','RAY']) {
  assert.match(coverage,new RegExp(`${kind} 实体的轮廓未参与检查`));
}
assert(fs.readFileSync(path.join(root,'examples/curves.dxf'),'utf8').includes('SPLINE'));
  run(['check','examples/unsupported-insert-ocs.dxf','--strict'],1,/已转换 WCS/);
for (const file of ['lwpolyline-missing-y.dxf','polyline-missing-y.dxf']) {
  const report = run(['check',`examples/regressions/${file}`,'--strict'],1,/顶点/);
  assert.match(report,/轮廓未参与检查/);
}
const faces = run(['check','examples/regressions/face-metadata-only.dxf','--strict'],1,/3DFACE 实体的轮廓未参与检查/);
assert(!faces.includes('[自相交]'));
const ellipse = run(['svg','examples/regressions/ellipse-offset.dxf'],0,/<polygon/);
const firstEllipsePoint = ellipse.match(/points="([^"]*)"/)[1].trim().split(/\s+/)[0].split(',').map(Number);
assert.deepEqual(firstEllipsePoint,[12,20]);
const large = run(['svg','examples/regressions/svg-coordinate-range.dxf'],0,/<polyline/);
const largePoints = large.match(/points="([^"]*)"/)[1].trim().split(/\s+/).map(p=>p.split(',').map(Number));
assert.deepEqual(largePoints,[[-300000,1e-9],[300010,2e-9]]);
run(['check','examples/regressions/insert-unsupported-ocs.dxf','--strict'],1,/AB/);
const mixed = run(['check','examples/completeness-mixed.dxf'],0,/检查不完整/);
  for (const marker of ['RAY 实体的轮廓未参与检查','LWPOLYLINE','POLYLINE','未能离散','SPLINE 控制点']) {
  assert(mixed.includes(marker),`mixed input lost diagnostic: ${marker}`);
}
assert(!mixed.includes('没有可检查的二维轮廓'),'normal circle must survive');
const mixedStrict = run(['check','examples/completeness-mixed.dxf','--strict'],1,/检查不完整/);
assert.match(mixedStrict,/致命 0 · 警告 [1-9]/);
const mixedSvg = run(['svg','examples/completeness-mixed.dxf'],0,/<polygon/);
const mixedPolygons = [...mixedSvg.matchAll(/<polygon\b[^>]*points="([^"]*)"/g)]
  .map(m=>m[1].trim().split(/\s+/).map(p=>p.split(',').map(Number)));
assert(mixedPolygons.some(points=>points.every(([x,y])=>x>=99&&x<=101&&y>=99&&y<=101)));
console.log('CLI回归通过：真实示例、警告门禁、参数、单位与流式入口。');
fs.mkdirSync(path.join(root,'_build'),{recursive:true});
const securityDir=fs.mkdtempSync(path.join(root,'_build','security-cli-'));
const oversized=path.join(securityDir,'oversized.dxf'),orphan=path.join(securityDir,'orphan.dxf');
try {
  fs.writeFileSync(oversized,'');fs.truncateSync(oversized,65*1024*1024);
  for(const command of ['read','check','svg'])run([command,oversized],2,/64 MiB/);
  fs.writeFileSync(orphan,'0\nSECTION\n2\nENTITIES\n0\nCIRCLE\n10\n0\n20\n0\n40\n2\n0\nVERTEX\n10\n5\n20\n5\n0\nENDSEC\n0\nEOF\n');
  const report=run(['check',orphan,'--strict'],1,/VERTEX/);
  assert.match(report,/检查不完整/);
} finally {
  if(fs.existsSync(oversized))fs.unlinkSync(oversized);
  if(fs.existsSync(orphan))fs.unlinkSync(orphan);
  fs.rmdirSync(securityDir);
}
console.log('CLI安全回归通过：分配前大小限制、读取诊断贯通strict。');
