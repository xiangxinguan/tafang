const {Mesh} = require("./mesh.cjs");

const mammals = {
  mouse: {fur:"858695", top:"9ba4ae", cream:"e0d5cf", legs:"8d7d8d", nose:"cd8b9e",
    body:[.37,.38,.56], head:[.305,.32,.37], y:.57, z:.39},
  weasel: {fur:"aa5d39", top:"cc8244", cream:"fae4b8", legs:"89513b", nose:"533339",
    body:[.28,.26,.66], head:[.265,.25,.30], y:.48, z:.53},
  raccoon: {fur:"697281", top:"9da7a6", cream:"eee6d6", legs:"46505b", nose:"343447",
    body:[.41,.37,.58], head:[.37,.33,.35], y:.60, z:.42},
  fox: {fur:"cc6035", top:"ee9150", cream:"fae0bd", legs:"4d3335", nose:"2e263b",
    body:[.32,.34,.65], head:[.30,.34,.32], y:.63, z:.54},
};
const ink = "241f2b", ivory = "fff1dc";
const signs = [-1, 1];

function critter(m, kind) {
  const {fur, top, cream, legs, nose, body, head, y, z} = mammals[kind];
  const mouse = kind === "mouse", fox = kind === "fox", raccoon = kind === "raccoon";
  m.oval([0,body[1]+.098,-.12],body,fur,0,18);
  m.oval([0,body[1]*.76+.06,.11],[body[0]*.85,body[1]*.74,body[2]*.72],cream,.10,14);
  m.oval([0,y,z],head,top,-.18,18);
  if (fox) {
    m.oval([-.20,y-.07,z+.161],[.17,.179,.19],cream,-.15,12);
    m.oval([.20,y-.07,z+.161],[.17,.179,.19],cream,-.15,12);
  }
  const snout = z + head[2]*.63;
  m.oval([0,y-.071,snout],[mouse ? .164 : .176,.141,fox ? .283 : .197],cream,-.16,16);
  m.oval([0,y-.04,snout+(fox ? .233 : .164)],[.084,.069,.061],nose,0,12);
  m.oval([-.018,y-.02,snout+(fox ? .28 : .213)],[.026,.019,.009],"dfc4bb",0,8);
  for (const s of signs) {
    const ear = s*head[0]*.71;
    if (fox) {
      m.tube([[ear,.79,z-.112],[ear*1.23,.97,z-.144],[ear*1.58,1.14,z-.170]],[.141,.092,.008],fur,10);
      m.surface([[ear*.79,.826,z-.01],[ear*1.57,.849,z-.045],[ear*1.55,1.077,z-.164]],"dda188");
    } else {
      const r = mouse ? .195 : raccoon ? .155 : .103;
      const ey = y+(mouse ? .237 : .203);
      m.oval([ear,ey,z-.105],[r,r*1.14,r*.53],fur,-.09,16);
      m.oval([ear,ey+.007,z-r*.17],[r*.68,r*.80,r*.29],mouse ? "d695a4" : cream,-.12,12);
    }
    if (raccoon) {
      m.oval([s*.214,y+.022,z+.243],[.157,.136,.065],"3c3c50",-.14,16);
      m.oval([s*.14,y+.115,z+.278],[.10,.041,.038],"c6ced0",0,9);
    }
    m.oval([s*head[0]*.53,y+.045,z+head[2]*.81],[.078,.098,.057],ink,0,13);
    m.oval([s*head[0]*.53-.019,y+.084,z+head[2]*.93],[.023,.026,.015],"fff4e5",0,8);
    const cheek = [s*.115,y-.088,snout+.115];
    for (let j = -1; j <= 1; j++) {
      m.oval([cheek[0]+s*(.022*j),cheek[1]+j*.026,cheek[2]],[.012,.011,.006],nose,0,6);
      if (mouse || raccoon) {
        m.pin([s*.131,y-.073+j*.021,snout+.130],[s*(mouse ? .306 : .278),y-.080+j*.037,snout+.095],
          .0055,mouse ? "dac0c3" : "aeacb3",5);
      }
    }
  }
  if (raccoon) basket(m,[0,body[1]+.56,-.33],.27,.37);
  longTail(m,kind,fur,cream);
  paws(m,body[0]*.66,legs,mouse ? "d39da4" : cream, kind);
}

