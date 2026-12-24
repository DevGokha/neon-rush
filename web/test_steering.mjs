// Exercise the same motion adapter as the web export, with a deterministic clock.
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {runInNewContext} from 'node:vm'
const elements = {}
const element = id => elements[id] ??= {
 style:{},value:3,addEventListener(){},focus(){},
 showModal(){this.open=true},close(){this.open=false;this.onclose()}
}
let now=0, listener, allowed=false, timer
const window={
 isSecureContext:true,
 DeviceOrientationEvent:{requestPermission:async()=>allowed?'granted':'denied'},
 addEventListener(type,fn){if(type==='deviceorientation') listener=fn},
 removeEventListener(){listener=null}
}
const screen={orientation:{angle:0}}
runInNewContext(readFileSync(new URL('./app/steering.js',import.meta.url),'utf8'),{
 window,screen,document:{getElementById:element,addEventListener(){}},
 performance:{now:()=>now},setTimeout(fn){timer=fn},clearTimeout(){timer=null}
})
const controls=window.rushSteering
const click=id=>element(id).onclick()
const sample=(gamma,beta=0)=>{now+=100;listener({gamma,beta});return controls.value()}
controls.open()
await click('enable-motion')
assert(!controls.enabled())
assert.match(element('motion-status').textContent,/blocked/)
allowed=true
await click('enable-motion')
timer()
assert(!listener)
await click('enable-motion')
listener({beta:null,gamma:null})
assert(!controls.enabled())
sample(6)
assert(controls.enabled())
click('motion-done')
assert.equal(sample(7),0)
assert(sample(30)>.7)
assert(sample(-22)<-.5)
assert(sample(-22)<-.9)
now+=700
assert.equal(controls.value(),0)
controls.open()
assert(!controls.enabled())
assert(listener)
sample(-8)
assert(controls.enabled())
assert.equal(sample(-8),0)
sample(12)
click('calibrate')
click('motion-done')
assert.equal(sample(12),0)
screen.orientation.angle=90
assert.equal(sample(12,5),0)
assert(sample(12,32)>.7)
controls.open()
click('disable-motion')
assert.equal(controls.value(),0)
assert(!listener)
console.log('Motion permission, timeout, neutral, both directions, recenter, rotation and touch fallback passed')
