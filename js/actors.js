export function createActors(T, scene) {
  const mat=(color,roughness=.72,extra={})=>new T.MeshStandardMaterial({color,roughness,...extra});
  const box=(parent,w,h,d,m,x,y,z)=>{const o=new T.Mesh(new T.BoxGeometry(w,h,d),m);o.position.set(x,y,z);o.castShadow=true;o.receiveShadow=true;parent.add(o);return o};
  const sphere=(parent,r,m,x,y,z)=>{const o=new T.Mesh(new T.SphereGeometry(r,12,10),m);o.position.set(x,y,z);o.castShadow=true;parent.add(o);return o};
  const cyl=(parent,rt,rb,h,m,x,y,z,seg=10)=>{const o=new T.Mesh(new T.CylinderGeometry(rt,rb,h,seg),m);o.position.set(x,y,z);o.castShadow=true;parent.add(o);return o};
  function human(x,z,i){
    const g=new T.Group(), skin=mat([0xd6a17e,0xb77b57,0x986044,0xe0b18e][i%4]), shirt=mat([0x2e6380,0x9b3d35,0x376d4b,0x6b588b,0xc19b48,0xddd0b7][i%6]), pants=mat([0x30343a,0x394b60,0x51453c][i%3]), shoes=mat(0x202327),hair=mat([0x28201d,0x473329,0x17191b][i%3]);
    const torso=new T.Group();torso.position.y=1.35;g.add(torso);
    box(torso,.58,.78,.31,shirt,0,0,0);
    box(torso,.62,.12,.33,shirt,0,.34,0);
    const neck=cyl(torso,.095,.11,.18,skin,0,.48,0);
    sphere(g,.245*(.92+(i%4)*.045),skin,0,1.98,0);
    // Hair cap, ears, eyes and nose give faces a readable silhouette.
    sphere(g,.25,hair,0,2.13,-.025);
    box(g,.38,.12,.32,hair,0,2.23,.02);\n    if(i%4===1){const cap=mat(0x303b45);box(g,.49,.12,.49,cap,0,2.22,-.01);box(g,.32,.08,.34,cap,0,2.29,-.01)}
    sphere(g,.045,skin,-.245,1.99,0);sphere(g,.045,skin,.245,1.99,0);
    sphere(g,.025,mat(0x17191c),-.085,2.01,-.218);sphere(g,.025,mat(0x17191c),.085,2.01,-.218);
    box(g,.055,.08,.07,skin,0,1.96,-.245);
    // Pivoted arms and legs, animated while walking.
    const limbs=[];
    for(const side of [-1,1]){
      const arm=new T.Group();arm.position.set(side*.38,1.62,0);g.add(arm);
      cyl(arm,.105,.12,.48,shirt,0,-.22,0);sphere(arm,.105,skin,0,-.49,-.015);limbs.push(arm);
      const leg=new T.Group();leg.position.set(side*.17,1.02,0);g.add(leg);
      cyl(leg,.13,.115,.62,pants,0,-.27,0);box(leg,.25,.16,.38,shoes,0,-.62,-.06);limbs.push(leg);
    }
    g.position.set(x,0,z);scene.add(g);return {g,limbs,phase:i*.7};
  }
  function car(x,z,color,variant=0){
    const g=new T.Group(),paint=mat(color,.32,{metalness:.48}),dark=mat(0x1c252b,.45),glass=mat(0x294454,.18,{metalness:.25}),rubber=mat(0x111315,.95),rim=mat(0x9ca5a8,.28,{metalness:.75}),lamp=mat(0xffe7b2,.22,{emissive:0x8d713f,emissiveIntensity:.45}),tail=mat(0xa51f1b,.25,{emissive:0x50100b});
    // Car length runs along Z; nose points toward -Z.
    const width=[2.05,1.9,2.2,2.0,2.28][variant%5],length=[4.35,4.0,4.8,4.25,4.65][variant%5];
    box(g,width,.62,length,paint,0,.82,0);
    box(g,width-.13,.28,length-.7,paint,0,1.13,.05);
    box(g,width-.33,.78,variant%5===1?1.8:2.15,glass,0,1.58,.12);
    if(variant%5===2){box(g,width+.06,.13,1.15,paint,0,1.22,-1.45);box(g,.18,.42,.22,paint,-width*.42,1.02,-1.4);box(g,.18,.42,.22,paint,width*.42,1.02,-1.4)}
    if(variant%5===3){box(g,width+.12,.28,.85,paint,0,1.05,1.85);box(g,.12,.35,.18,paint,-width*.43,1.4,-.8);box(g,.12,.35,.18,paint,width*.43,1.4,-.8)}
    box(g,1.78,.12,2.25,dark,0,1.98,.12);
    box(g,1.92,.18,.12,paint,0,1.26,-2.12);
    box(g,1.92,.18,.12,paint,0,1.26,2.12);
    // Front and rear light clusters, grille and bumpers.
    box(g,.52,.2,.08,lamp,-.62,.86,-2.2);box(g,.52,.2,.08,lamp,.62,.86,-2.2);
    box(g,.72,.25,.07,dark,0,.72,-2.22);
    box(g,.48,.2,.08,tail,-.65,.88,2.2);box(g,.48,.2,.08,tail,.65,.88,2.2);
    box(g,1.95,.16,.16,dark,0,.55,-2.23);box(g,1.95,.16,.16,dark,0,.55,2.23);
    // Mirrors, door seams and handles.
    for(const side of [-1,1]){
      box(g,.08,.34,1.55,dark,side*.97,1.2,.05);
      box(g,.18,.12,.22,paint,side*1.08,1.62,-.68);
      box(g,.045,.48,1.85,dark,side*1.03,1.13,.12);
      box(g,.16,.055,.06,rim,side*1.06,1.22,-.35);
    }
    // Visible cabin: seats, dashboard and steering wheel for first-person driving.
    const cabin=new T.Group();g.add(cabin);
    box(cabin,1.55,.16,.48,dark,0,1.25,-.72);
    box(cabin,.68,.62,.16,dark,-.48,1.52,.63);box(cabin,.68,.62,.16,dark,.48,1.52,.63);
    box(cabin,1.72,.18,.32,dark,0,1.28,-.98);
    const wheel=new T.Mesh(new T.TorusGeometry(.28,.045,8,18),rim);wheel.position.set(-.48,1.48,-.66);wheel.rotation.y=Math.PI/2;cabin.add(wheel);
    cabin.visible=false;
    const wheels=[];
    for(const side of [-1,1])for(const zz of [-1.42,1.42]){
      const w=new T.Group();w.position.set(side*1.02,.48,zz);g.add(w);
      const tire=new T.Mesh(new T.CylinderGeometry(.43,.43,.24,18),rubber);tire.rotation.z=Math.PI/2;tire.castShadow=true;w.add(tire);
      const hub=new T.Mesh(new T.CylinderGeometry(.23,.23,.255,12),rim);hub.rotation.z=Math.PI/2;w.add(hub);
      const cap=new T.Mesh(new T.CylinderGeometry(.09,.09,.27,12),dark);cap.rotation.z=Math.PI/2;w.add(cap);
      wheels.push(w);
    }
    g.position.set(x,0,z);scene.add(g);return {g,wheels,hp:100,fuel:100,speed:0,cabin,variant};
  }
  const player=human(0,25,0),parked=[];
  const colors=[0xb52f28,0x285b91,0xd8d8d1,0x25282d,0x23805c,0xb5a080,0x7d4550];
  for(let i=0;i<18;i++)parked.push(car(-220+(i%6)*88,-145+Math.floor(i/6)*115,colors[i%colors.length],i%5));
  const npcs=[];
  for(let i=0;i<48;i++){
    const axis=i%2?"x":"z",x=-215+Math.random()*430,z=-215+Math.random()*430,h=human(x,z,i+1);
    npcs.push({...h,axis,dir:Math.random()<.5?-1:1,speed:.65+Math.random()*.65,origin:axis==="x"?x:z,wait:Math.random()*3});
  }
  const traffic=[];
  for(let i=0;i<16;i++){
    const axis=i%2?"x":"z",lane=(i%3-1)*80;
    const c=car(axis==="x"?-235+Math.random()*470:lane,axis==="z"?-235+Math.random()*470:lane,colors[(i+2)%colors.length],(i+2)%5);
    traffic.push({car:c,axis,dir:i%4<2?1:-1,speed:5+Math.random()*4});
  }
  const police=car(185,185,0xe5e9ec,1);
  // Roof light bar, red/blue lenses.
  const red=mat(0xe52b35,.25,{emissive:0x8c1018,emissiveIntensity:1.2}),blue=mat(0x2879ed,.25,{emissive:0x123d9a,emissiveIntensity:1.2});
  box(police.g,.48,.13,.28,dark,0,2.12,0);box(police.g,.18,.14,.25,red,-.16,2.18,0);box(police.g,.18,.14,.25,blue,.16,2.18,0);
  return {player:player.g,playerActor:player,parked,npcs,traffic,police};
}