function longTail(m,kind,fur,cream) {
  m.group("Tail",[0,.34,-.48]);
  if (kind === "mouse") {
    m.curve([[0,.38,-.44],[.18,.30,-.71],[.39,.18,-.95],[.44,.13,-1.15],[.36,.11,-1.28],
      [.22,.12,-1.29],[.12,.18,-1.22]],[.066,.055,.046,.037,.027,.021,.005],"c69ba8",12);
  } else if (kind === "fox") {
    m.curve([[0,.47,-.45],[.08,.43,-.66],[.22,.49,-.91],[.31,.61,-1.16]],
      [.119,.208,.250,.204],fur,16);
    m.curve([[.31,.61,-1.16],[.30,.77,-1.39],[.19,.88,-1.55],[.11,.99,-1.59]],
      [.204,.176,.108,.009],cream,16);
  } else if (kind === "raccoon") {
    const tail = [[0,.405,-.47],[.027,.40,-.63],[.080,.43,-.78],[.13,.48,-.93],
      [.15,.54,-1.08],[.14,.67,-1.20],[.11,.74,-1.26]];
    const radii = [.10,.16,.17,.155,.125,.089,.018];
    for (let i = 0; i < tail.length-1; i++) {
      m.tube(tail.slice(i,i+2),radii.slice(i,i+2),i%2 ? "43475c" : "9ca39f",13);
    }
  } else {
    m.curve([[0,.37,-.49],[.10,.32,-.74],[.20,.43,-1.04],[.15,.58,-1.29],[.06,.62,-1.39]],
      [.086,.142,.17,.105,.071],fur,13);
    m.tube([[.06,.62,-1.39],[-.03,.68,-1.49],[-.08,.74,-1.54]],[.071,.050,.007],cream,12);
  }
}

function paws(m, width, fur, tips, kind) {
  const big = kind === "bear", mouse = kind === "mouse";
  for (let i = 0; i < 4; i++) {
    const x = (i%2 ? 1 : -1)*width, z = (i<2 ? .43 : -.44)*(big ? 1.16 : .87);
    const y = big ? .38 : kind === "fox" ? .29 : .22;
    const w = big ? .215 : .106, depth = big ? .237 : .143;
    m.group("Foot"+i,[x,y,z]);
    m.oval([x,y*.70,z],[w,y*.66,depth],fur,0,11);
    m.oval([x,big ? .119 : .080,z+depth*.53],[w*.98,y*.42,depth],fur,0,12);
    for (let j = -1; j <= 1; j++) {
      const nail = big ? .081 : .037;
      m.tube([[x+j*w*.54,big ? .12 : .069,z+depth*1.13],
        [x+j*w*.57,big ? .093 : .055,z+depth*1.13+nail]],
        [big ? .047 : (mouse ? .033 : .024),.008],tips,7);
    }
  }
}

function basket(m,[x,y,z],radius,height) {
  const bottom = y - height/2;
  const wicker = "9a6641", trim = "dcad73";
  m.tube([[x,bottom,z],[x,bottom+.08,z],[x,y+height/2,z]],[radius*.80,radius*.93,radius],wicker,19);
  for (let i = 0; i < 5; i++) {
    const fraction = i*.195;
    const r = radius*(.851+.139*fraction);
    m.loop([x,bottom+.037+height*fraction,z],[r,r],.014,i%2 ? "bb8b57" : "85593b",true);
  }
  m.loop([x,y+height/2,z],[radius,radius],.034,trim,true);
  m.loop([x,bottom+.06,z],[radius*.87,radius*.87],.027,trim,true);
  m.oval([x,y+height/2+.005,z],[radius*.82,.019,radius*.82],"533d44",0,14);
  for (const s of signs) {
    m.tube([[x+s*radius*.86,y+height*.48,z+.035],[x+s*radius*.83,y+height*.44,z+radius*.84],
      [x+s*radius*.70,y-height*.32,z+radius*1.61]],[.030,.027,.012],"cc9a66",9);
  }
}

