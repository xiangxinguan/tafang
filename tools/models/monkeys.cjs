const {Mesh} = require("./mesh.cjs");

const looks = {
  dart: {fur:"93613c", pale:"f3ce96", cloth:"517c40", trim:"e3c975", body:[.35,.46,.30], head:[.48,.46,.42], eye:1, h:1.44},
  coconut: {fur:"b6743a", pale:"ffce8e", cloth:"6d4037", trim:"eab861", body:[.56,.50,.44], head:[.55,.42,.45], eye:.91, h:1.38},
  net: {fur:"584c65", pale:"f5bb95", cloth:"247e86", trim:"a5e4c6", body:[.28,.53,.27], head:[.40,.50,.37], eye:.94, h:1.62},
  crossbow: {fur:"654132", pale:"e1aa73", cloth:"425461", trim:"c78558", body:[.49,.49,.36], head:[.50,.40,.40], eye:.82, h:1.45},
  drum: {fur:"b29687", pale:"f7d7b7", cloth:"60377f", trim:"f4ab67", body:[.45,.43,.36], head:[.47,.40,.36], eye:.9, h:1.36},
  king: {fur:"8b452c", pale:"f2c48e", cloth:"b23735", trim:"efbd64", body:[.41,.54,.34], head:[.44,.47,.38], eye:.9, h:1.61},
};
const ink = "30232a", leather = "754131", gold = "e3ad4e", silk = "fff0bf";
const sides = [-1, 1];

function face(m, look, kind) {
  const {head:[x,y,z], h, fur, pale, eye} = look;
  m.oval([0,h,.04],[x,y,z],fur,0,18);
  for (const side of sides) {
    const ear = kind === "net" ? .17 : kind === "coconut" ? .23 : .19;
    m.oval([side*x*.91,h+.015,.012],[ear,.23,.136],fur,-.12,14);
    m.oval([side*x*.99,h+.025,.103],[ear*.64,.16,.065],"cf8577",.1,10);
    const ex = side*x*.36;
    m.oval([ex,h+.06,z*.77],[x*.52,y*.53,.103],pale,0,14);
    m.oval([ex,h+.066,z*.97],[.091*eye,.123*eye,.047],ink,0,14);
    m.oval([ex-.021,h+.109,z*1.048],[.027,.031,.013],"fff7eb",0,8);
    const brow = kind === "crossbow" || kind === "king" ? .07 : .08;
    m.tube([[ex-side*.080,h+.163,z*.92],[ex,h+.163+brow,z*.85],[ex+side*.090,h+.20,z*.82]],
      [.024,.037,.014],kind === "drum" ? "fff0db" : ink,8);
    if (kind === "drum" || kind === "king") {
      m.tube([[side*.25,h-.05,z*.91],[side*.42,h-.125,z*.75],[side*.43,h-.35,z*.64]],
        [.12,.11,.018],kind === "drum" ? "e8d2bd" : "cc7947",10);
    }
  }
  m.oval([0,h-.122,z*.94],[x*.58,.171,.149],pale,0,16);
  m.oval([0,h-.068,z+.137],[.093,.053,.049],ink,0,12);
  m.tube([[-.091,h-.152,z+.138],[0,h-.176,z+.153],[.096,h-.15,z+.143]],
    [.014,.016,.011],leather,7);
  if (kind === "net") {
    m.tube([[-.23,h-.17,z+.04],[0,h-.252,z+.095],[.23,h-.17,z+.04]],
      [.064,.055,.059],look.cloth,12);
  }
}

