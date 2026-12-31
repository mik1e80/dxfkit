// Canonicalize only finite decimal Number tokens of the actual MoonBit JS
// compiler output. Windows printf exponent and decimal spelling differs from
// Unix, e.g. 1e+012 vs 1e+12; identical IEEE-754 binary64 values must yield
// byte-identical emitted bundle. Every other token and every inter-token byte
// (including comments, string/template/regex contents, whitespace) is exact.
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const {createHash} = require('node:crypto');
const vendor = path.resolve(__dirname, 'vendor/acorn');
const reviewed = {
  'acorn.js': 'b95392d79457d0357555c5ed3e56302d074b92dff119bcf3b44179500b10e9df',
  'LICENSE': '76a876cf886ff9be2a8b5e2e86514fed06223c8c9f0c1e9ee9606e93841e00b7',
};
const sha256 = bytes => createHash('sha256').update(bytes).digest('hex');
for (const [file, digest] of Object.entries(reviewed))
  assert.equal(sha256(fs.readFileSync(path.join(vendor,file))), digest, 'Unreviewed vendored Acorn '+file);
const acorn = require('./vendor/acorn/acorn.js');
assert.equal(acorn.version, '8.19.0');
const doubleBits = v => { const b=Buffer.alloc(8); b.writeDoubleBE(v); return b.toString('hex'); };
const decimal = /^(?:(?:0|[1-9][0-9]*)(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?$/;
function parseTokens(source) {
  const tokens = [];
  acorn.parse(source,{ecmaVersion:'latest',sourceType:'script',onToken:tokens});
  return tokens;
}
function normalizable(token, spelling) {
  return token.type.label==='num' && typeof token.value==='number' &&
    Number.isFinite(token.value) && decimal.test(spelling);
}
function canonicalToken(source,token) {
  const original=source.slice(token.start,token.end);
  if(!normalizable(token,original)) return original;
  assert.equal(doubleBits(Number(original)),doubleBits(token.value),'Numeric literal/parser mismatch');
  let canonical=String(token.value);
  // 1..toString() would otherwise become invalid 1.toString(). Preserve the
  // separator when an integer-shaped replacement immediately precedes a dot.
  if(source[token.end]==='.' && !/[.eE]/.test(canonical)) canonical+='.';
  assert.equal(doubleBits(Number(canonical)),doubleBits(token.value),'Binary64 value changed');
  return canonical;
}
function canonicalize(source) {
  const before=parseTokens(source);
  let result='', end=0, changed=0;
  for(const t of before) {
    const old=source.slice(t.start,t.end), replacement=canonicalToken(source,t);
    result+=source.slice(end,t.start)+replacement;
    if(old!==replacement) changed++;
    end=t.end;
  }
  result+=source.slice(end);
  // Parse emitted bytes independently, compare token identities/bit patterns
  // and every nonnumeric span. A lexical ambiguity or change fails closed.
  const after=parseTokens(result);
  assert.equal(before.length,after.length,'Token count changed after normalization');
  let prevOld=0,prevNew=0;
  for(let i=0;i<before.length;i++){
    const a=before[i],b=after[i];
    assert.equal(a.type.label,b.type.label,'Token type changed');
    assert.equal(source.slice(prevOld,a.start),result.slice(prevNew,b.start),'Non-token bytes changed');
    const old=source.slice(a.start,a.end),next=result.slice(b.start,b.end);
    if(normalizable(a,old)){
      assert(normalizable(b,next),'Decimal literal changed type');
      assert.equal(doubleBits(a.value),doubleBits(b.value),'Emitted numeric bits changed');
    } else assert.equal(old,next,'Nonnumeric token changed');
    prevOld=a.end;prevNew=b.end;
  }
  assert.equal(source.slice(prevOld),result.slice(prevNew),'Trailing bytes changed');
  return {source:result,changed,tokens:before.length};
}
function selfTest(){
  const unix='const p=[1e+12,6.28318530717958623,1e-12];';
  const windows='const p=[1e+012,6.2831853071795862,1e-012];';
  assert.equal(canonicalize(unix).source,canonicalize(windows).source,'Windows vs Unix spelling');
  assert.notEqual(canonicalize(unix).source,canonicalize('const p=[1e+12,6.283185307179587,1e-12];').source,'Reject changed binary64');
  assert.notEqual(canonicalize('const x=1e+012;').source,canonicalize('const x=-1e+012;').source,'Reject operator change');
  const preserved='const a="1e+012",b=/1e\+012/,c=1n,d=0x1234; // 1e+012\n/* 6.28318530717958623 */\nconst e=`1e+012`;';
  assert.equal(canonicalize(preserved).source,preserved,'Do not touch strings/regex/comments/BigInt/hex/templates');
  assert.notEqual(canonicalize('const a="1e+012"').source,canonicalize('const a="1e+12"').source,'Reject string change');
  assert.notEqual(canonicalize('const a=1; // A').source,canonicalize('const a=1; // B').source,'Reject comment change');
  assert.notEqual(canonicalize('const a=1;').source,canonicalize('const  a=1;').source,'Reject whitespace change');
  assert.equal(canonicalize('const x=1..toString(); const z=-0.0;').source,'const x=1..toString(); const z=-0;');
  const interpolated='const e=`1e+012 ${1e+012}`;';
  assert.equal(canonicalize(interpolated).source,'const e=`1e+012 ${1000000000000}`;');
  const baseline=canonicalize(unix).source;
  assert.equal(canonicalize(baseline).source,baseline,'Idempotence');
}
selfTest();
module.exports={canonicalize,sha256,version:acorn.version};
