const {Mesh, TAU} = require("./mesh.cjs");
const {blend, shaded} = require("./palette.cjs");

const mammals = {
  mouse: {fur:"66677c", top:"aab0b8", cream:"d9c4b5", legs:"847984", nose:"be758c",
    body:[.37,.37,.55], head:[.30,.31,.36], y:.57, z:.39},
  weasel: {fur:"87452e", top:"c77e45", cream:"edd8b2", legs:"744533", nose:"573039",
    body:[.256,.228,.70], head:[.236,.221,.31], y:.44, z:.56},
  raccoon: {fur:"555e6c", top:"929a9b", cream:"e5dbca", legs:"424857", nose:"352e40",
    body:[.415,.39,.58], head:[.37,.33,.35], y:.60, z:.42},
  fox: {fur:"ab492a", top:"e08d4d", cream:"f0dbc2", legs:"4f3534", nose:"2d2637",
    body:[.315,.335,.627], head:[.295,.329,.32], y:.65, z:.54},
};
const ink = "241f2b", ivory = "fff1dc";
const signs = [-1, 1];

function critter(m, kind) {
  const {fur, top, cream, legs, nose, body, head, y, z} = mammals[kind];
  const mouse = kind === "mouse", fox = kind === "fox", raccoon = kind === "raccoon";
  const coat = shaded(blend(fur,"312939",.28),blend(top,fur,.12));
  m.finish = "fur";
  m.oval([0,body[1]+.098,-.12],body,coat,0,21);
  m.oval([0,body[1]*.76+.048,.11],[body[0]*.83,body[1]*.73,body[2]*.72],
    shaded(blend(cream,fur,.42),cream),.10,16);
  m.oval([0,y-.106,z-.251],[head[0]*.93,head[1]*.88,.345],coat,0,16);
  m.oval([0,y,z],head,shaded(fur,top),-.18,22);
  const snout = z + head[2]*.63;
  m.oval([0,y-.071,snout],[mouse ? .148 : .176,.132,fox ? .283 : .199],
    shaded(blend(cream,fur,.46),cream),-.16,19);
  m.finish = "gloss";
  const tip = snout+(fox ? .232 : .164);
  m.oval([0,y-.043,tip],[mouse ? .068 : .082,.059,.062],nose,0,14);
  m.oval([-.019,y-.023,tip+.052],[.022,.014,.010],blend(nose,cream,.61),0,9);
  for (const s of signs) {
    const ear = s*head[0]*.71;
    m.finish = "fur";
    if (fox) {
      m.blade([[ear,.79,z-.102],[ear*1.23,.977,z-.151],[ear*1.67,1.21,z-.172]],
        [.153,.099,.006],[.108,.052,.006],fur);
      m.blade([[ear*1.04,.849,z+.006],[ear*1.30,.966,z-.093],[ear*1.62,1.155,z-.15]],
        [.084,.060,.006],[.021,.017,.005],"d28d78");
    } else {
      const r = mouse ? .195 : raccoon ? .155 : .103;
      const ey = y+(mouse ? .237 : .203);
      m.oval([ear,ey,z-.105],[r,r*1.14,r*.53],coat,-.09,17);
      m.finish = "skin";
      m.oval([ear,ey+.007,z-r*.17],[r*.68,r*.80,r*.29],
        mouse ? shaded("9d637d","d99da1") : shaded(fur,cream),-.12,13);
    }
    m.finish = "fur";
    if (fox || raccoon) {
      const base = fox ? .17 : .24;
      for (let j = 0; j < 3; j++) {
        m.blade([[s*(base+.013*j),y-.014-j*.065,z+.20],
          [s*(base+.069+.022*j),y-.062-j*.066,z+.184],
          [s*(base+.182+.018*j),y-.132-j*.064,z+.07]],
          [.081,.062,.004],[.042,.033,.005],blend(cream,top,j*.145));
      }
    }
    if (raccoon) {
      m.oval([s*.212,y+.023,z+.245],[.161,.128,.066],shaded("272638","494757"),-.14,17);
      m.oval([s*.145,y+.127,z+.274],[.109,.038,.038],"bec5bc",0,10);
    }
    const eye = [s*head[0]*.53,y+.043,z+head[2]*.86];
    m.finish = "gloss";
    m.oval(eye,[.078,.087,.056],ink,0,14);
    m.oval([eye[0]-s*.011,eye[1]-.006,eye[2]+.042],[.050,.057,.026],
      fox ? "ad763a" : raccoon ? "796548" : "81615b",0,12);
    m.oval([eye[0]-s*.011,eye[1],eye[2]+.058],[fox ? .021 : .032,.045,.016],"231e2b",0,11);
    m.oval([eye[0]-.021,eye[1]+.022,eye[2]+.069],[.016,.017,.009],"fff4e5",0,8);
    const cheek = [s*.115,y-.088,snout+.115];
    m.finish = "skin";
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
  m.finish = kind === "mouse" ? "skin" : "fur";
  if (kind === "mouse") {
    m.curve([[0,.38,-.44],[.18,.30,-.71],[.39,.18,-.95],[.44,.13,-1.15],[.36,.11,-1.28],
      [.22,.12,-1.29],[.12,.18,-1.22]],[.066,.055,.046,.037,.027,.021,.005],"c69ba8",12);
  } else if (kind === "fox") {
    m.curve([[0,.47,-.45],[.08,.43,-.66],[.22,.49,-.91],[.31,.61,-1.16]],
      [.119,.208,.250,.204],fur,16);
    m.curve([[.31,.61,-1.16],[.30,.77,-1.39],[.19,.88,-1.55],[.11,.99,-1.59]],
      [.205,.186,.114,.008],cream,16);
    for (const s of signs) {
      m.blade([[.309+s*.112,.592,-1.04],[.28+s*.141,.711,-1.24],[.18+s*.153,.746,-1.45]],
        [.055,.054,.005],[.035,.037,.004],blend(fur,cream,.32));
    }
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
    m.finish = "fur";
    const leg = shaded(blend(fur,ink,.34),blend(fur,tips,.24));
    m.oval([x,y*.70,z],[w,y*.66,depth],leg,0,11);
    m.oval([x,big ? .119 : .080,z+depth*.53],[w*.98,y*.42,depth],leg,0,12);
    m.finish = "skin";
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
  m.finish = "wood";
  m.tube([[x,bottom,z],[x,bottom+.08,z],[x,y+height/2,z]],[radius*.80,radius*.93,radius],wicker,20);
  for (let i = 0; i < 5; i++) {
    const fraction = i*.195;
    const r = radius*(.851+.139*fraction);
    m.loop([x,bottom+.037+height*fraction,z],[r,r],.014,i%2 ? "bb8b57" : "85593b",true);
  }
  m.loop([x,y+height/2,z],[radius,radius],.034,trim,true);
  m.loop([x,bottom+.06,z],[radius*.87,radius*.87],.027,trim,true);
  for (let i = 0; i < 16; i++) {
    const a = i * TAU / 16;
    const row = (f, t) => [x+Math.cos(a+t)*radius*(.91+.10*f),bottom+height*f,
      z+Math.sin(a+t)*radius*(.91+.10*f)];
    m.tube([row(.15,-.064),row(.41,.022),row(.64,-.018),row(.90,.057)],
      [.009,.013,.013,.009],i%2 ? "a77852" : "c39564",6);
  }
  m.oval([x,y+height/2+.005,z],[radius*.82,.019,radius*.82],"533d44",0,14);
  for (const s of signs) {
    m.tube([[x+s*radius*.86,y+height*.48,z+.035],[x+s*radius*.83,y+height*.44,z+radius*.84],
      [x+s*radius*.70,y-height*.32,z+radius*1.61]],[.030,.027,.012],"cc9a66",9);
  }
}

function beetle(m) {
  m.finish = "shell";
  m.oval([0,.34,-.19],[.48,.30,.66],"24475b",0,19);
  for (const s of signs) {
    m.oval([s*.202,.435,-.187],[.264,.292,.58],
      shaded(s < 0 ? "204652" : "245c60","62a79b"),0,23);
    m.tube([[s*.29,.64,.166],[s*.35,.67,-.10],[s*.34,.67,-.37],[s*.27,.56,-.57]],
      [.014,.027,.020,.006],"6bbcb0",10);
    for (let i = 0; i < 3; i++) {
      const width = .235 + i*.052;
      m.curve([[s*width,.684-i*.025,.099],[s*(width+.012),.724-i*.034,-.19],
        [s*(width-.025),.671-i*.026,-.451]],
        [.006,.011,.006],i === 1 ? "3b7975" : "4d9184",7);
    }
  }
  m.tube([[0,.68,-.62],[0,.743,-.26],[0,.702,.13]],[.017,.023,.011],"204757",8);
  m.oval([0,.404,.355],[.357,.253,.351],"255164",0,16);
  m.oval([0,.378,.639],[.241,.185,.261],"23445b",0,17);
  m.finish = "shell";
  m.tube([[0,.446,.688],[0,.472,.893],[0,.56,1.074],[0,.69,1.168],[0,.775,1.18]],
    [.113,.100,.077,.047,.005],"cba258",14);
  for (const s of signs) {
    m.finish = "gloss";
    m.oval([s*.17,.444,.801],[.067,.064,.06],"eac46a",0,12);
    m.oval([s*.18,.461,.851],[.027,.032,.013],"5d413b",0,8);
    m.finish = "shell";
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
  m.finish = "fur";
  m.oval([0,.63,-.23],[.69,.61,.87],shaded("2b2332","5d4a52"),0,22);
  m.oval([0,.75,.05],[.66,.64,.64],shaded(fur,"68585b"),0,21);
  m.oval([0,1.00,.52],[.518,.417,.48],shaded("392e39","66545a"),0,22);
  m.oval([0,.876,.85],[.323,.24,.36],shaded("805c55","bf967c"),-.09,19);
  m.finish = "gloss";
  m.oval([0,.963,1.113],[.161,.117,.102],ink,0,15);
  m.oval([-.045,1.001,1.182],[.046,.021,.017],"8e7176",0,8);
  m.finish = "metal";
  m.oval([0,1.10,-.20],[.63,.366,.735],plate,0,19);
  m.oval([0,1.284,-.22],[.466,.204,.562],"607d8e",0,18);
  for (const side of signs) {
    m.finish = "fur";
    m.oval([side*.402,1.331,.47],[.186,.207,.129],fur,0,13);
    m.oval([side*.414,1.34,.572],[.104,.13,.055],"8d6665",0,10);
    m.oval([side*.171,1.066,.896],[.093,.075,.056],"201d2a",0,12);
    m.oval([side*.172,1.069,.943],[.059,.049,.019],"ebaa57",0,10);
    m.tube([[side*.066,1.156,.913],[side*.167,1.127,.916],[side*.274,1.164,.854]],
      [.036,.073,.023],fur,11);
    m.tube([[side*.189,.849,1.067],[side*.196,.755,1.074],[side*.183,.725,1.068]],
      [.047,.027,.006],ivory,9);
    for (let j = 0; j < 3; j++) {
      const y = 1.048-j*.099;
      m.blade([[side*(.34+.031*j),y,.783],[side*(.435+.045*j),y-.048,.629],
        [side*(.581+.028*j),y-.132,.430]], [.092,.089,.005],[.05,.043,.005],
        j === 0 ? "65505a" : "51404c");
    }
    m.finish = "metal";
    for (let i = 0; i < 2; i++) {
      m.oval([side*(.51+i*.04),.974-i*.115,.23-i*.24],[.245,.204,.35],i===0 ? rim : plate,.19,14);
    }
    m.tube([[side*.062,1.474,.18],[side*.281,1.42,.16],[side*.55,1.241,.16],[side*.689,1.06,.15]],
      [.035,.045,.045,.034],rim,10);
    for (const p of [.24,-.01,-.28,-.50]) {
      m.oval([side*.39,1.322-Math.abs(p)*.10,p],[.049,.039,.042],"d0aa70",0,8);
    }
    for (let j = 0; j < 3; j++) {
      const z = .10 - j*.25;
      m.blade([[side*.32,1.307,z+.190],[side*.492,1.277,z+.080],[side*.700,1.02,z-.031]],
        [.095,.141,.009],[.034,.060,.006],j%2 ? "617984" : "7c8e94");
      m.curve([[side*.391,1.319,z+.175],[side*.524,1.275,z+.101],[side*.675,1.065,z+.043]],
        [.010,.021,.009],"b89565",7);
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