function body(m, look, kind) {
  const {body:[width,height,depth], h, cloth, trim, fur, pale} = look;
  const chest = h-.72;
  m.oval([0,chest,0],[width,height,depth],cloth,0,18);
  m.oval([0,chest-.10,depth*.81],[width*.62,height*.71,.11],cloth,0,14);
  m.loop([0,chest+.09,0],[width*.97,depth*.96],.036,trim,true);
  m.loop([0,chest-.19,0],[width*.87,depth*.93],.048,leather,true);
  m.oval([0,chest-.205,depth*.98],[.109,.075,.034],trim,0,10);
  for (let stitch = -2; stitch <= 2; stitch++) {
    const x = stitch * width * .22;
    m.pin([x,chest+.035,depth+.047],[x+.028,chest+.067,depth+.049],.010,trim,6);
  }
  for (const side of sides) {
    const foot = width*.67, palm = side*(width+.06);
    const step = kind === "dart" ? side*.11 : 0;
    m.oval([side*foot,.26,.015+step],[.17,.25,.18],fur,0,13);
    m.oval([side*foot,.123,.17+step],[.18,.115,.254],pale,0,14);
    for (let toe = -1; toe <= 1; toe++) {
      m.oval([side*foot+toe*.085,.106,.341+step],[.052,.058,.074],pale,0,8);
    }
    const shoulder = [side*width*.77,chest+.26,.05], elbow = [palm,chest-.032,.15];
    const hand = [palm,chest+.08,depth+.25];
    m.tube([shoulder,elbow,hand],[.15,.135,.10],fur,12);
    m.pin([palm,chest+.02,depth+.17],[palm,chest+.05,depth+.22],.123,trim,11);
    m.oval(hand,[.13,.143,.131],pale,0,12);
  }
  const t = kind === "king" || kind === "net" ? 1.0 : .79;
  m.curve([[.17,.54,-depth*.7],[.40,.46,-.42],[.67,.54,-.48],[t,.81,-.43],[t-.11,1.05,-.35],
    [t-.28,1.05,-.26],[t-.34,.93,-.20]],[.118,.111,.10,.076,.060,.043,.013],fur,12);
}

