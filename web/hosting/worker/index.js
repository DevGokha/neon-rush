// ChatGPT controls access to this private site. Driver profiles are scoped to that identity.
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
  const owner=request.headers.get('oai-authenticated-user-id')
  if(!owner || request.method!=='POST' || request.headers.get('X-Rush')!=='1')return reply('Sign in to this private site first.',403)
  if(Number(request.headers.get('content-length'))>4096)return reply('Request too large',413)
  const body=await request.json().catch(()=>null)
  if(!body || typeof body!=='object')return reply('Invalid request',400)
  const db=env.DB
  const now=Math.floor(Date.now()/1000)
  const token=(request.headers.get('cookie')||'').match(/(?:^|;\s*)__Host-rush=([a-f0-9]{64})(?:;|$)/)?.[1]||''
  const id=await hash(token)
  const sql=(q,...values)=>db.prepare(q).bind(...values)
  if(path==='/api/register'||path==='/api/login'){
   if(typeof body.name!=='string'||!(/^[a-zA-Z0-9_]{3,24}$/).test(body.name)||typeof body.password!=='string'||body.password.length<12||body.password.length>128)return reply('Check your driver name and password.',400)
   const name=body.name.toLowerCase()
   const driver=await sql('SELECT salt,verifier FROM drivers WHERE owner=? AND name=?',owner,name).first()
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
   await sql('DELETE FROM sessions WHERE id=? AND owner=?',id,owner).run()
   return reply(true,200,'')
  }
  const row=await sql('SELECT name,data,version FROM drivers JOIN sessions USING(owner,name) WHERE owner=? AND id=? AND expires>?',owner,id,now).first()
  if(path==='/api/profile')return reply(row?{...row,data:JSON.parse(row.data)}:null)
  if(!row||row.name!==body.name)return reply('Session changed. Sign in again.',401)
  if(path!=='/api/save'||!valid(body.data)||!Number.isSafeInteger(body.version))return reply('Invalid save',400)
  const change=await sql('UPDATE drivers SET data=?,version=version+1 WHERE owner=? AND name=? AND version=?',JSON.stringify(body.data),owner,row.name,body.version).run()
  return change.meta.changes ? reply(body.version+1) : reply('Newer progress on another device. Reload to use it.',409)
 }
}
