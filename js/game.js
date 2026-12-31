(() => {
  "use strict";
  const state = { ready:false, running:false, keys:new Set(), yaw:0, pitch:.22, speed:0, money:500, last:0, player:null, camera:null, scene:null, renderer:null, car:null, inCar:false };
  const $ = id => document.getElementById(id);
  const fail = message => { const el=$("error"); el.hidden=false; el.textContent=message; $("loading").hidden=true; };
  function material(color,roughness=.82){return new THREE.MeshStandardMaterial({color,roughness});}
  function addBox(scene,w,h,d,mat,x,y,z){const m=new THREE.Mesh(new THREE.BoxGeometry(w,h,d),mat);m.position.set(x,y,z);m.castShadow=true;m.receiveShadow=true;scene.add(m);return m;}
  function makeBuilding(scene,x,z,w,d,h,index){
    const colors=[0x9eacb1,0xc6b7a0,0x8c9da6,0xb7a9a0,0x6d8994];
    const body=addBox(scene,w,h,d,material(colors[index%colors.length]),x,h/2,z);
    const rows=Math.max(2,Math.floor(h/4)),cols=Math.max(2,Math.floor(w/3));
    const glass=material(0x233e4d,.35);
    for(let r=0;r<rows;r++)for(let c=0;c<cols;c++){
      const wx=x-w/2+(c+.5)*w/cols,wy=2+r*3.1;
      if(wy<h-.8){addBox(scene,.85,1.25,.08,glass,wx,wy,z+d/2+.045);addBox(scene,.85,1.25,.08,glass,wx,wy,z-d/2-.045);}
    }
    body.userData.building=true;
  }
  function init(){
    if(!window.THREE){fail("3D mühərrik yüklənmədi. İnternet bağlantısını yoxla və səhifəni yenilə.");return;}
    try{
      const scene=new THREE.Scene();scene.background=new THREE.Color(0x9dbdce);scene.fog=new THREE.Fog(0x9dbdce,180,850);
      const camera=new THREE.PerspectiveCamera(65,innerWidth/innerHeight,.1,1200);
      const renderer=new THREE.WebGLRenderer({antialias:true,powerPreference:"high-performance"});
      renderer.setPixelRatio(Math.min(devicePixelRatio,1.7));renderer.setSize(innerWidth,innerHeight);renderer.shadowMap.enabled=true;renderer.shadowMap.type=THREE.PCFSoftShadowMap;renderer.outputEncoding=THREE.sRGBEncoding;document.body.prepend(renderer.domElement);
      scene.add(new THREE.HemisphereLight(0xd9efff,0x59634c,1.15));
      const sun=new THREE.DirectionalLight(0xffe2b4,2);sun.position.set(-120,180,90);sun.castShadow=true;sun.shadow.mapSize.set(1024,1024);scene.add(sun);
      const ground=addBox(scene,1100,2,1100,material(0x647d58),0,-1.2,0);ground.receiveShadow=true;
      const road=material(0x343b40),sidewalk=material(0xb4afa3),line=material(0xe6c96e);
      const roads=[-240,-160,-80,0,80,160,240];
      for(const v of roads){
        addBox(scene,15,.12,540,road,v,.02,0);addBox(scene,540,.12,15,road,0,.025,v);
        addBox(scene,1,.04,520,line,v,.1,0);addBox(scene,520,.04,1,line,0,.1,v);
        addBox(scene,23,.2,540,sidewalk,v-19,.03,0);addBox(scene,23,.2,540,sidewalk,v+19,.03,0);
        addBox(scene,540,.2,23,sidewalk,0,.03,v-19);addBox(scene,540,.2,23,sidewalk,0,.03,v+19);
      }
      let seed=9817;const rand=()=>{seed=(seed*1664525+1013904223)>>>0;return seed/4294967296;};
      let n=0;
      for(let x=-300;x<=300;x+=40)for(let z=-300;z<=300;z+=40){
        if(Math.abs(x%80)<1||Math.abs(z%80)<1||rand()<.18)continue;
        const w=17+rand()*10,d=17+rand()*10,h=12+rand()*43;makeBuilding(scene,x+(rand()-.5)*8,z+(rand()-.5)*8,w,d,h,n++);
      }
      const sea=new THREE.Mesh(new THREE.PlaneGeometry(1100,180),new THREE.MeshStandardMaterial({color:0x267e9f,metalness:.28,roughness:.24}));sea.rotation.x=-Math.PI/2;sea.position.set(0,-.1,390);scene.add(sea);
      const player=new THREE.Group();const skin=material(0xc88e69),shirt=material(0x263d59),pants=material(0x252b35);
      const torso=new THREE.Mesh(new THREE.CapsuleGeometry(.42,.65,4,8),shirt);torso.position.y=1.25;player.add(torso);
      const head=new THREE.Mesh(new THREE.SphereGeometry(.29,16,12),skin);head.position.y=2.05;player.add(head);
      const legGeo=new THREE.CylinderGeometry(.13,.16,.8,8);for(const x of [-.2,.2]){const leg=new THREE.Mesh(legGeo,pants);leg.position.set(x,.42,0);player.add(leg);}
      player.position.set(0,0,24);scene.add(player);
      const car=new THREE.Group(),paint=new THREE.MeshPhysicalMaterial({color:0xb52f28,metalness:.55,roughness:.28,clearcoat:1});
      addBox(car,4.2,1.05,2.1,paint,0,.85,0);addBox(car,2.25,.85,1.8,material(0x203746,.25),-.15,1.72,0);
      const wheelMat=material(0x151719);for(const x of [-1.35,1.35])for(const z of [-1.12,1.12]){const wheel=new THREE.Mesh(new THREE.CylinderGeometry(.48,.48,.28,16),wheelMat);wheel.rotation.z=Math.PI/2;wheel.position.set(x,.48,z);car.add(wheel);}
      car.position.set(12,0,24);scene.add(car);
      state.scene=scene;state.camera=camera;state.renderer=renderer;state.player=player;state.car=car;state.ready=true;
      let lookPointer=null,lastX=0,lastY=0;
      renderer.domElement.addEventListener("pointerdown",e=>{lookPointer=e.pointerId;lastX=e.clientX;lastY=e.clientY;renderer.domElement.setPointerCapture(e.pointerId);});
      renderer.domElement.addEventListener("pointermove",e=>{if(lookPointer!==e.pointerId||!state.running)return;state.yaw-=(e.clientX-lastX)*.006;state.pitch=THREE.MathUtils.clamp(state.pitch+(e.clientY-lastY)*.004,-.15,.8);lastX=e.clientX;lastY=e.clientY;});
      const stopLook=e=>{if(lookPointer===e.pointerId)lookPointer=null;};
      renderer.domElement.addEventListener("pointerup",stopLook);renderer.domElement.addEventListener("pointercancel",stopLook);
      $("loading").hidden=true;resize();renderer.setAnimationLoop(frame);
    }catch(err){console.error(err);fail("Oyun başladılmadı: "+(err?.message||String(err)));}
  }
  function resize(){if(!state.ready)return;state.camera.aspect=innerWidth/innerHeight;state.camera.updateProjectionMatrix();state.renderer.setSize(innerWidth,innerHeight);}
  function frame(now){
    if(!state.ready)return;const dt=Math.min(.04,(now-(state.last||now))/1000);state.last=now;
    if(state.running){
      const p=state.inCar?state.car:state.player;
      if(state.keys.has("ArrowLeft"))state.yaw+=2*dt;if(state.keys.has("ArrowRight"))state.yaw-=2*dt;
      const forward=(state.keys.has("KeyW")||state.keys.has("ArrowUp")?1:0)-(state.keys.has("KeyS")||state.keys.has("ArrowDown")?1:0);
      const side=(state.keys.has("KeyA")?1:0)-(state.keys.has("KeyD")?1:0);
      if(state.inCar){state.speed=THREE.MathUtils.clamp(state.speed+forward*20*dt,-12,30);state.speed*=Math.pow(.985,dt*60);p.rotation.y=state.yaw;p.position.x-=Math.sin(state.yaw)*state.speed*dt;p.position.z-=Math.cos(state.yaw)*state.speed*dt;}
      else{const move=8*dt;p.position.x+=(-Math.sin(state.yaw)*forward+Math.cos(state.yaw)*side)*move;p.position.z+=(-Math.cos(state.yaw)*forward-Math.sin(state.yaw)*side)*move;p.rotation.y=state.yaw;}
      const target=new THREE.Vector3(p.position.x+Math.sin(state.yaw)*8,2.2,p.position.z+Math.cos(state.yaw)*8);
      const desired=new THREE.Vector3(p.position.x+Math.sin(state.yaw)*8,4.5+state.pitch*4,p.position.z+Math.cos(state.yaw)*8);
      state.camera.position.lerp(desired,.12);state.camera.lookAt(target);
    }
    state.renderer.render(state.scene,state.camera);
  }
  function start(){if(!state.ready)return;state.running=true;$("menu").hidden=true;$("hud").hidden=false;$("hint").textContent="WASD — hərəkət · F — maşına min / düş · Siçan — kamera";}
  function toggleCar(){if(!state.running)return;const p=state.player,c=state.car;if(state.inCar){p.position.set(c.position.x+3,0,c.position.z);p.visible=true;state.inCar=false;}else if(p.position.distanceTo(c.position)<5){state.inCar=true;p.visible=false;state.speed=0;}else $("hint").textContent="Maşına minmək üçün ona yaxınlaş.";}
  function pause(){state.running=false;$("menu").hidden=false;$("hud").hidden=true;$("play").textContent="DAVAM ET";}
  window.XezerGame={start,pause,toggleCar,keyDown:k=>state.keys.add(k),keyUp:k=>state.keys.delete(k)};
  addEventListener("resize",resize);addEventListener("keydown",e=>{state.keys.add(e.code);if(e.code==="KeyF")toggleCar();if(e.code==="Escape")pause();});addEventListener("keyup",e=>state.keys.delete(e.code));
  init();
})();