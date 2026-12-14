const {Mesh} = require("./mesh.cjs");
const {blend, shaded} = require("./palette.cjs");
const gearDetails = require("./monkey_gear_detail.cjs");

const looks = {
  dart: {fur:"824526", light:"b36b39", pale:"eeb580", cloth:"375e43", trim:"d8bb78",
    body:[.34,.46,.29], head:[.47,.46,.42], eye:1, iris:"ad7642", h:1.44},
  coconut: {fur:"9d5d2e", light:"c58548", pale:"edb381", cloth:"744334", trim:"e2a964",
    body:[.56,.50,.43], head:[.56,.402,.43], eye:.93, iris:"915732", h:1.38},
  net: {fur:"524950", light:"807283", pale:"dfad8f", cloth:"246a78", trim:"9dd3b9",
    body:[.28,.53,.26], head:[.39,.49,.36], eye:.96, iris:"56877b", h:1.62},
  crossbow: {fur:"613e31", light:"9a664a", pale:"cb9166", cloth:"3a4d56", trim:"bd8651",
    body:[.49,.49,.35], head:[.49,.39,.396], eye:.82, iris:"a47741", h:1.45},
  drum: {fur:"9e8070", light:"d2bfb0", pale:"efcbaa", cloth:"51356c", trim:"e3aa71",
    body:[.45,.43,.34], head:[.47,.40,.358], eye:.89, iris:"705650", h:1.36},
  king: {fur:"78412e", light:"bf7040", pale:"e9af7a", cloth:"9c3439", trim:"efbc67",
    body:[.41,.54,.33], head:[.44,.45,.385], eye:.88, iris:"be8b4e", h:1.61},
};
const ink = "30232a", leather = "754131", gold = "e3ad4e", silk = "fff0bf";
const sides = [-1, 1];
const stances = {
  dart: {width:.69, stride:.125, left:[-.08,.02,-.09], right:[.008,.02,.039], tail:1},
  coconut: {width:.77, stride:.04, left:[-.062,-.07,.01], right:[-.095,.019,.077], tail:1},
  net: {width:.60, stride:.097, left:[-.023,-.093,-.01], right:[.169,.06,.014], tail:1},
  crossbow: {width:.87, stride:-.113, left:[.066,.052,.184], right:[-.099,.016,.175], tail:-1},
  drum: {width:.71, stride:-.026, left:[-.023,.072,-.008], right:[.024,.074,.021], tail:1},
  king: {width:.79, stride:.063, left:[-.061,-.012,-.074], right:[.078,.119,-.03], tail:-1},
};

function face(m, look, kind) {
  const {head:[x,y,z], h, fur, light, pale, eye, iris} = look;
  const stern = kind === "crossbow" || kind === "king";
  const skin = shaded(blend(pale,"884f42",.44), blend(pale,"ffe4b7",.44));
  m.finish = "fur";
  m.oval([0,h,.04],[x,y,z],shaded(blend(fur,"30262d",.29),light),0,23);
  for (const side of sides) {
    const ear = kind === "net" ? .17 : kind === "coconut" ? .23 : .19;
    m.finish = "fur";
    m.oval([side*x*.91,h+.015,.012],[ear,.23,.136],shaded(fur,light),-.12,16);
    m.finish = "skin";
    m.oval([side*x*1.01,h+.025,.109],[ear*.66,.16,.058],shaded("a75d54","e5a690"),.1,13);
    m.oval([side*x*1.06,h+.011,.148],[ear*.31,.084,.028],"a05f55",-.20,9);
    const ex = side*x*.365;
    m.oval([ex,h+.034,z*.79],[x*.52,y*.525,.112],skin,0,17);
    m.oval([side*x*.60,h-.097,z*.82],[x*.225,.095,.042],blend(pale,"c26d61",.33),0,10);

    m.finish = "gloss";
    const ey = h + (stern ? .047 : .064);
    m.oval([ex,ey,z+.011],[.112*eye,.132*eye,.053],ink,0,15);
    m.oval([ex+side*.008,ey-.004,z+.033],[.096*eye,.106*eye,.052],"fff0d8",0,15);
    m.oval([ex-side*.008,ey,z+.079],[.071*eye,.087*eye,.037],shaded("54362d",iris),0,16);
    m.oval([ex-side*.012,ey+.005,z+.109],[.046*eye,.059*eye,.019],"201b20",0,13);
    m.oval([ex-.027,ey+.042,z+.124],[.020,.022,.009],"fff6ea",0,8);
    m.oval([ex+.025,ey-.025,z+.115],[.011,.010,.007],"f5d397",0,7);

    m.finish = "fur";
    const brow = kind === "drum" ? "e2c8b4" : blend(fur,ink,.45);
    m.curve([[ex-side*.100,h+(stern ? .135 : .181),z+.036],
      [ex,h+(stern ? .193 : .228),z+.014],[ex+side*.105,h+.166,z-.009]],
      [.021,stern ? .045 : .033,.008],brow,8);
    for (let j = 0; j < 3; j++) {
      const x0 = side*x*(.70+.074*j), y0 = h-.08-j*.075;
      const tip = kind === "drum" ? "e1cab6" : j === 0 ? light : blend(light,fur,.42);
      m.blade([[x0,y0,z*.81],[x0+side*.05,y0-.075,z*.79],
        [x0+side*(stern ? .160 : .12),y0-.144,z*.64]], [.064,.047,.004], [.033,.024,.004], tip);
    }
  }
  m.finish = "skin";
  m.oval([0,h-.114,z*.96],[x*(kind === "coconut" ? .58 : .54),.145,.129],skin,0,19);
  m.oval([0,h-.200,z+.057],[x*.39,.064,.068],blend(pale,"f6d5a4",.43),0,12);
  m.finish = "gloss";
  m.oval([0,h-.057,z+.119],[stern ? .098 : .086,.054,.054],"49302f",0,14);
  m.oval([-.021,h-.039,z+.158],[.033,.012,.010],"a97b6a",0,8);
  m.finish = "skin";
  const smile = stern ? .153 : .132;
  m.curve([[-.113,h-smile,z+.105],[0,h-.180,z+.129],[.104,h-smile+.012,z+.11]],
    [.009,.015,.008],"743e37",7);
  if (kind === "net") {
    m.finish = "cloth";
    m.tube([[-.23,h-.17,z+.04],[0,h-.252,z+.095],[.23,h-.17,z+.04]],
      [.064,.055,.059],look.cloth,12);
  }
}