function beetle(m) {
  m.oval([0,.34,-.19],[.48,.30,.66],"24475b",0,19);
  for (const s of signs) {
    m.oval([s*.202,.435,-.187],[.264,.292,.58],s<0 ? "307c82" : "338d87",0,19);
    m.tube([[s*.29,.64,.166],[s*.35,.67,-.10],[s*.34,.67,-.37],[s*.27,.56,-.57]],
      [.014,.027,.020,.006],"6bbcb0",10);
  }
  m.tube([[0,.68,-.62],[0,.743,-.26],[0,.702,.13]],[.017,.023,.011],"204757",8);
  m.oval([0,.404,.355],[.357,.253,.351],"255164",0,16);
  m.oval([0,.378,.639],[.241,.185,.261],"23445b",0,17);
  m.tube([[0,.446,.688],[0,.472,.893],[0,.56,1.074],[0,.69,1.168],[0,.775,1.18]],
    [.113,.100,.077,.047,.005],"cba258",14);
  for (const s of signs) {
    m.oval([s*.17,.444,.801],[.067,.064,.06],"eac46a",0,12);
    m.oval([s*.18,.461,.851],[.027,.032,.013],"5d413b",0,8);
    m.tube([[s*.154,.48,.756],[s*.272,.57,.908],[s*.353,.63,.941]],[.035,.023,.008],"c49c59",9);
    m.oval([s*.35,.636,.946],[.035,.038,.039],"ecc370",0,8);
  }
  for (let i = 0; i < 6; i++) {
    const side = i%2 ? 1 : -1, z = .34 - Math.floor(i/2)*.345;
    m.group("Foot"+i,[side*.27,.36,z]);
    m.tube([[side*.27,.36,z],[side*.48,.37,z-.07],[side*.64,.17,z-.024],[side*.742,.097,z+.096]],
      [.064,.066,.040,.012],"b58c53",10);
    m.oval([side*.488,.368,z-.07],[.063,.064,.064],"d2a965",0,8);
  }
}

function bear(m) {
  const fur = "413743", plate = "526578", rim = "a98459";
  m.oval([0,.63,-.23],[.69,.61,.87],fur,0,20);
  m.oval([0,.75,.05],[.66,.64,.64],fur,0,19);
  m.oval([0,1.00,.52],[.518,.417,.48],"53434c",0,20);
  m.oval([0,.876,.85],[.323,.24,.36],"aa8270",-.09,18);
  m.oval([0,.963,1.113],[.161,.117,.102],ink,0,15);
  m.oval([-.045,1.001,1.182],[.046,.021,.017],"8e7176",0,8);
  m.oval([0,1.10,-.20],[.63,.366,.735],plate,0,19);
  m.oval([0,1.284,-.22],[.466,.204,.562],"607d8e",0,18);
  for (const side of signs) {
    m.oval([side*.402,1.331,.47],[.186,.207,.129],fur,0,13);
    m.oval([side*.414,1.34,.572],[.104,.13,.055],"8d6665",0,10);
    m.oval([side*.171,1.066,.896],[.093,.075,.056],"201d2a",0,12);
    m.oval([side*.172,1.069,.943],[.059,.049,.019],"ebaa57",0,10);
    m.tube([[side*.066,1.156,.913],[side*.167,1.127,.916],[side*.274,1.164,.854]],
      [.036,.073,.023],fur,11);
    m.tube([[side*.189,.849,1.067],[side*.196,.755,1.074],[side*.183,.725,1.068]],
      [.047,.027,.006],ivory,9);
    for (let i = 0; i < 2; i++) {
      m.oval([side*(.51+i*.04),.974-i*.115,.23-i*.24],[.245,.204,.35],i===0 ? rim : plate,.19,14);
    }
    m.tube([[side*.062,1.474,.18],[side*.281,1.42,.16],[side*.55,1.241,.16],[side*.689,1.06,.15]],
      [.035,.045,.045,.034],rim,10);
    for (const p of [.24,-.01,-.28,-.50]) {
      m.oval([side*.39,1.322-Math.abs(p)*.10,p],[.049,.039,.042],"d0aa70",0,8);
    }
  }
  m.oval([0,1.26,.618],[.31,.19,.22],plate,0,15);
  m.oval([0,1.406,.662],[.119,.043,.084],rim,0,11);
  m.group("Cargo");
  basket(m,[0,1.51,-.56],.432,.468);
  const banana = "edb64b";
  for (const s of signs) {
    m.tube([[s*.075,1.73,-.43],[s*.207,1.817,-.48],[s*.27,1.907,-.60],
      [s*.255,1.914,-.713]],[.023,.065,.052,.015],banana,10);
  }
  paws(m,.441,fur,"ddc6a3","bear");
}

module.exports = function wildlife(kind) {
  const m = new Mesh(kind);
  if (kind === "bear") bear(m);
  else if (kind === "beetle") beetle(m);
  else critter(m,kind);
  return m;
};
