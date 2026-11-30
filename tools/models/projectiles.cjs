const fs = require("node:fs");
const path = require("node:path");
const {Mesh} = require("./mesh.cjs");

const gold = "e6ad56", cream = "ffefbb", sap = "75503b";

function arrow(m, heavy) {
  const width = heavy ? .095 : .069;
  const length = heavy ? .78 : .62;
  const material = heavy ? "9e563c" : "9baf55";
  m.tube([[0,0,-length],[0,0,.33],[0,0,.48]], [width*.65,width,width*.80],material,10);
  m.tube([[0,0,.32],[0,0,.47],[0,0,length+.20]], [width,width*2.23,.006],
    heavy ? gold : "d6ecbe",6);
  for (const depth of [-length+.16,.28,.36]) {
    m.pin([0,0,depth],[0,0,depth+.055],width*1.20,heavy ? cream : sap,9);
  }
  for (let i=0; i<3; i++) {
    const a = i*Math.PI*2/3+.28;
    m.surface([[0,0,-length],[Math.cos(a)*.23,Math.sin(a)*.23,-length+.08],
      [Math.cos(a)*.17,Math.sin(a)*.17,-length+.34],[0,0,-length+.39]],
      heavy ? "db643f" : "597b49");
  }
}

function coconut(m) {
  m.oval([0,0,0],[.39,.36,.43],"8e5c3d",.38,18);
  for (const [x,y] of [[-.12,.105],[.125,.10],[0,-.085]]) {
    m.oval([x,y,.43],[.062,.059,.022], "4e352d",0,10);
  }
  for (let i=0; i<6; i++) {
    const a = i*Math.PI/3;
    m.curve([[Math.cos(a)*.10,Math.sin(a)*.10,.40],[Math.cos(a)*.365,Math.sin(a)*.34,.08],
      [Math.cos(a+.1)*.27,Math.sin(a+.1)*.25,-.28],[0,0,-.42]],
      [.018,.021,.018,.004],"bf8855",6);
  }
  m.curve([[0,.19,.32],[.01,.35,.40],[.22,.41,.49]],[.032,.079,.006],"93bc60",10);
}

function net(m) {
  m.loop([0,.008,0],[.72,.64],.048,"b7d49b",true);
  for (let i=-3;i<=3;i++) {
    const at = i*.145;
    const length = Math.sqrt(1.0-(at/.64)**2);
    m.curve([[at,0,-.60*length],[at,-.21,0],[at,0,.60*length]],
      [.018,.019,.018],"e6e5ad",6);
    m.curve([[-.70*length,0,at],[0,-.22,at],[.70*length,0,at]],
      [.018,.019,.018],"a9cb91",6);
  }
  for (const [x,z] of [[.66,0],[0,.61],[-.66,0],[0,-.61]]) {
    m.oval([x,0,z],[.083,.061,.076],"527a59",0,8);
  }
}

function thunder(m) {
  m.oval([0,0,0],[.32,.35,.32],"9a64d2",0,12);
  m.tube([[0,-.26,.05],[0,0,.12],[0,.37,.05]],[.04,.126,.008],"f1d8ff",6);
  m.loop([0,0,0],[.40,.36],.035,"e5aeff",true);
  m.loop([0,0,0],[.36,.405],.030,"c69aff");
  for (const x of [-.37,.37]) {
    m.oval([x,.03,0],[.063,.072,.063],"ffda9c",0,8);
  }
}

function staff(m) {
  m.pin([0,0,-1.02],[0,0,1.02],.095,"b45138",12);
  m.pin([0,0,-.79],[0,0,.79],.101,"b44a33",12);
  for (const side of [-1,1]) {
    m.tube([[0,0,side*.78],[0,0,side*.96],[0,0,side*1.11]],
      [.116,.153,.127],gold,12);
    m.pin([0,0,side*.89],[0,0,side*.93],.158,cream,12);
    m.oval([0,0,side*1.10],[.12,.12,.070],gold,0,10);
  }
}

const folder = path.join(__dirname,"../../game/assets/projectiles");
fs.mkdirSync(folder,{recursive:true});
for (const [kind, sculpt] of Object.entries({
  dart: m => arrow(m,false), coconut, net, crossbow: m => arrow(m,true), drum: thunder, king: staff,
})) {
  const model = new Mesh(kind+"Shot");
  sculpt(model);
  model.save(path.join(folder,kind+".glb"));
  console.log("Projectile: "+kind);
}
