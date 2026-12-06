// Assemble the evidence after the full workflow, resource checks and oracle succeed.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { createHash } = require('node:crypto');
const { root, source } = require('./environment.cjs');

const read = file => fs.readFileSync(path.join(root, file), 'utf8');
const revision = source();
const full = JSON.parse(read('_build/reproduction.json'));
const oracle = JSON.parse(read('_build/space-oracle.json'));
const benchmark = read('_build/resource-benchmark.txt');
const matrix = read('docs/december-2026/cases.md');
const expected = Object.entries({ A: 14, B: 12, C: 16, D: 12 }).flatMap(([letter, count]) =>
  Array.from({ length: count }, (_, n) => letter + String(n + 1).padStart(2, '0'))
);
const scenarioIds = Array.from(matrix.matchAll(/^\| ([A-D]\d{2}) \|/gm), match => match[1]);

assert(!revision.dirty, 'Acceptance evidence requires a clean source revision');
assert(full.passed && full.full_suite_run === true && full.source_commit === revision.commit);
assert.deepEqual(scenarioIds, expected);
assert.equal(oracle.oracle, 'ezdxf 1.4.4');
assert.equal(oracle.cases.length, 5);
const provenance = JSON.parse(read('examples/space-validation/provenance.json'));
assert.equal(provenance.cases.length, 3);
for (const model of provenance.cases) {
  assert.equal(model.license, 'Apache-2.0');
  const bytes = fs.readFileSync(path.join(root, 'examples/space-validation', model.file));
  assert.equal(createHash('sha256').update(bytes).digest('hex'), model.sha256, model.file);
}
assert.match(benchmark, /^peak_rss_kib=\d+$/m);
const native = oracle.cases.find(item => item.file.endsWith('03-bricscad-v20-r12-mixed-spaces.dxf'));
assert(native && native.format === 'AC1009' && native.model === 3 && native.paper === 1 && native.strict_exit === 1);

const report = {
  schema: 1,
  source_commit: revision.commit,
  source_dirty: revision.dirty,
  toolchain: full.toolchain,
  scenario_matrix: 'docs/december-2026/cases.md',
  scenario_ids: scenarioIds,
  verification_steps: full.steps,
  resource_peak_rss_kib: Number(benchmark.match(/^peak_rss_kib=(\d+)$/m)[1]),
  independent_space_validation: oracle,
  verified_model_provenance: provenance,
  technical_gate_passed: true,
};
fs.writeFileSync(path.join(root, '_build/december-verification.json'), JSON.stringify(report, null, 2) + '\n');
console.log('PASS: December technical evidence for ' + revision.commit);