function gear(m, k, look) {
  const {h, cloth, trim} = look;
  switch (k) {
    case "dart":
      m.tube([[0,h+.33,-.013],[-.13,h+.42,-.04],[-.25,h+.52,-.15],[-.29,h+.55,-.27]],
        [.44,.36,.16,.014],cloth,16);
      m.loop([0,h+.29,.01],[.444,.392],.046,trim,true);
      m.tube([[.41,.57,.41],[.48,1.08,.67],[.54,1.55,.88],[.59,1.87,.99]],
        [.093,.083,.070,.066],"99ba62",12);
      for (const t of [0,.33,.68,1]) {
        m.pin([.42+.17*t,.64+1.22*t,.45+.54*t],[.422+.17*t,.686+1.22*t,.46+.54*t],.099,trim,11);
      }
      m.oval([.595,1.887,.998],[.043,.02,.037],ink,0,9);
      break;
    case "coconut":
      m.tube([[0,h+.34,0],[0,h+.40,0],[0,h+.56,-.03],[0,h+.69,-.08]],
        [.78,.74,.38,.051],"da9b4e",30);
      for (const r of [.54,.67,.743]) m.loop([0,h+.435-((r-.54)*.32),0],[r,r],.024,"9e6039",true);
      m.oval([.44,.87,.62],[.34,.36,.31],"764938",.09,20);
      m.loop([.44,1.001,.62],[.286,.285],.047,silk,true);
      m.oval([.44,1.023,.62],[.265,.069,.259],"eac59a",0,18);
      for (const i of [-1,0,1]) m.oval([.44+i*.12,.88,.907],[.038,.043,.017],ink,0,8);
      m.tube([[.44,1.08,.64],[.52,1.22,.61],[.73,1.30,.57]],[.027,.07,.004],"7ea64e",10);
      break;
    case "net":
      m.tube([[0,h+.25,-.08],[0,h+.42,-.074],[.11,h+.55,-.15],[.19,h+.65,-.31]],
        [.453,.407,.24,.018],cloth,18);
      m.loop([0,h+.34,.025],[.432,.356],.035,trim,true);
      m.oval([0,h+.37,.396],[.101,.125,.055],gold,0,12);
      m.pin([.45,.42,.40],[.55,1.53,.55],.053,"b17e53",12);
      m.loop([.59,1.73,.557],[.43,.48],.049,trim);
      for (const offset of [-.30,-.16,0,.16,.30]) {
        const extent = Math.sqrt(1.0-(offset/.43)**2);
        m.pin([.59+offset,1.73-.446*extent,.558],[.59+offset,1.73+.446*extent,.558],.012,"cfdfaf",6);
        m.pin([.59-.414*extent,1.73+offset,.558],[.59+.414*extent,1.73+offset,.558],.012,"cfdfaf",6);
      }
      break;
    case "crossbow":
      m.tube([[0,h+.24,.02],[0,h+.32,.03],[0,h+.57,-.035],[0,h+.63,-.07]],
        [.54,.56,.32,.038],cloth,16);
      m.loop([0,h+.30,.02],[.548,.41],.042,trim,true);
      m.tube([[0,h+.3,.436],[0,h+.49,.306],[0,h+.60,.08]],[.063,.084,.052],"a8b2ad",9);
      for (const side of sides) {
        for (let rivet = 1; rivet < 4; rivet++) {
          const x = side * (.13 + rivet*.084);
          m.oval([x,h+.306,.424-.052*rivet],[.029,.029,.014],"d1b589",0,8);
        }
      }
      m.pin([0,.71,.31],[0,.88,1.11],.108,leather,8);
      m.tube([[-.80,.91,.81],[-.56,.84,1.04],[-.31,.83,1.13],[0,.85,1.15],
        [.31,.83,1.13],[.56,.84,1.04],[.80,.91,.81]],[.047,.102,.092,.084,.092,.102,.047],trim,10);
      for (const side of sides) {
        m.pin([side*.78,.91,.814],[0,.80,.526],.013,silk,7);
        m.oval([side*.45,.97,.14],[.26,.16,.27],cloth,0,13);
        m.oval([side*.45,1.06,.20],[.091,.032,.083],trim,0,10);
      }
      m.tube([[0,.88,.91],[0,.89,1.29],[0,.89,1.47]],[.030,.060,.002],"d2e2d5",8);
      break;
    case "drum":
      m.loop([0,h+.23,.016],[.476,.386],.091,cloth,true);
      m.oval([0,h+.38,-.08],[.253,.263,.24],"e6ccb1",.21,16);
      m.oval([0,h+.25,.40],[.119,.107,.053],gold,0,13);
      m.tube([[0,.28,.58],[0,.38,.60],[0,.68,.65],[0,.81,.66]],
        [.39,.49,.515,.45],"542d70",20);
      m.loop([0,.31,.59],[.419,.419],.041,gold,true);
      m.loop([0,.738,.654],[.478,.478],.056,gold,true);
      m.tube([[0,.790,.66],[0,.837,.66]],[.442,.445],silk,26);
      m.loop([0,.842,.66],[.35,.35],.012,"bd906c",true);
      for (const x of [-.36,-.18,0,.18,.36]) {
        const z = .64 + Math.sqrt(.47**2-x*x);
        m.pin([x,.384,z-.03],[x+.055,.731,z-.027],.023,trim,7);
      }
      for (const side of sides) {
        m.pin([side*.52,.77,.60],[side*.68,1.22,.68],.033,gold);
        m.oval([side*.69,1.23,.68],[.079,.079,.073],"f28c67",0,10);
      }
      break;
    case "king":
      m.surface([[-.37,1.08,-.23],[-.60,.52,-.34],[-.51,.25,-.50],[.53,.25,-.57],[.60,.55,-.34],[.36,1.08,-.23]],"a52839");
      m.tube([[0,h+.29,.025],[0,h+.35,.025],[0,h+.49,-.035],[0,h+.53,-.04]],
        [.47,.49,.33,.29],gold,21);
      for (const side of sides) {
        m.tube([[side*.18,h+.37,.347],[side*.27,h+.49,.25],[side*.28,h+.69,.055],[side*.18,h+.86,-.23]],
          [.073,.072,.060,.010],"d45551",12);
        m.oval([side*.42,1.13,.13],[.24,.171,.26],gold,.10,13);
        m.oval([side*.44,1.20,.17],[.154,.093,.203],"aa513a",.20,12);
      }
      m.oval([0,h+.401,.446],[.12,.096,.049],"56babb",0,12);
      m.group("Weapon");
      m.pin([.55,.16,.33],[.64,2.52,.42],.074,"9e483b",12);
      for (const a of [.19,2.18]) {
        m.pin([.554,a,.34],[.637,a+.22,.40],.102,gold,15);
        m.oval([.599,a+.235,.38],[.099,.060,.087],silk,0,9);
      }
      break;
  }
}

module.exports = function monkey(kind) {
  const m = new Mesh(kind);
  const look = looks[kind];
  body(m,look,kind);
  face(m,look,kind);
  gear(m,kind,look);
  return m;
};
