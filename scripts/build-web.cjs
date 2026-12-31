const fs=require('node:fs');
const path=require('node:path');
const assert=require('node:assert/strict');
const {createHash}=require('node:crypto');
const {root,profile,run,environment,source}=require('./environment.cjs');
const {canonicalize,sha256,version:acornVersion}=require('./canonicalize-compiled-js.cjs');
const actual=environment();
const revision=source();
assert(!revision.dirty||process.argv.includes('--allow-dirty'),'Source edits present; commit them or explicitly use --allow-dirty for development');
console.log(run('moon',['build','--target','js','--release','--frozen','--deny-warn']));
fs.mkdirSync(path.join(root,'web/dist'),{recursive:true});
const raw=fs.readFileSync(path.join(root,'_build/js/release/build/web/web.js'));
const decoded=raw.toString('utf8');
assert(Buffer.from(decoded,'utf8').equals(raw),'Compiler output not UTF-8');
const normalized=canonicalize(decoded);
assert.equal(canonicalize(normalized.source).source,normalized.source,'Canonicalization not idempotent');
fs.writeFileSync(path.join(root,'web/dist/web.js'),normalized.source);
const js_normalization={acorn:acornVersion,raw_sha256:sha256(raw),canonical_sha256:sha256(Buffer.from(normalized.source,'utf8')),changed_decimal_tokens:normalized.changed,tokens:normalized.tokens};
console.log('JS decimal normalization: '+JSON.stringify(js_normalization));
function descendants(rel) {
  return fs.readdirSync(path.join(root,rel),{withFileTypes:true}).sort((a,b)=>a.name.localeCompare(b.name)).flatMap(e=>e.isDirectory()?descendants(rel+'/'+e.name):[rel+'/'+e.name]);
}
const assets=['web/index.html','web/style.css','web/app.js','web/worker.js','web/dist/web.js','docs/submission.md',
  'web/licenses/whatwg-encoding.LICENSE','web/licenses/moonbit-core.LICENSE','web/licenses/moonbit-core.NOTICE','LICENSE','THIRD_PARTY_NOTICES.md','scripts/vendor/acorn/LICENSE','scripts/vendor/acorn/provenance.json',
  'README.md','README.mbt.md','SECURITY.md','CONTRIBUTING.md','docs/security-20261107.md','docs/capabilities.json','docs/verification-guide.md','output/pdf/dxfkit-submission-one-page.pdf','output/pdf/NotoSansCJK-OFL.txt',
  ...descendants('examples/model-validation'),
  ...descendants('examples/r12-validation'),...descendants('examples/cad-r12'),
  ...descendants('examples/cad-ocs'),...descendants('examples/r12-semantics/legacy-cad'),
  'examples/r12-semantics/legacy-refit-input.dxf','docs/acceptance-0.2.1.md','docs/acceptance-0.3.0.md',
  'docs/acceptance-0.3.1.md','docs/acceptance-0.3.2.md','docs/acceptance-0.3.3.md','docs/acceptance-0.3.4.md','docs/acceptance-0.3.5.md','docs/acceptance-0.3.6.md',...descendants('examples/performance'),
  'docs/advisor-20261113.md','testdata/ezdxf/MANIFEST.json','docs/r12-profile.md','docs/resubmission-20261027.md',
  ...descendants('examples/advisor-boundaries'),...descendants('examples/independent-fields'),
  'docs/advisor-review-20261022.md',
  'docs/r2-submission-20261022.md',
  'COMPARISON.md','docs/ecosystem-sources.json','docs/review-cases.md',
  'docs/review-cases-before.json','docs/review-cases-results.json',
  'docs/entity-capabilities.md','docs/resubmission-evidence.md',
  'docs/independent-validation.md','docs/review-response.md',
  ...fs.readdirSync(path.join(root,'docs/submission-evidence')).sort().map(f=>'docs/submission-evidence/'+f),
  ...new Set(JSON.parse(fs.readFileSync(path.join(root,'docs/submission-evidence/results.json'),'utf8')).cases.map(c=>c.input))];
const manifest={module:profile.module,version:profile.version,source_commit:revision.commit,source_dirty:revision.dirty,
  submission_ref:profile.submission_ref,
  validation_profile:process.env.DXFKIT_VALIDATION_PROFILE||'unverified-development-build',
  toolchain:actual,dependencies:profile.dependencies,js_normalization,
  sha256:Object.fromEntries(assets.map(f=>[f,createHash('sha256').update(fs.readFileSync(path.join(root,f))).digest('hex')]))};
fs.writeFileSync(path.join(root,'web/dist/release.json'),JSON.stringify(manifest,null,2)+'\n');
console.log(`Web built from ${revision.commit}; manifest: web/dist/release.json`);
