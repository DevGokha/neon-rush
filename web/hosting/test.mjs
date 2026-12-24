import {DatabaseSync} from 'node:sqlite'
import {timingSafeEqual} from 'node:crypto'
import {readFileSync} from 'node:fs'
import assert from 'node:assert/strict'
import worker from './dist/server/index.js'
const db = new DatabaseSync(':memory:')
db.exec(readFileSync('drizzle/0000_drivers.sql','utf8'))
db.exec(readFileSync('drizzle/0001_public.sql','utf8'))
crypto.subtle.timingSafeEqual=timingSafeEqual
const DB={prepare(q){const stmt=db.prepare(q);return {bind(...a){return {first:()=>stmt.get(...a),run:()=>({meta:stmt.run(...a)})}}}},batch(stmts){return stmts.map(s=>s.run())}}
let cookie=''
async function post(route,data={},expect=200){
 const r=await worker.fetch(new Request('https://test.invalid/api/'+route,{method:'POST',body:JSON.stringify(data),headers:{cookie,'X-Rush':'1'}}),{DB})
 assert.equal(r.status,expect)
 if(r.headers.has('set-cookie'))cookie=r.headers.get('set-cookie').split(';')[0]
 return r.json()
}
const data={best:101,owned:1,paint:0,runs:2,xp:500,wallet:12,day:1,daily:0,awards:1}
const login={name:'driver',password:crypto.randomUUID()}
await post('register',{...login,data})
assert.deepEqual((await post('profile')).data,data)
const previous=cookie; cookie=''; assert.equal(await post('profile'),null); await post('login',{name:'driver',password:crypto.randomUUID()},401); cookie=previous
await post('save',{name:login.name,data,version:0})
await post('save',{name:login.name,data,version:0},409)
await post('logout')
assert.equal(await post('profile'),null)
await post('login',login)
assert.equal((await post('profile')).version,1)
console.log('Worker registration, isolation, saving, conflicts, logout and sign-in passed locally')
const original=cookie
const second={name:'second',password:crypto.randomUUID()}
cookie=''
await post('register',{...second,data:{...data,wallet:0}})
assert.equal((await post('profile')).data.wallet,0)
await post('save',{name:login.name,data,version:1},401)
await post('register',{...login,data},409)
cookie=original
assert.equal((await post('profile')).data.wallet,12)
assert.equal((await post('profile')).name,'driver')
