// Stylized orchard effects. The king uses the accessory from his own character scene.
const path = require("node:path");
const {Mesh, TAU} = require("./mesh.cjs");
const gold = "dfaa50", ivory = "ffefba", jade = "22b399", jadeLight = "8effdc";
const polar = (a,r,z) => [Math.cos(a)*r,Math.sin(a)*r,z];
const flat = (a,r,y) => [Math.cos(a)*r,y,Math.sin(a)*r];

function plume(m, upper, heavy) {
  const length = heavy ? .78 : .57;
  const wood = heavy ? "542f24" : "9baf55";
  const trim = upper ? gold : heavy ? "86999d" : "86603c";
  const gem = heavy ? "59c5fd" : jade;
  m.finish="wood";
  m.tube([[0,0,-length],[0,0,.32],[0,0,.46]], [.041,.056,.046],wood,12);
  m.finish="metal";
  for (const z of [-length+.27,.24,.36]) {
    m.pin([0,0,z],[0,0,z+.055],.066,trim,12);
    if (upper) m.pin([0,0,z+.016],[0,0,z+.032],.069,ivory,12);
  }
  const w = upper ? .17 : .116;
  const tip = heavy ? .89 : .69;
  m.tube([[0,0,.33],[0,0,.43],[0,0,tip]],[.045,w,.005],upper?trim:heavy?"bfd2d0":"e8d99a",5);
  for(let i=0;i<(upper?4:3);i++){
    const a=i*TAU/(upper?4:3);
    m.finish="cloth";
    const base=upper ? .218 : .157;
    m.surface([polar(a,.016,-length),polar(a,base,-length-.044),
      polar(a,base*.72,-length+.16),polar(a,.016,-length+.29)],
      upper ? (heavy?"244778":"156d63") : heavy?"893e2d":"487535");
    m.curve([polar(a,base,-length-.044),polar(a,base*.70,-length+.16),
      polar(a,.027,-length+.30)],[.006,.014,.006],upper?trim:ivory,5);
    if(upper){
      m.finish="gloss";
      m.surface([polar(a,.04,.18),polar(a,w*1.13,.355),polar(a,.002,tip+.01),
        polar(a,.002,.31)],gem);
      m.oval(polar(a,.069,.26),[.03,.03,.053],jadeLight,0,8);
    }
  }
}

function coconut(m, upper) {
  m.finish="wood";
  m.oval([0,0,0],[.39,.36,.43],v=>v[1]>.37?"ae7443":v[1]<-.56?"603626":"855034",0,24);
  for(const [x,y] of [[-.105,.093],[.105,.093],[0,-.075]]){
    m.oval([x,y,.406],[.055,.054,.024],"412621",0,10);
  }
  for(let i=0;i<12;i++){
    const a=i*TAU/12;
    m.curve([polar(a,.15,.396),polar(a,.34,.166),polar(a,.37,-.03),
      polar(a,.26,-.303),[0,0,-.425]],[.007,.013,.015,.011,.003],
      i%2?"c88b4c":"643821",6);
  }
  m.finish="cloth";
  for(let i=0;i<3;i++){
    const a=i*TAU/3;
    m.curve([polar(a,.04,-.41),polar(a,.22,-.48),polar(a,.32,-.43)],
      [.033,.072,.003],"81a546",8);
  }
  if(!upper)return;
  m.finish="metal";
  for(const z of [-.125,.125]) m.loop([0,0,z],[.38,.36],.027,gold);
  m.loop([0,0,0],[.365,.35],.063,"872f22");
  for(let i=0;i<10;i++){
    const a=i*TAU/10;
    m.oval(polar(a,.412,0),[.046,.046,.057],gold,0,8);
    m.oval(polar(a,.44,0),[.025,.025,.032],"ffed95",0,8);
  }
}

function net(m, upper) {
  m.finish="cloth";
  m.loop([0,0,0],[.68,.68],.036,upper?"276863":"9b723d",true);
  const count=upper?10:8;
  for(let i=0;i<count;i++){
    const a=i*TAU/count;
    const thread=upper?"71e7cd":"d5c285";
    m.curve([flat(a,.67,0),flat(a+.12,.39,-.13),flat(a,.12,-.2),[0,-.208,0]],
      [.019,.018,.016,.012],thread,6);
    for(const r of [.17,.39,.55]){
      const y=-.21*(1-r*r/.46);
      const angle=a+(r===.39?.12:.03);
      m.pin(flat(angle,r,y),flat(angle+TAU/count,r,y),.014,thread,5);
    }
    m.finish=upper?"metal":"wood";
    m.oval(flat(a,.68,0),[.063,.056,.063],upper?gold:"725438",0,8);
    if(upper){
      m.finish="gloss";
      m.oval(flat(a,.68,.047),[.046,.04,.046],jadeLight,0,8);
      m.curve([flat(a,.68,0),flat(a+.17,.77,.05),flat(a+.33,.81,.04)],
        [.015,.053,.004],jade,7);
    }
    m.finish="cloth";
  }
}

function thunder(m, upper) {
  m.finish="gloss";
  m.oval([0,0,0],[.287,.292,.287],upper?"9f43f2":"7152ba",0,18);
  m.finish="metal";
  m.loop([0,0,0],[.315,.315],.028,gold,true);
  m.loop([0,0,0],[.318,.318],.026,upper?ivory:"ad81e7");
  for(let i=0;i<6;i++){
    const a=i*TAU/6;
    m.oval(flat(a,.319,0),[.045,.045,.045],ivory,0,8);
    if(!upper)continue;
    m.curve([flat(a,.31,0),flat(a+.25,.4,.15),flat(a+.5,.425,.018)],
      [.024,.048,.004],i%2?gold:"deb8ff",7);
  }
  if(upper){
    for(const y of [-.22,.22]) m.loop([0,y,0],[.24,.24],.022,gold,true);
    for(const s of [-1,1])m.oval([0,s*.31,0],[.089,.11,.089],"ffc759",0,10);
  }
}

const folder=path.join(__dirname,"../../game/assets/projectiles");
const kinds={dart:(m,u)=>plume(m,u,false),coconut,net,crossbow:(m,u)=>plume(m,u,true),drum:thunder};
for(const [kind,sculpt] of Object.entries(kinds)){
  for(const upper of [false,true]){
    const id=kind+(upper?"_upgraded":"");
    const model=new Mesh(id+"Shot");
    sculpt(model,upper);
    model.save(path.join(folder,id+".glb"));
  }
}
