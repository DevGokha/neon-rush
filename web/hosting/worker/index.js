// Public driver accounts. Only a valid, unexpired game session grants save access.
const fields = ['best','wallet','owned','paint','xp','day','daily','awards','runs']
function valid(data) {
  return data && Object.keys(data).length===fields.length &&
    fields.every(k=>Number.isSafeInteger(data[k]) && data[k]>=0) &&
    data.paint<4 && data.owned<16 && (data.owned & (1<<data.paint))!==0
}
const bytes = text=>new TextEncoder().encode(text)
const hex = buf=>Array.from(new Uint8Array(buf),x=>x.toString(16).padStart(2,'0')).join('')
const random = ()=>hex(crypto.getRandomValues(new Uint8Array(32)))
const hash = async text=>hex(await crypto.subtle.digest('SHA-256',bytes(text)))
async function verifier(password,salt) {
  const key=await crypto.subtle.importKey('raw',bytes(password),'PBKDF2',false,['deriveBits'])
  return hex(await crypto.subtle.deriveBits({name:'PBKDF2',hash:'SHA-256',iterations:100000,salt:bytes(salt)},key,256))
}
function reply(body,status=200,session) {
  const headers={'Cache-Control':'private, no-store'}
  if(session!==undefined) headers['Set-Cookie']='__Host-rush='+session+'; Path=/; Secure; HttpOnly; SameSite=Lax; Max-Age='+(session?2592000:0)
  return Response.json(body,{status,headers})
}
export default {
 async fetch(request,env) {
  const path=new URL(request.url).pathname
  if (!path.startsWith('/api/')) return env.ASSETS ? env.ASSETS.fetch(request) : new Response('Missing asset',{status:404})
  if(request.method!=='POST' || request.headers.get('X-Rush')!=='1')return reply('Request denied.',403)
  if(request.headers.get('sec-fetch-site')==='cross-site')return reply('Request denied.',403)
  if(Number(request.headers.get('content-length'))>4096)return reply('Request too large',413)
  const reader=request.body?.getReader()
  if(!reader)return reply('Missing request body',400)
  const buffer=new Uint8Array(4096)
  let offset=0
  for(;;){
   const {value,done}=await reader.read()
   if(done)break
   if(offset+value.byteLength>buffer.length){await reader.cancel();return reply('Request too large',413)}
   buffer.set(value,offset)
   offset+=value.byteLength
  }
  let body
  try{body=JSON.parse(new TextDecoder().decode(buffer.subarray(0,offset)))}catch{return reply('Invalid request',400)}
  if(!body || typeof body!=='object')return reply('Invalid request',400)
  const db=env.DB
  const now=Math.floor(Date.now()/1000)
  const token=(request.headers.get('cookie')||'').match(/(?:^|;\s*)__Host-rush=([a-f0-9]{64})(?:;|$)/)?.[1]||''
  const id=await hash(token)
  const sql=(q,...values)=>db.prepare(q).bind(...values)
  if(path==='/api/register'||path==='/api/login'){
   if(typeof body.name!=='string'||!(/^[a-zA-Z0-9_]{3,24}$/).test(body.name)||typeof body.password!=='string'||body.password.length<12||body.password.length>128)return reply('Check your driver name and password.',400)
   const name=body.name.toLowerCase()
   const ip=request.headers.get('cf-connecting-ip')
   const key=await hash([ip||name,Math.floor(now/60)].join(':'))
   const limit=await sql('INSERT INTO auth_limits VALUES(?,1,?) ON CONFLICT(bucket) DO UPDATE SET hits=hits+1 RETURNING hits',key,now+120).first()
   if(limit.hits>20)return reply('Too many attempts. Try again in a minute.',429)
   if(limit.hits===1)await sql('DELETE FROM auth_limits WHERE expires<=?',now).run()
   const driver=await sql('SELECT owner,salt,verifier FROM drivers WHERE name=?',name).first()
   const owner=driver?.owner||random()
   const salt=driver?.salt||random()
   const digest=await verifier(body.password,salt)
   if(path==='/api/register'){
    if(!valid(body.data))return reply('Invalid saved progress.',400)
    const insert=await sql('INSERT OR IGNORE INTO drivers (owner,name,salt,verifier,data) VALUES(?,?,?,?,?)',owner,name,salt,digest,JSON.stringify(body.data)).run()
    if(!insert.meta.changes)return reply('That driver name is taken.',409)
   }else if(!driver || !crypto.subtle.timingSafeEqual(bytes(digest),bytes(driver.verifier))){
    return reply('Check your driver name and password.',401)
   }
   const next=random()
   await db.batch([sql('DELETE FROM sessions WHERE id=? OR expires<=?',id,now),sql('INSERT INTO sessions VALUES(?,?,?,?)',await hash(next),owner,name,now+2592000)])
   return reply(true,200,next)
  }
  if(path==='/api/logout'){
   await sql('DELETE FROM sessions WHERE id=?',id).run()
   return reply(true,200,'')
  }
  const row=token && await sql('SELECT name,data,version FROM drivers JOIN sessions USING(owner,name) WHERE id=? AND expires>?',id,now).first()
  if(path==='/api/profile')return reply(row?{...row,data:JSON.parse(row.data)}:null)
  if(!row||row.name!==body.name)return reply('Session changed. Sign in again.',401)
  if(path!=='/api/save'||!valid(body.data)||!Number.isSafeInteger(body.version))return reply('Invalid save',400)
  const change=await sql('UPDATE drivers SET data=?,version=version+1 WHERE name=? AND version=?',JSON.stringify(body.data),row.name,body.version).run()
  return change.meta.changes ? reply(body.version+1) : reply('Newer progress on another device. Reload to use it.',409)
 }
}
