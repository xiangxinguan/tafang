const path = require("node:path");
const monkey = require("./monkeys.cjs");
const animal = require("./animals.cjs");

const folder = path.join(__dirname, "../../game/assets/models");
for (const [sculpt,kinds] of [
  [monkey,["dart","coconut","net","crossbow","drum","king"]],
  [animal,["mouse","weasel","beetle","raccoon","fox","bear"]],
]) {
  for (const kind of kinds) {
    const model = sculpt(kind);
    model.save(path.join(folder,kind+".glb"));
    const count = model.groups.reduce((sum, part) => sum + part.triangles.length/3,0);
    console.log(kind + " " + Math.round(count) + " triangles");
  }
}
