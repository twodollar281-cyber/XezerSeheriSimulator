export function createWorld(T, scene) {
  const materials = new Map();
  const mat = (color, roughness=.82, extra={}) => {
    const key = color+"|"+roughness;
    if (!materials.has(key)) materials.set(key,new T.MeshStandardMaterial({color,roughness,...extra}));
    return materials.get(key);
  };
  const add = (geo, material, x=0,y=0,z=0, parent=scene) => {
    const o=new T.Mesh(geo,material); o.position.set(x,y,z); o.castShadow=true; o.receiveShadow=true; parent.add(o); return o;
  };
  const box=(w,h,d,m,x,y,z,parent=scene)=>add(new T.BoxGeometry(w,h,d),m,x,y,z,parent);
  const roads=[-240,-160,-80,0,80,160,240], obstacles=[];
  const services=[["Market",40,40,"food"],["Restoran",-40,40,"food"],["Xəstəxana",120,-40,"heal"],["Polis",-120,-40,"police"],["Yanacaq",40,120,"fuel"],["Avtoservis",-120,120,"repair"]];
  const solid=(x,z,w,d)=>obstacles.push({a:x-w/2,b:x+w/2,c:z-d/2,d:z+d/2});
  const ground=mat(0x71835f), asphalt=mat(0x30383d,.96), sidewalk=mat(0xaaa69a), curb=mat(0x777b79), line=mat(0xe5dfc8,.8,{emissive:0x16140e});
  box(1200,2,1200,ground,0,-1.2,0);
  // Main street grid, sidewalks, curbs and broken centre markings.
  for(const v of roads){
    box(17,.18,560,asphalt,v,-.08,0); box(560,.18,17,asphalt,0,-.08,v);
    for(const side of [-1,1]){
      box(4,.28,560,sidewalk,v+side*11,-.01,0); box(560,.28,4,sidewalk,0,-.01,v+side*11);
      box(.45,.35,560,curb,v+side*8.65,.02,0); box(560,.35,.45,curb,0,.02,v+side*8.65);
    }
    for(let p=-260;p<260;p+=22){
      box(.22,.025,7,line,v,.025,p); box(7,.025,.22,line,p,.025,v);
    }
    // pedestrian crossings at intersections
    for(let p of [-240,-160,-80,0,80,160,240]){
      for(let k=-3;k<=3;k++){
        box(1.8,.035,8,line,v+k*2,.035,p-14);
        box(8,.035,1.8,line,p-14,.035,v+k*2);
      }
    }
  }
  const palette=[0xb7a995,0xd0c2ad,0x9babae,0xc9c8bd,0xa47d68,0x8c9c9c,0xd6c6a8,0x788b96];
  const glass=mat(0x263f50,.28,{metalness:.18});
  const frame=mat(0xddd4c4), roofMat=mat(0x4c5559), balcony=mat(0x555b5d,.65);
  let seed=94821; const rnd=()=>((seed=(seed*1664525+1013904223)>>>0)/4294967296);
  function building(x,z,w,d,h,kind="apartment"){
    const base=kind==="shop"?0x8e745d:palette[(rnd()*palette.length)|0];
    const wall=mat(base), floors=Math.max(1,Math.floor(h/3.5));
    box(w,h,d,wall,x,h/2,z); box(w+.6,.5,d+.6,roofMat,x,h+.2,z);
    box(w+.9,.32,d+.9,mat(0x5b5148),x,.18,z);
    // front facade windows and sills
    const cols=Math.max(2,Math.floor(w/5.2));
    for(let f=0;f<floors;f+=Math.max(1,Math.floor(floors/5))){
      const yy=2.1+f*3.35;
      for(let c=0;c<cols;c++){
        const xx=x-w/2+1.7+c*((w-3.4)/(cols-1));
        box(1.05,1.45,.10,glass,xx,yy,z+d/2+.06);
        box(1.22,.12,.18,frame,xx,yy-.82,z+d/2+.12);
        box(.10,1.5,.12,frame,xx-.57,yy,z+d/2+.13);
        box(.10,1.5,.12,frame,xx+.57,yy,z+d/2+.13);
        if(kind==="apartment" && f>0 && rnd()>.35){
          box(1.35,.10,.72,balcony,xx,yy-.65,z+d/2+.48);
          box(1.35,.62,.08,balcony,xx,yy-.34,z+d/2+.82);
          for(let b=-1;b<=1;b++)box(.055,.55,.06,frame,xx+b*.48,yy-.34,z+d/2+.82);
        }
      }
    }
    // side windows
    for(let f=0;f<floors;f++)for(let c=0;c<Math.max(2,Math.floor(d/6));c++){
      const zz=z-d/2+2+c*4;
      box(.08,1.25,1.1,glass,x+w/2+.05,2.2+f*3.35,zz);
    }
    // rooftop water tank / vents
    if(h>15){box(2,1.8,2,mat(0x68777a),x-w*.22,h+1.25,z);box(1,.7,1,mat(0x9a9a8d),x+w*.22,h+.8,z-d*.2)}
    solid(x,z,w+1.4,d+1.4);
  }
  // Urban blocks with a mix of apartment buildings and smaller shops.
  for(let bx=-200;bx<=200;bx+=80)for(let bz=-200;bz<=200;bz+=80){
    if(Math.abs(bx)<100&&Math.abs(bz)<100)continue;
    for(const dx of [-17,17])for(const dz of [-17,17]){
      const w=14+rnd()*5,d=14+rnd()*5,h=13+rnd()*34;
      building(bx+dx,bz+dz,w,d,h,rnd()>.78?"shop":"apartment");
    }
  }
  // Recognisable service buildings with storefront signs.
  services.forEach(([name,x,z,type],i)=>{
    const colors=[0x2f8b5b,0xb65c3c,0xe1e4df,0x345b8c,0xd59b36,0x777f83];
    box(23,7,17,mat(colors[i]),x,3.5,z); box(24,.5,18,roofMat,x,7.1,z);
    box(8,3,.18,glass,x,2.1,z-8.65);
    const c=document.createElement("canvas");c.width=512;c.height=128;
    const ctx=c.getContext("2d");ctx.fillStyle="#122b37";ctx.fillRect(0,0,512,128);
    ctx.fillStyle="#f6d28a";ctx.font="bold 48px sans-serif";ctx.textAlign="center";ctx.fillText(name,256,82);
    const sign=new T.Sprite(new T.SpriteMaterial({map:new T.CanvasTexture(c)}));sign.position.set(x,8.8,z-9);sign.scale.set(18,4,1);scene.add(sign);
    solid(x,z,24,18);
  });
  // Street lights at regular intervals.
  const lampMetal=mat(0x333b40,.48), lampGlow=mat(0xffe2a0,.3,{emissive:0xffc56a,emissiveIntensity:.6});
  for(let v=-240;v<=240;v+=80)for(let p=-220;p<=220;p+=110)for(const side of [-1,1]){
    const x=v+side*13,z=p;
    box(.22,5,.22,lampMetal,x,2.5,z); box(1.8,.16,.22,lampMetal,x+side*.7,5,z);
    add(new T.SphereGeometry(.18,8,8),lampGlow,x+side*1.45,4.9,z);
  }
  // Benches and bins on selected pavements.
  for(let i=0;i<20;i++){
    const x=-220+(i%10)*48,z=(i<10?-17:17);
    box(3,.18,.8,mat(0x765035),x,.75,z);box(.18,.7,.18,lampMetal,x-1.25,.38,z);box(.18,.7,.18,lampMetal,x+1.25,.38,z);
    box(.9,1.3,.9,mat(0x52635b),x+8,.65,z+2);
  }
  // Trees with trunks, layered foliage, varied scale.
  const trunk=mat(0x60452e), leaves=[0x397548,0x4a8150,0x577f43,0x6a8a4b].map(c=>mat(c));
  for(let i=0;i<190;i++){
    const x=(rnd()-.5)*900,z=(rnd()-.5)*850;
    if(Math.abs(x)<275&&Math.abs(z)<275)continue;
    const h=2.8+rnd()*1.8,r=.9+rnd()*.8;
    box(.38,h,.38,trunk,x,h/2,z);
    add(new T.IcosahedronGeometry(r*1.5,1),leaves[(rnd()*leaves.length)|0],x,h+r*.75,z);
    add(new T.IcosahedronGeometry(r,1),leaves[(rnd()*leaves.length)|0],x-r*.45,h+r*.35,z+.25);
  }
  // Waterfront, promenade and railings.
  const sea=mat(0x267d9b,.25,{metalness:.1});
  const water=add(new T.PlaneGeometry(1500,260),sea,0,-.18,590);water.rotation.x=-Math.PI/2;
  box(1500,.25,14,mat(0xb8ad91),0,.05,455);
  for(let x=-500;x<=500;x+=12){box(.12,1.1,.12,lampMetal,x,.65,449)}
  box(1500,.12,.12,mat(0xddd5c0),0,1.1,449);
  // Small village houses beyond the city grid.
  for(let i=0;i<18;i++){
    const x=-390+(i%6)*28,z=-330+Math.floor(i/6)*28;
    const wall=mat([0xd6c4a5,0xb4b8ae,0xc99b78][i%3]);
    box(12,5,10,wall,x,2.5,z);box(13,1,11,mat(0x654d3e),x,5.5,z);
    const roof=add(new T.ConeGeometry(8.8,3.4,4),mat(0x8b5140),x,7.5,z);roof.rotation.y=Math.PI/4;
    box(2.2,3,.15,mat(0x503c30),x,1.5,z-5.1);
    solid(x,z,13,11);
  }

  // Compact enterable interiors are placed in a separate interior zone.
  const interiors=[];
  services.forEach(([name,x,z,type],i)=>{
    const room=new T.Group();room.position.set(700+(i%3)*34,0,700+Math.floor(i/3)*34);scene.add(room);
    const floor=mat(0x756a58),insideWall=mat([0xd5c5a7,0xc9d2d0,0xb7c2c7,0xcab49a,0x8c9698,0xaaa9a0][i]),wood=mat(0x654b36),shelf=mat(0x4b5554),lamp=mat(0xffdf9a,.35,{emissive:0xffcf75,emissiveIntensity:.7});
    box(18,.35,16,floor,0,-.1,0,room);
    box(18,5,.35,insideWall,0,2.4,-8,room);box(.35,5,16,insideWall,-9,2.4,0,room);box(.35,5,16,insideWall,9,2.4,0,room);
    box(18,5,.35,insideWall,0,2.4,8,room);
    box(18,.3,16,mat(0x3b4144),0,5,0,room);
    // Front entrance gap with a visible door frame.
    box(.25,3.5,.25,wood,-2,1.7,7.7,room);box(.25,3.5,.25,wood,2,1.7,7.7,room);box(4.2,.22,.25,wood,0,3.45,7.7,room);
    for(let k=0;k<3;k++){box(5,.35,1.1,shelf,-5.2,1.0+k*.85,-4+k*.7,room);box(5,.35,1.1,shelf,5.2,1.0+k*.85,-4+k*.7,room)}
    box(4,.9,1.5,wood,0,.45,-2,room);box(4.2,.12,1.7,mat(0x9a7956),0,.95,-2,room);
    box(.35,.35,.35,lamp,0,4.55,0,room);
    const signCanvas=document.createElement("canvas");signCanvas.width=512;signCanvas.height=128;
    const ctx=signCanvas.getContext("2d");ctx.fillStyle="#102c38";ctx.fillRect(0,0,512,128);ctx.fillStyle="#f3d59a";ctx.font="bold 54px sans-serif";ctx.textAlign="center";ctx.fillText(name.toUpperCase(),256,82);
    const sign=new T.Sprite(new T.SpriteMaterial({map:new T.CanvasTexture(signCanvas)}));sign.position.set(0,3.8,-7.7);sign.scale.set(7,1.8,1);room.add(sign);
    room.visible=false;interiors.push({group:room,name,x:room.position.x,z:room.position.z,service:[x,z,type]});
  });
  return {roads,obstacles,services,interiors};
}