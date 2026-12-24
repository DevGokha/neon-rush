// Device orientation is processed on this device only. No sensor samples are saved.
(() => {
 const el = id => document.getElementById(id)
 const panel = el('steering')
 const status = el('motion-status')
 const slider = el('sensitivity')
 const sensor = window.DeviceOrientationEvent
 let state = 'off', generation = 0, timeout, last = -Infinity
 let raw = 0, center = 0, screenAngle = 0, filtered = 0, sampleTime = 0
 const angle = () => ((screen.orientation?.angle ?? window.orientation ?? 0) + 360) % 360
 const clamp = x => Math.max(-1,Math.min(1,x))
 const radians = Math.PI/180
 const available = () => state==='on' && performance.now()-last<500 && !document.hidden
 function render(message){
  const active = state==='on'
  const waiting = state==='waiting'
  el('enable-motion').hidden = active
  el('enable-motion').disabled = waiting
  el('calibrate').hidden = !active
  el('disable-motion').hidden = state==='off'
  el('motion-done').disabled = waiting
  el('motion-done').textContent = active?'Use tilt steering':'Back to game'
  status.textContent = message
  meter()
 }
 function target(){
  if(!available())return 0
  const delta=raw-center
  // Allow two degrees of hand movement before any steering input.
  const span=32-Number(slider.value)*4
  return clamp(Math.sign(delta)*Math.max(0,Math.abs(delta)-2)/(span-2))
 }
 function meter(){
  const x=target()
  el('needle').style.left=(50+45*x)+'%'
  el('roll').style.transform='rotate('+(x*28)+'deg)'
 }
 function reset(){
  last=-Infinity
  filtered=0
  sampleTime=performance.now()
  meter()
 }
 function stop(message){
  generation++
  clearTimeout(timeout)
  window.removeEventListener('deviceorientation',read)
  state='off'
  reset()
  render(message)
 }
 function read(event){
  if(!Number.isFinite(event.beta)||!Number.isFinite(event.gamma)||document.hidden)return
  const next=angle()
  const beta=event.beta*radians, gamma=event.gamma*radians
  // Project gravity onto the screen's horizontal axis. This works at different
  // holding angles and avoids the gamma sign flip when the phone passes upright.
  raw=Math.asin(clamp(Math.sin(gamma)*Math.cos(beta)*Math.cos(next*radians)
        +Math.sin(beta)*Math.sin(next*radians)))/radians
  last=performance.now()
  if(state==='waiting'||screenAngle!==next){
   clearTimeout(timeout)
   screenAngle=next
   state='on'
   recenter()
  }
  if(panel.open)meter()
 }
 function waitForReading(){
  clearTimeout(timeout)
  state='waiting'
  reset()
  render('Hold your phone steady while the sensor centers…')
  timeout=setTimeout(()=>stop('No motion detected. Check motion access in your browser, or use touch.'),3000)
 }
 function recenter(){
  if(!available()){
   waitForReading()
   return
  }
  center=raw
  filtered=0
  sampleTime=performance.now()
  render('Centered. Tilt left or right to test the steering.')
 }
 async function enable(){
  if(!window.isSecureContext||!sensor){
   stop('Tilt is unavailable here. Open the game in Safari or Chrome on your phone, or use touch.')
   return
  }
  const current=++generation
  state='waiting'
  render('Hold your phone in your normal driving position…')
  try{
   // Safari requires this call directly inside the button's click event.
   const permission=sensor.requestPermission ? await sensor.requestPermission() : 'granted'
   if(current!==generation)return
   if(permission!=='granted')throw Error('permission')
   waitForReading()
   window.addEventListener('deviceorientation',read)
  }catch{
   if(current===generation)stop('Motion access is blocked. Allow it in your browser settings or use touch.')
  }
 }
 el('enable-motion').onclick=enable
 el('disable-motion').onclick=()=>stop('Touch steering is active.')
 el('calibrate').onclick=recenter
 el('motion-done').onclick=()=>panel.close()
 try{
  const value=Number(localStorage.getItem('rush.sensitivity'))
  if(value>=1&&value<=5)slider.value=String(value)
 }catch{}
 slider.oninput=()=>{
  try{localStorage.setItem('rush.sensitivity',slider.value)}catch{}
  meter()
 }
 for(const type of ['keydown','keyup','pointerdown','pointerup','touchstart','touchend'])
  panel.addEventListener(type,event=>event.stopPropagation())
 panel.onclose=()=>{
  if(state==='waiting')stop('Touch steering is active.')
  el('canvas').focus()
 }
 document.addEventListener('visibilitychange',reset)
 window.rushSteering={
  open(){
   panel.showModal()
   if(state==='on'&&!available())waitForReading()
   else render(state==='on'?'Tilt to test. Hold straight and tap Recenter to reset.':'Hold your phone comfortably and enable tilt. Touch always works.')
  },
  enabled(){return state==='on'},
  value(){
   const now=performance.now()
   if(!available()||panel.open){filtered=0;sampleTime=now;return 0}
   const desired=target()
   const speed=desired===0?32:15
   filtered+=(desired-filtered)*(1-Math.exp(-speed*Math.min(100,now-sampleTime)/1000))
   sampleTime=now
   return Math.abs(filtered)<.01?0:filtered
  }
 }
})()
