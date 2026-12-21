'use strict'
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto'),assert=require('node:assert/strict')
process.chdir(path.join(__dirname,'..'))
const m=JSON.parse(fs.readFileSync('SOURCE-MANIFEST.json','utf8'))
const hash=b=>crypto.createHash('sha256').update(b).digest('hex')
const paths=new Map(m.files.map(x=>[x.path,x.sha256]))
const disk=root=>fs.readdirSync(root,{recursive:true}).map(x=>root+'/'+x.replaceAll('\\','/')).filter(x=>fs.statSync(x).isFile()).sort()
assert.equal(paths.size,m.files.length)
assert.equal(hash(fs.readFileSync('sources/'+m.upstream)),m.archiveSha256)
assert.deepEqual(m.nav.map(e=>e.output).sort(),[...paths.keys()].filter(x=>x.startsWith('addon/RexQuest_Nav')).sort())
for(const e of m.nav){
  const a=fs.readFileSync(e.input)
  assert.equal(hash(a),e.sha256,e.input)
  let b=a
  if(e.mode==='template')b=fs.readFileSync(e.template)
  else if(e.mode==='rename'){
    const keep=new Set(e.retain)
    const lines=a.toString('latin1').split('\n').map((s,i)=>keep.has(i)?s:s.replaceAll('Polestar','RexQuest').replaceAll('polestar','rexquest').replaceAll('POLESTAR','REXQUEST'))
    if(e.header)lines.unshift(e.header)
    b=Buffer.from(lines.join('\n'),'latin1')
  }else assert.equal(e.mode,'copy')
  assert.equal(hash(b),paths.get(e.output),e.output)
  if(process.argv.includes('--import')){
    fs.mkdirSync(path.dirname(e.output),{recursive:true})
    fs.writeFileSync(e.output,b)
  }
}
assert.deepEqual(disk('addon'),[...paths.keys()].sort())
let toc=0,refs=0,lua=0
for(const [f,h] of paths){
  const b=fs.readFileSync(f);assert.equal(hash(b),h,f)
  if(f.endsWith('.lua'))lua++
  if(!/\.(toc|xml)$/.test(f))continue
  const s=b.toString().replace(/^\uFEFF/,'')
  let list
  if(f.endsWith('.toc')){
    toc++
    assert.deepEqual(s.match(/^## Version: .+$/gm),['## Version: '+m.version])
    list=s.split(/\r?\n/).map(x=>x.trim()).filter(x=>x&&!x.startsWith('#'))
  }else list=[...s.replace(/<!--[\s\S]*?-->/g,'').matchAll(/<(?:Script|Include)\s+file="([^"]+)"/g)].map(x=>x[1])
  for(const name of list){const p=path.posix.join(path.posix.dirname(f),name.replaceAll('\\','/'));assert(paths.has(p),p);refs++}
}
assert.equal(toc,15)
console.log({version:m.version,toc,refs,lua,nav:m.nav.length,files:paths.size})

