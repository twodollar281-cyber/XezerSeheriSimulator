import {createWorld} from "./world.js";
import {createActors} from "./actors.js";

const T=window.THREE, $=id=>document.getElementById(id);
const state={run:false,keys:new Set(),yaw:0,pitch:.25,money:500,energy:100,clock:.35,job:0,step:0,car:null,last:performance.now(),crashCooldown:0,firstPerson:false,inside:null,wanted:0,policeFlash:0};
let scene,cam,ren,world,actors,light,hemi,marker,weatherRain;
const jobs=[
 {n:"Kuryer",pay:180,steps:[["Marketə get",40,40],["Xəstəxanaya çatdır",120,-40]]},
 {n:"Taksi",pay:320,steps:[["Restoranın yanına get",-40,40],["Dağlıca kəndinə sərnişin apar",-350,-280,true]]},
 {n:"Mexanik",pay:260,steps:[["Avtoservisdən hissə götür",-120,120],["Maşına çat",-200,120]]}
];
function say(t){$("hint").textContent=t}
function blocked(x,z,r=1){if(state.inside)return Math.abs(x-state.inside.x)>7.5||Math.abs(z-state.inside.z)>6.5;return Math.abs(x)>475||z< -470||z>430||world.obstacles.some(o=>x>o.a-r&&x<o.b+r&&z>o.c-r&&z<o.d+r)}
function district(x,z){
 if(x < -275 && z < -245)return "Dağlıca kəndi";
 if(z>380)return "Xəzər sahili";
 if(x>100&&z>100)return "Şərq yaşayış massivi";
 if(x< -100&&z>100)return "Sənaye məhəlləsi";
 if(x>100&&z< -100)return "Yeni şəhər";
 if(x< -100&&z< -100)return "Köhnə məhəllə";
 return "Şəhər mərkəzi";
}
function start(){state.run=true;$("menu").hidden=true;$("hud").hidden=false;say("Xəzər şəhərinə xoş gəldin!")}
function pause(){state.run=false;$("menu").hidden=false;$("hud").hidden=true;$("play").textContent="DAVAM ET";state.keys.clear()}
function near(a,b,r){return Math.hypot(a.x-b.x,a.z-b.z)<r}
function interact(){
 const p=actors.player.position;
 if(state.inside){state.inside.group.visible=false;p.set(0,0,25);state.inside=null;say("Binadan çıxdın.");return}
 if(!state.car){
  const room=world.interiors.find(v=>Math.hypot(p.x-v.service[0],p.z-v.service[1])<17);
  if(room){state.inside=room;room.group.visible=true;p.set(room.x,0,room.z+2);state.yaw=Math.PI;say(room.name+" interyerinə daxil oldun. E — çıxış.");return}
 }
 const s=world.services.find(v=>near(p,{x:v[1],z:v[2]},14));
 if(s){const type=s[3];if(type==="food"){if(state.money<10)return say("10 ₼ lazımdır");state.money-=10;state.energy=100;say("Yemək aldın −10 ₼")}
 else if(type==="fuel"&&state.car){if(state.money<20)return say("20 ₼ lazımdır");state.money-=20;state.car.fuel=100;say("Yanacaq dolduruldu")}
 else if(type==="repair"&&state.car){if(state.money<30)return say("30 ₼ lazımdır");state.money-=30;state.car.hp=100;say("Avtomobil təmir edildi")}
 else say(type==="heal"?"Sağlamlığın bərpa olundu":"Polis məntəqəsi");return}
 const n=actors.npcs.find(n=>n.g.position.distanceTo(p)<4);
 say(n?["Salam! Şəhərdə hər şey qaydasındadır.","Sahil tərəfə getsən gözəl mənzərə var.","Bu gün küçələrdə xeyli maşın var."][Math.random()*3|0]:"Yaxınlıqda heç kim yoxdur.");
}
function vehicle(){
 const p=actors.player;
 if(state.car){if(Math.abs(state.car.speed)>1.2)return say("Maşından düşmək üçün tam dayan");p.position.set(state.car.g.position.x+3,0,state.car.g.position.z);p.visible=true;state.car.cabin.visible=false;state.firstPerson=false;state.car.speed=0;state.car=null;say("Avtomobildən düşdün");return}
 const c=actors.parked.filter(c=>c.g.position.distanceTo(p.position)<6).sort((a,b)=>a.g.position.distanceTo(p.position)-b.g.position.distanceTo(p.position))[0];
 if(!c)return say("Yaxınlıqda park edilmiş maşın yoxdur");state.car=c;state.yaw=c.g.rotation.y;p.visible=false;c.cabin.visible=state.firstPerson;say("Mühərrik işə düşdü. V — kamera görünüşünü dəyiş.");
}
function action(k){if(k==="KeyP"||k==="Escape")return pause();if(!state.run)return;if(k==="KeyF")vehicle();if(k==="KeyE")interact();if(k==="KeyV"&&state.car){state.firstPerson=!state.firstPerson;state.car.cabin.visible=state.firstPerson;say(state.firstPerson?"Birinci şəxs kamera":"Üçüncü şəxs kamera")} }
function hitVehicle(c,other){
 const dx=c.g.position.x-other.g.position.x,dz=c.g.position.z-other.g.position.z;
 if(Math.hypot(dx,dz)<3.25&&state.crashCooldown<=0){
  const impact=Math.max(5,Math.abs(c.speed)*1.6);c.hp=Math.max(0,c.hp-impact);c.speed*=-.28;
  state.crashCooldown=1.1;state.wanted=Math.min(3,state.wanted+1);say("Toqquşma! Avtomobil zədə aldı. Polis xəbər tutdu.");
 }
}
function init(){
 try{
  scene=new T.Scene();scene.background=new T.Color(0x91bdd4);scene.fog=new T.Fog(0x91bdd4,100,760);
  cam=new T.PerspectiveCamera(62,1,.15,1250);
  ren=new T.WebGLRenderer({antialias:true,powerPreference:"high-performance"});
  ren.shadowMap.enabled=true;ren.shadowMap.type=T.PCFSoftShadowMap;ren.outputEncoding=T.sRGBEncoding;ren.toneMapping=T.ACESFilmicToneMapping;ren.toneMappingExposure=1.08;
  document.body.prepend(ren.domElement);
  hemi=new T.HemisphereLight(0xd4edff,0x586344,.9);scene.add(hemi);
  light=new T.DirectionalLight(0xffe5c0,1.5);light.position.set(-100,170,100);light.castShadow=true;
  light.shadow.mapSize.set(1024,1024);light.shadow.camera.left=-180;light.shadow.camera.right=180;light.shadow.camera.top=180;light.shadow.camera.bottom=-180;scene.add(light);
  world=createWorld(T,scene);actors=createActors(T,scene);
  marker=new T.Mesh(new T.ConeGeometry(1.4,4,12),new T.MeshBasicMaterial({color:0xffc451}));marker.position.y=14;scene.add(marker);
  const gems=[];for(let i=0;i<5;i++){const g=new T.Mesh(new T.OctahedronGeometry(1),new T.MeshStandardMaterial({color:0x58e4ed,emissive:0x155866}));g.position.set([-300,280,340,-360,100][i],2,[-180,-260,250,180,300][i]);scene.add(g);gems.push(g)}state.gems=gems;
  const pts=[];for(let i=0;i<1000;i++)pts.push((Math.random()-.5)*800,Math.random()*35,(Math.random()-.5)*800);
  const geo=new T.BufferGeometry();geo.setAttribute("position",new T.Float32BufferAttribute(pts,3));weatherRain=new T.Points(geo,new T.PointsMaterial({color:0xc8e5f4,size:.2}));weatherRain.visible=false;scene.add(weatherRain);
  $("loading").hidden=true;resize();ren.setAnimationLoop(frame);
 }catch(e){console.error(e);$("error").hidden=false;$("error").textContent="Oyun xətası: "+e.message}
}
function resize(){if(!ren)return;ren.setPixelRatio(Math.min(devicePixelRatio,Number($("quality").value),1.65));ren.setSize(innerWidth,innerHeight);cam.aspect=innerWidth/innerHeight;cam.updateProjectionMatrix()}
function frame(now){
 const dt=Math.min(.05,(now-state.last)/1000);state.last=now;state.crashCooldown=Math.max(0,state.crashCooldown-dt);
 const p=state.car?state.car.g:actors.player;
 if(state.run){
  const forward=(state.keys.has("KeyW")?1:0)-(state.keys.has("KeyS")?1:0);
  const steer=(state.keys.has("KeyA")?1:0)-(state.keys.has("KeyD")?1:0);
  if(state.car){
   const c=state.car;let speed=c.speed;
   if(forward>0)speed+= (speed<0?28:13)*dt;
   if(forward<0)speed+= (speed>0?-31:-8)*dt;
   if(state.keys.has("Space"))speed*=Math.pow(.78,dt*60);else speed*=Math.pow(.992,dt*60);
   speed=T.MathUtils.clamp(speed,-8,c.fuel>0&&c.hp>0?27*(c.hp/100):0);
   const steerPower=T.MathUtils.clamp(Math.abs(speed)*.075,0,1.55);
   state.yaw+=steer*steerPower*dt*(speed>=0?1:-1);
   const nx=p.position.x-Math.sin(state.yaw)*speed*dt,nz=p.position.z-Math.cos(state.yaw)*speed*dt;
   let collision=blocked(nx,nz,2.2);
   if(!collision){
    for(const traffic of actors.traffic){if(traffic.car.g.position.distanceTo(new T.Vector3(nx,0,nz))<3.2){collision=true;break}}
    for(const parked of actors.parked){if(parked!==c&&parked.g.position.distanceTo(new T.Vector3(nx,0,nz))<3.2){collision=true;break}}
   }
   if(collision){
    if(Math.abs(speed)>3&&state.crashCooldown<=0){c.hp=Math.max(0,c.hp-Math.abs(speed)*.85);say("Sərt toqquşma! Zədə "+Math.round(100-c.hp)+"%. Avtoservisdə təmir et.");state.crashCooldown=.8}
    speed*=-.18;
   }else p.position.set(nx,0,nz);
   c.speed=speed;c.g.rotation.y=state.yaw;c.fuel=Math.max(0,c.fuel-Math.abs(speed)*dt*.018);
   c.wheels.forEach(w=>w.rotation.x-=speed*dt*1.5);
   if(c.hp<35&&Math.random()<dt*2)say("Maşın ciddi zədələnib — avtoservisə get!");
  }else{
   const length=Math.hypot(forward,steer);
   if(length){const sprint=state.keys.has("ShiftLeft")&&state.energy>0,sp=sprint?8:3.5,angle=state.yaw+Math.atan2(steer,forward),nx=p.position.x+Math.sin(angle)*sp*dt,nz=p.position.z+Math.cos(angle)*sp*dt;
    if(!blocked(nx,p.position.z,.5))p.position.x=nx;if(!blocked(p.position.x,nz,.5))p.position.z=nz;
    p.rotation.y=angle;if(sprint)state.energy=Math.max(0,state.energy-dt*2.4);
   }else state.energy=Math.min(100,state.energy+dt*2.2);
  }
  actors.npcs.forEach(n=>{
   n.phase+=dt*(n.wait>0?.7:n.speed*3.1);
   n.limbs.forEach((limb,i)=>{limb.rotation.x=Math.sin(n.phase+(i%2)*Math.PI)* (n.wait>0?.035:.42)});
   if(n.wait>0){n.wait-=dt;return}
   const axis=n.axis;n.g.position[axis]+=n.dir*n.speed*dt;
   if(Math.abs(n.g.position[axis]-n.origin)>20){n.dir*=-1;n.wait=.6+Math.random()*1.5}
   n.g.rotation.y=axis==="x"?(n.dir>0?Math.PI/2:-Math.PI/2):(n.dir>0?0:Math.PI);
  });
  actors.traffic.forEach(t=>{
   const g=t.car.g,axis=t.axis,nx=g.position.x+(axis==="x"?t.dir*t.speed*dt:0),nz=g.position.z+(axis==="z"?t.dir*t.speed*dt:0);
   if(!blocked(nx,nz,2)&&Math.abs(nx)<250&&Math.abs(nz)<250)g.position.set(nx,0,nz);else t.dir*=-1;
   g.rotation.y=axis==="x"?(t.dir>0?Math.PI/2:-Math.PI/2):(t.dir>0?0:Math.PI);
   t.car.wheels.forEach(w=>w.rotation.x+=dt*4);g.visible=g.position.distanceTo(p.position)<300;
   if(state.car)hitVehicle(state.car,t.car);
  });
  const job=jobs[state.job],step=job.steps[state.step],distance=Math.hypot(p.position.x-step[1],p.position.z-step[2]);
  marker.position.set(step[1],14,step[2]);marker.visible=true;
  $("job-text").textContent=job.n+" · "+step[0]+" · "+Math.round(distance)+" m";
  if(!state.inside&&distance<9&&(!step[3]||state.car)){state.step++;if(state.step===job.steps.length){state.money+=job.pay;say(job.n+" işi tamamlandı! +"+job.pay+" ₼");state.job=(state.job+1)%jobs.length;state.step=0}else say("Mərhələ tamamlandı! Növbəti yerə get.")}
  state.clock=(state.clock+dt/360)%1;
  const mode=$("weather").value,weather=mode==="auto"?Math.floor(performance.now()/90000)%3:Number(mode),day=Math.max(.12,Math.sin(state.clock*6.28-1)*.5+.5);
  scene.background.set(weather===2?0x71828c:0x91bdd4).lerp(new T.Color(0x15283d),1-day);scene.fog.color.copy(scene.background);scene.fog.far=weather===2?180:weather===1?350:750;
  light.intensity=day*(weather===1?.7:1.7);hemi.intensity=.3+day*.7;weatherRain.visible=weather===1;weatherRain.position.copy(p.position);
  state.gems.forEach(g=>{g.rotation.y+=dt*1.4;if(g.visible&&g.position.distanceTo(actors.player.position)<5){g.visible=false;state.money+=100;say("Gizli daş tapıldı! +100 ₼")}});
  $("balance").textContent=state.money+" ₼";$("energy").textContent="Enerji "+Math.round(state.energy)+"%";
  $("clock").textContent=String(state.clock*24|0).padStart(2,"0")+":"+String(state.clock*1440%60|0).padStart(2,"0");
  $("vehicle-info").textContent=state.car?"Sürət "+Math.round(Math.abs(state.car.speed)*3.6)+" km/s · Yanacaq "+state.car.fuel.toFixed(0)+"% · Zədə "+(100-state.car.hp|0)+"%"+(state.wanted?" · POLİS "+state.wanted:""):(state.wanted?"POLİS TƏQİBİ · "+state.wanted:"");
  $("district-text").textContent=state.inside?state.inside.name:district(p.position.x,p.position.z);drawMap();
 }
 if(state.car&&state.firstPerson){
  const c=state.car.g,offset=new T.Vector3(0,2.05,-.38).applyAxisAngle(new T.Vector3(0,1,0),state.yaw);
  cam.position.lerp(new T.Vector3(c.position.x+offset.x,c.position.y+offset.y,c.position.z+offset.z),.28);
  cam.rotation.order="YXZ";cam.rotation.set(state.pitch,state.yaw,0);
 }else{
  const target=new T.Vector3(p.position.x-Math.sin(state.yaw)*(state.car?12:7),4+state.pitch*7,p.position.z-Math.cos(state.yaw)*(state.car?12:7));
  cam.position.lerp(target,.12);cam.lookAt(p.position.x,1.3,p.position.z);
 }
 // Police pursuit activates after a traffic collision; officers follow the player.
 const cop=actors.police,pg=cop.g,playerPos=state.car?state.car.g.position:actors.player.position;
 if(state.wanted>0&&!state.inside){
  const dx=playerPos.x-pg.position.x,dz=playerPos.z-pg.position.z,dist=Math.hypot(dx,dz),ang=Math.atan2(-dx,-dz);
  if(dist>8){pg.position.x+=dx/dist*dt*(9+state.wanted*2);pg.position.z+=dz/dist*dt*(9+state.wanted*2);pg.rotation.y=ang}
  state.policeFlash+=dt*9;cop.g.children.forEach(ch=>{if(ch.material===undefined)return;if(ch.position.y>2.1)ch.material.emissiveIntensity=.4+Math.abs(Math.sin(state.policeFlash))*2});
  if(dist<7&&state.car){state.car.speed*=.94;say("POLİS TƏQİBİ! Uzaqlaş və toqquşmalardan qaç.");}
  if(dist>180)state.wanted=0;
  pg.visible=true;
 }else{pg.visible=false;if(!state.inside)pg.position.set(185,0,185)}
 ren.render(scene,cam);
}
function drawMap(){
 const c=$("map").getContext("2d"),p=state.car?state.car.g.position:actors.player.position;
 c.clearRect(0,0,220,220);c.fillStyle="#203a45";c.fillRect(0,0,220,220);c.save();c.translate(110,110);c.scale(.32,.32);c.translate(-p.x,-p.z);
 c.fillStyle="#87969a";world.roads.forEach(v=>{c.fillRect(v-7,-260,14,520);c.fillRect(-260,v-7,520,14)});
 world.services.forEach(v=>{c.fillStyle="#ffd071";c.fillRect(v[1]-5,v[2]-5,10,10)});
 c.fillStyle="#61e5f0";c.beginPath();c.arc(p.x,p.z,10,0,7);c.fill();c.restore();
}
window.XezerGame={start,pause,keyDown:k=>state.keys.add(k),keyUp:k=>state.keys.delete(k)};
addEventListener("keydown",e=>{state.keys.add(e.code);if(!e.repeat)action(e.code)});
addEventListener("keyup",e=>state.keys.delete(e.code));addEventListener("resize",resize);
$("play").onclick=start;$("pause").onclick=pause;$("quality").onchange=resize;
document.querySelectorAll("[data-key]").forEach(b=>{
 const k=b.dataset.key;
 b.onpointerdown=e=>{e.preventDefault();b.setPointerCapture(e.pointerId);state.keys.add(k);b.classList.add("pressed");action(k);if(navigator.vibrate)navigator.vibrate(k==="KeyE"||k==="KeyF"?18:8)};
 const release=()=>{state.keys.delete(k);b.classList.remove("pressed")};
 b.onpointerup=b.onpointercancel=b.onlostpointercapture=release;
});
const joy=$("joystick"),knob=$("joystick-knob");
if(joy&&knob){
 let joyPointer=null;
 const clearJoy=()=>{joyPointer=null;knob.style.transform="translate(0px,0px)";["KeyW","KeyA","KeyS","KeyD"].forEach(k=>state.keys.delete(k))};
 joy.onpointerdown=e=>{e.preventDefault();joyPointer=e.pointerId;joy.setPointerCapture(e.pointerId);moveJoy(e);if(navigator.vibrate)navigator.vibrate(6)};
 function moveJoy(e){
  if(joyPointer!==e.pointerId)return;
  const r=joy.getBoundingClientRect(),cx=r.left+r.width/2,cy=r.top+r.height/2,dx=e.clientX-cx,dy=e.clientY-cy,limit=r.width*.34,len=Math.hypot(dx,dy),scale=len>limit?limit/len:1,x=dx*scale,y=dy*scale;
  knob.style.transform="translate("+x+"px,"+y+"px)";
  const dead=13,ax=Math.abs(dx),ay=Math.abs(dy);
  [["KeyA",dx< -dead],["KeyD",dx>dead],["KeyW",dy< -dead],["KeyS",dy>dead]].forEach(([k,on])=>on?state.keys.add(k):state.keys.delete(k));
 }
 joy.onpointermove=moveJoy;joy.onpointerup=clearJoy;joy.onpointercancel=clearJoy;joy.onlostpointercapture=clearJoy;
}
let look=null,lx=0,ly=0;
addEventListener("pointerdown",e=>{if(e.target===ren?.domElement){look=e.pointerId;lx=e.clientX;ly=e.clientY}});
addEventListener("pointermove",e=>{if(look===e.pointerId&&state.run){state.yaw-=(e.clientX-lx)*.006;state.pitch=T.MathUtils.clamp(state.pitch+(e.clientY-ly)*.004,-.1,.8);lx=e.clientX;ly=e.clientY}});
addEventListener("pointerup",()=>look=null);init();