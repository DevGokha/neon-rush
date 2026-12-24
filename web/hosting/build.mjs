import {cpSync,readFileSync,writeFileSync,mkdirSync} from 'node:fs'
for(const [from,to] of [['game','client'],['worker','server'],['.openai','.openai'],['drizzle','drizzle']])
 cpSync(from,'dist/'+to,{recursive:true})
const html=readFileSync('game/index.html','utf8')
const size=JSON.parse(html.match(/new Engine\((\{.*\})\);/)[1]).fileSizes['index.wasm']
const loader=`
const originalFetch=window.fetch.bind(window);
window.fetch=async (resource,options)=>{
 const url=new URL(resource instanceof Request?resource.url:resource,location.href);
 if(url.origin!==location.origin||url.pathname!=='/index.wasm') return originalFetch(resource,options);
 const response=await originalFetch('engine.bin',options);
 if(!response.ok)return response;
 return new Response(response.body.pipeThrough(new DecompressionStream('gzip')),{headers:{'Content-Type':'application/wasm','Content-Length':'${size}'}});
};
`
const input='<label id="transfer" hidden>Optional preview save<input id="backup" type="file" accept=".json,application/json"></label>'
const output=html.replace('const byId=',loader+'const byId=')
 .replace('<p id="hint"',input+'<p id="hint"')
 .replace("byId('hint').hidden=!register;", "byId('hint').hidden=!register;byId('transfer').hidden=!register;")
 .replace("if(action==='register')body.data=guest;",`if(action==='register'){
  body.data=guest;
  const backup=byId('backup').files[0];
  if(backup){
   try{body.data=JSON.parse(await backup.text())}
   catch{byId('note').textContent='Invalid preview save.';return}
  }
 }`)
 .replace("driver.importGuest=action==='register' && driver.version===0;", "driver.importGuest=action==='register' && !byId('backup').files.length && driver.version===0;")
writeFileSync('dist/client/index.html',output)