function body(m, look, kind) {
  const {body:[width,height,depth], h, cloth, trim, fur, pale, light} = look;
  const chest = h-.72;
  const stance = stances[kind];
  m.finish = "cloth";
  m.oval([0,chest,0],[width,height,depth],shaded(blend(cloth,ink,.40),cloth),0,18);
  m.oval([0,chest-.10,depth*.81],[width*.62,height*.71,.107],
    shaded(cloth,blend(cloth,trim,.26)),0,16);
  m.loop([0,chest+.09,0],[width*.97,depth*.96],.036,trim,true);
  m.finish = "leather";
  m.loop([0,chest-.19,0],[width*.87,depth*.93],.048,leather,true);
  m.finish = "metal";
  m.oval([0,chest-.205,depth*.98],[.109,.075,.034],trim,0,10);
  m.finish = "cloth";
  for (let stitch = -2; stitch <= 2; stitch++) {
    const x = stitch * width * .22;
    m.pin([x,chest+.035,depth+.047],[x+.028,chest+.067,depth+.049],.010,trim,6);
  }
  for (const side of sides) {
    const foot = width*stance.width, wrist = stance[side < 0 ? "left" : "right"];
    const palm = side*(width+.06)+wrist[0], palmY = chest+.08+wrist[1], palmZ = depth+.25+wrist[2];
    const step = side*stance.stride;
    m.finish = "fur";
    m.oval([side*foot,.26,.015+step],[.17,.25,.18],shaded(fur,light),0,13);
    m.finish = "skin";
    m.oval([side*foot,.123,.17+step],[.173,.115,.235],shaded(blend(pale,leather,.37),pale),0,14);
    for (let toe = -1; toe <= 1; toe++) {
      m.oval([side*foot+toe*.082,.102,.349+step],[.047,.049,.074],blend(pale,trim,.16),0,8);
    }
    const shoulder = [side*width*.77,chest+.26,.05], elbow = [palm+side*.035,chest-.034,palmZ*.49];
    const hand = [palm,palmY,palmZ];
    m.finish = "fur";
    m.curve([shoulder,elbow,hand],[.149,.139,.095],light,12);
    m.finish = "leather";
    m.pin([palm,palmY-.060,palmZ-.114],[palm,palmY-.038,palmZ-.061],.123,trim,11);
    m.finish = "skin";
    m.oval(hand,[.127,.130,.132],shaded(blend(pale,leather,.28),pale),0,13);
    for (let finger = 0; finger < 3; finger++) {
      m.oval([palm+side*.068,palmY+.05-finger*.053,palmZ+.099],
        [.056,.034,.043],blend(pale,light,finger*.12),0,8);
    }
    m.oval([palm-side*.097,palmY+.059,palmZ+.046],[.052,.067,.054],pale,-.3,10);
  }
  m.finish = "fur";
  const t = kind === "king" || kind === "net" ? 1.0 : .79;
  const tail = [[.17,.54,-depth*.7],[.40,.46,-.42],[.67,.54,-.48],[t,.81,-.43],
    [t-.11,1.05,-.35],[t-.28,1.05,-.26],[t-.34,.93,-.20]];
  m.curve(tail.map(([x,y,z]) => [x*stance.tail,y,z]),[.118,.111,.10,.076,.060,.043,.013],fur,12);
}

