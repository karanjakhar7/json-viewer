// Run with Node.js to exercise the same parser shipped in the viewer.
const fs = require("node:fs"), assert = require("node:assert/strict");
const html = fs.readFileSync(__dirname+'/docs/index.html','utf8');
const parser = html.slice(html.indexOf('const maxChars'),html.indexOf('function jsonPath'));
const {makeIndex,formatted} = new Function(parser+';return {makeIndex,formatted}')();
let seed = 321457;
function rand(n) { seed = (Math.imul(1664525,seed)+1013904223)>>>0; return seed%n; }
const strings = ['','a\u0000b','🏔️','a\\b','"','\r\n','\t\b','<svg onload=1>','__proto__','hi','１２３','𠮷', '\ud800','a[]{}:,','\\\"','é','\u2028'];
function value(d) {
  const kind = rand(d<5 ? 7 : 5);
  switch (kind) {
    case 0: return null;
    case 1: return rand(2)===1;
    case 2: return (rand(2000)-1000)*1.01e-10;
    case 3: case 4: return strings[rand(strings.length)];
    case 5: return Array.from({length:rand(6)},()=>value(d+1));
    default: return Object.fromEntries(Array.from({length:rand(7)},()=>[strings[rand(strings.length)],value(d+1)]));
  }
}
for (let i=0; i<5000;i++) {
  const data=value(0), text=JSON.stringify(data,null,rand(4));
  const tree=makeIndex(text);
  assert.deepStrictEqual(JSON.parse(formatted(text)),data);
  let number=0;
  function walk(obj,key,depth) {
    const node=tree[number++];
    assert.equal(node.key,key);
    assert.equal(node.depth,depth);
    if(obj!==null && typeof obj==='object') {
      assert.equal(node.children.length,Object.keys(obj).length);
      for (const k of Object.keys(obj)) walk(obj[k],k,depth+1);
    } else assert.equal(node.text,String(obj));
  }
  walk(data,null,0);
  assert.equal(number,tree.length);
}
console.log('Passed 5,000 deterministic JSON round-trip and index checks.');
