export function createWorld(T,s){
 const mat=c=>new T.MeshStandardMaterial({color:c,roughness:.8}),box=(w,h,d,m,x,y,z)=>{let o=new T.Mesh(new T.BoxGeometry(w,h,d),m);o.position.set(x,y,z);o.castShadow=true;s.add(o);return o};
 const roads=[-240,-160,-80,0,80,160,240],obstacles=[],services=[["Market",40,40,"food"],["Restoran",-40,40,"food"],["Xəstəxana",120,-40,"heal"],["Polis",-120,-40,"police"],["Yanacaq",40,120,"fuel"],["Avtoservis",-120,120,"repair"]];
 const solid=(x,z,w,d)=>obstacles.push({a:x-w/2,b:x+w/2,c:z-d/2,d:z+d/2});
 box(1100,2,1100,mat(0x607b56),0,-1,0);for(const v of roads){box(15,.15,540,mat(0x373c41),v,0,0);box(540,.15,15,mat(0x373c41),0,0,v);box(5,.15,540,mat(0xb5afa4),v-11,.05,0);box(5,.15,540,mat(0xb5afa4),v+11,.05,0)}
 let seed=12345;const rnd=()=>((seed=(seed*1664525+1013904223)>>>0)/4294967296),colors=[0x9eafb8,0xd0bea8,0x986b5c,0xd9d8d1,0x52758a];
 function building(x,z,w,d,h){box(w,h,d,mat(colors[rnd()*colors.length|0]),x,h/2,z);box(w+1,.5,d+1,mat(0x515a60),x,h,z);solid(x,z,w+1,d+1);for(let y=3;y<h-1;y+=4)for(let xx=-w/2+2;xx<w/2-1;xx+=4)box(1.2,1.5,.08,mat(0x294a5d),x+xx,y,z+d/2+.05)}
 for(let x=-220;x<=220;x+=80)for(let z=-220;z<=220;z+=80)if(Math.abs(x)>120||Math.abs(z)>120)for(let dx of[-17,17])for(let dz of[-17,17])building(x+dx,z+dz,17+rnd()*7,17+rnd()*7,18+rnd()*50);
 services.forEach(([n,x,z,t],i)=>{box(22,7,16,mat([0x2e9d63,0xc4562f,0xf2f2f2,0x2e57a8,0xe0a21b,0x7d8790][i]),x,3.5,z);solid(x,z,22,16);let c=document.createElement("canvas");c.width=256;c.height=64;let g=c.getContext("2d");g.fillStyle="#102a38";g.fillRect(0,0,256,64);g.fillStyle="#ffd071";g.font="bold 26px sans-serif";g.textAlign="center";g.fillText(n,128,42);let sp=new T.Sprite(new T.SpriteMaterial({map:new T.CanvasTexture(c)}));sp.position.set(x,10,z);sp.scale.set(14,3.5,1);s.add(sp)});
 for(let i=0;i<450;i++){let x=(rnd()-.5)*900,z=(rnd()-.5)*760;if(Math.abs(x)<275&&Math.abs(z)<275)continue;box(.5,3,.5,mat(0x69472d),x,1.5,z);let tr=new T.Mesh(new T.IcosahedronGeometry(2.4,1),mat(0x397b42));tr.position.set(x,4,z);s.add(tr)}
 let sea=new T.Mesh(new T.PlaneGeometry(1400,240),mat(0x287fa3));sea.rotation.x=-Math.PI/2;sea.position.set(0,-.3,575);s.add(sea);
 for(let i=0;i<16;i++){let x=-400+i%6*24,z=-310+(i/6|0)*25;building(x,z,10,9,5)}
 return {roads,obstacles,services};
}