function gear(m, k, look) {
  const {h, cloth, trim} = look;
  m.finish = "cloth";
  switch (k) {
    case "dart":
      m.oval([0,h+.28,-.036],[.433,.213,.414],shaded(cloth,"5a8b59"),-.12,19);
      m.loop([0,h+.29,.01],[.444,.392],.046,trim,true);
      m.finish = "wood";
      m.tube([[.41,.57,.41],[.48,1.08,.67],[.54,1.55,.88],[.59,1.87,.99]],
        [.093,.083,.070,.066],"99ba62",12);
      for (const t of [0,.33,.68,1]) {
        m.pin([.42+.17*t,.64+1.22*t,.45+.54*t],[.422+.17*t,.686+1.22*t,.46+.54*t],.099,trim,11);
      }
      m.oval([.595,1.887,.998],[.043,.02,.037],ink,0,9);
      break;
    case "coconut":
      m.finish = "wood";
      m.tube([[0,h+.34,0],[0,h+.40,0],[0,h+.56,-.03],[0,h+.69,-.08]],
        [.78,.74,.38,.051],"da9b4e",30);
      for (const r of [.54,.67,.743]) m.loop([0,h+.435-((r-.54)*.32),0],[r,r],.024,"9e6039",true);
      m.finish = "leather";
      m.oval([.44,.87,.62],[.34,.36,.31],shaded("4c2926","a06646"),.09,20);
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
      m.finish = "metal";
      m.tube([[0,h+.23,.02],[0,h+.27,.01],[0,h+.389,-.02],[0,h+.53,-.044],[0,h+.586,-.075]],
        [.478,.54,.50,.317,.047],cloth,18);
      m.loop([0,h+.30,.02],[.548,.41],.042,trim,true);
      m.tube([[0,h+.3,.436],[0,h+.49,.306],[0,h+.60,.08]],[.063,.084,.052],"a8b2ad",9);
      for (const side of sides) {
        for (let rivet = 1; rivet < 4; rivet++) {
          const x = side * (.13 + rivet*.084);
          m.oval([x,h+.306,.424-.052*rivet],[.029,.029,.014],"d1b589",0,8);
        }
      }
      m.finish = "wood";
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
      m.finish = "wood";
      m.tube([[0,.28,.58],[0,.38,.60],[0,.68,.65],[0,.81,.66]],
        [.39,.49,.515,.45],"542d70",20);
      m.finish = "metal";
      m.loop([0,.31,.59],[.419,.419],.041,gold,true);
      m.loop([0,.738,.654],[.478,.478],.056,gold,true);
      m.finish = "leather";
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
      m.finish = "metal";
      m.tube([[0,h+.29,.025],[0,h+.35,.025],[0,h+.49,-.035],[0,h+.53,-.04]],
        [.47,.49,.33,.29],gold,21);
      for (const side of sides) {
        m.tube([[side*.18,h+.37,.347],[side*.27,h+.49,.25],[side*.28,h+.69,.055],[side*.18,h+.86,-.23]],
          [.073,.072,.060,.010],"d45551",12);
        m.oval([side*.42,1.13,.13],[.24,.171,.26],gold,.10,13);
        m.oval([side*.44,1.20,.17],[.154,.093,.203],"aa513a",.20,12);
      }
      m.oval([0,h+.401,.446],[.12,.096,.049],"56babb",0,12);
      gearDetails.crown(m, look);
      m.group("Weapon");
      m.finish = "wood";
      m.pin([.55,.16,.33],[.64,2.52,.42],.074,"9e483b",12);
      m.finish = "metal";
      for (const a of [.19,2.18]) {
        m.pin([.554,a,.34],[.637,a+.22,.40],.102,gold,15);
        m.oval([.599,a+.235,.38],[.099,.060,.087],silk,0,9);
      }
      break;
  }
  if (k !== "king") gearDetails[k](m, look);
}

module.exports = function monkey(kind) {
  const m = new Mesh(kind);
  const look = looks[kind];
  body(m,look,kind);
  face(m,look,kind);
  gear(m,kind,look);
  return m;
};
