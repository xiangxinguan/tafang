const fs = require("node:fs");
const TAU = Math.PI * 2;
const add = (a, b) => a.map((value, i) => value + b[i]);
const sub = (a, b) => a.map((value, i) => value - b[i]);
const mul = (a, factor) => a.map(value => value * factor);
const dot = (a, b) => a.reduce((sum, value, i) => sum + value * b[i], 0);
const cross = (a, b) => [a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0]];
const normal = p => mul(p, 1 / (Math.hypot(...p) || 1));
const rotate = ([x,y,z], angle) => [x,y*Math.cos(angle)-z*Math.sin(angle),y*Math.sin(angle)+z*Math.cos(angle)];
const linear = byte => {
  const n = byte / 255;
  return n <= .04045 ? n / 12.92 : ((n + .055) / 1.055)**2.4;
};
// The character shader reads this index from TEXCOORD_0 to shade one mesh without extra surfaces.
const finishes = {paint: 0, fur: 1, skin: 2, cloth: 3, wood: 4, leather: 5, metal: 6, gloss: 7, shell: 8};

class Mesh {
  constructor(kind) {
    this.kind = kind;
    this.groups = [];
    this.pigments = new Map();
    this.finish = "paint";
    this.group("Body");
  }

  group(name, origin = [0,0,0]) {
    this.part = {name, origin, points: [], normals: [], colors: [], surface: [], triangles: []};
    this.groups.push(this.part);
  }

  vertex(point, norm, pigment) {
    const part = this.part;
    const i = part.points.length / 3;
    part.points.push(...sub(point, part.origin));
    part.normals.push(...normal(norm));
    if (!this.pigments.has(pigment)) {
      const rgb = Number.parseInt(pigment, 16);
      this.pigments.set(pigment, [linear(rgb >> 16), linear(rgb >> 8 & 255), linear(rgb & 255), 1]);
    }
    part.colors.push(...this.pigments.get(pigment));
    part.surface.push(finishes[this.finish] / 8, 0.5);
    return i;
  }

  triangle(i, j, k) {
    const {points, normals, triangles} = this.part;
    const coords = (stream, offset) => stream.slice(offset * 3, offset * 3 + 3);
    const a = coords(points, i), b = coords(points, j), c = coords(points, k);
    const face = cross(sub(b, a), sub(c, a));
    if (dot(face, face) < .0000000001) return;
    const average = add(coords(normals, i), add(coords(normals, j), coords(normals, k)));
    if (dot(face, average) < 0) [j, k] = [k, j];
    triangles.push(i, j, k);
  }

  stitch(rows) {
    for (let row = 0; row < rows.length - 1; row++) {
      for (let col = 0; col < rows[row].length; col++) {
        const next = (col + 1) % rows[row].length;
        this.triangle(rows[row][col], rows[row+1][col], rows[row+1][next]);
        this.triangle(rows[row][col], rows[row+1][next], rows[row][next]);
      }
    }
  }

  oval(center, radii, color, tilt = 0, sides = 14) {
    const rows = [], rings = Math.max(4, Math.ceil(sides * .62));
    for (let j = 0; j <= rings; j++) {
      const t = Math.PI * j / rings, row = [];
      for (let i = 0; i < sides; i++) {
        const a = TAU * i / sides;
        const unit = [Math.sin(t)*Math.cos(a), Math.cos(t), Math.sin(t)*Math.sin(a)];
        const offset = unit.map((value, dim) => value * radii[dim]);
        const n = unit.map((value, dim) => value / radii[dim]);
        const shade = typeof color === "function" ? color(unit) : color;
        row.push(this.vertex(add(center, rotate(offset, tilt)), rotate(n, tilt), shade));
      }
      rows.push(row);
    }
    this.stitch(rows);
  }

  tube(points, radii, color, sides = 10) {
    const rows = [];
    for (let i = 0; i < points.length; i++) {
      const previous = Math.max(0, i - 1), next = Math.min(points.length - 1, i + 1);
      const delta = sub(points[next], points[previous]);
      const axis = normal(delta);
      const seed = Math.abs(axis[0]) > .82 ? [0,0,1] : [1,0,0];
      const u = normal(cross(axis, seed)), v = cross(axis, u);
      const slope = (radii[next] - radii[previous]) / (Math.hypot(...delta) || 1);
      const row = [];
      for (let j = 0; j < sides; j++) {
        const phi = TAU * j / sides;
        const radial = add(mul(u, Math.cos(phi)), mul(v, Math.sin(phi)));
        row.push(this.vertex(add(points[i], mul(radial, radii[i])), sub(radial, mul(axis,slope)), color));
      }
      rows.push(row);
    }
    this.stitch(rows);
    for (const i of [0, rows.length - 1]) {
      const direction = normal(sub(points[i], points[i === 0 ? 1 : i-1]));
      const center = this.vertex(points[i], direction, color);
      for (let j = 0; j < sides; j++) {
        const at = rows[i][j] * 3;
        const a = this.vertex(add(this.part.points.slice(at,at+3),this.part.origin), direction, color);
        const next = rows[i][(j + 1) % sides] * 3;
        const b = this.vertex(add(this.part.points.slice(next,next+3),this.part.origin), direction, color);
        this.triangle(center, a, b);
      }
    }
  }

  pin(a, b, radius, color, sides = 10) {
    this.tube([a, b], [radius, radius], color, sides);
  }

  blade(points, widths, depths, color) {
    const rows = points.map((point, i) => {
      const before = points[Math.max(0, i - 1)], after = points[Math.min(i + 1, points.length - 1)];
      const axis = normal(sub(after, before));
      const seed = Math.abs(axis[2]) > .91 ? [0,1,0] : [0,0,1];
      const edge = normal(cross(seed, axis));
      const face = cross(axis, edge);
      return Array.from({length: 8}, (_, j) => {
        const angle = TAU * j / 8, u = Math.cos(angle), v = Math.sin(angle);
        const offset = add(mul(edge, u * widths[i]), mul(face, v * depths[i]));
        const n = add(mul(edge, u / Math.max(widths[i], .008)), mul(face, v / Math.max(depths[i], .008)));
        return this.vertex(add(point, offset), n, color);
      });
    });
    this.stitch(rows);
  }

  curve(points, radii, color, sides = 10) {
    const centerline = [], widths = [];
    for (let i = 0; i < points.length - 1; i++) {
      const a = points[Math.max(0, i-1)], b = points[i], c = points[i+1];
      const d = points[Math.min(points.length - 1, i+2)];
      for (let sample = 0; sample < 3; sample++) {
        const t = sample / 3, t2 = t*t, t3 = t2*t;
        centerline.push(b.map((value,j) => .5*(2*value + (-a[j]+c[j])*t
          + (2*a[j]-5*value+4*c[j]-d[j])*t2 + (-a[j]+3*value-3*c[j]+d[j])*t3)));
        widths.push(radii[i]*(1-t) + radii[i+1]*t);
      }
    }
    centerline.push(points.at(-1));
    widths.push(radii.at(-1));
    this.tube(centerline,widths,color,sides);
  }

  loop(center, radius, thickness, color, flat = false) {
    const points = Array.from({length: 33}, (_, i) => {
      const phase = TAU*i/32, x = Math.cos(phase)*radius[0], y = Math.sin(phase)*radius[1];
      return add(center, flat ? [x,0,y] : [x,y,0]);
    });
    this.tube(points, points.map(() => thickness), color, 6);
  }

  surface(points, color) {
    const direction = normal(cross(sub(points[1],points[0]),sub(points[2],points[0])));
    for (const n of [direction, mul(direction, -1)]) {
      const ids = points.map(point => this.vertex(point,n,color));
      for (let i = 1; i < ids.length - 1; i++) this.triangle(ids[0],ids[i],ids[i+1]);
    }
  }

  save(filename) {
    const chunks = [], bufferViews = [], accessors = [], meshes = [];
    const nodes = [{name: this.kind, children: []}];
    let offset = 0;
    function access(array, type, dimensions, target, position = false) {
      const blob = Buffer.from(array.buffer);
      bufferViews.push({buffer: 0, byteOffset: offset, byteLength: blob.length, target});
      const padding = (4 - blob.length % 4) % 4;
      chunks.push(blob, Buffer.alloc(padding));
      offset += blob.length + padding;
      const value = {bufferView: bufferViews.length-1, componentType: type, count: array.length/dimensions,
        type: ["SCALAR","VEC2","VEC3","VEC4"][dimensions-1]};
      if (position) {
        value.min = [Infinity,Infinity,Infinity];
        value.max = [-Infinity,-Infinity,-Infinity];
        for (let i = 0; i < array.length; i++) {
          value.min[i % 3] = Math.min(value.min[i % 3], array[i]);
          value.max[i % 3] = Math.max(value.max[i % 3], array[i]);
        }
      }
      return accessors.push(value)-1;
    }
    for (const part of this.groups) {
      const attributes = {
        POSITION: access(new Float32Array(part.points),5126,3,34962,true),
        NORMAL: access(new Float32Array(part.normals),5126,3,34962),
        COLOR_0: access(new Float32Array(part.colors),5126,4,34962),
        TEXCOORD_0: access(new Float32Array(part.surface),5126,2,34962),
      };
      const index = access(new Uint16Array(part.triangles),5123,1,34963);
      const mesh = meshes.push({name: part.name, primitives: [{attributes, indices: index, material: 0}]})-1;
      nodes[0].children.push(nodes.push({name: part.name, translation: part.origin, mesh})-1);
    }
    const description = {asset: {version: "2.0", generator: "Orchard character models"},
      scene: 0, scenes: [{nodes:[0]}], nodes, meshes, materials: [{pbrMetallicRoughness: {metallicFactor:0}}],
      buffers: [{byteLength:offset}], bufferViews, accessors};
    const json = Buffer.from(JSON.stringify(description));
    const padding = Buffer.alloc((4 - json.length % 4) % 4, 32);
    const binary = Buffer.concat(chunks);
    const header = Buffer.alloc(20), binHeader = Buffer.alloc(8);
    header.write("glTF");
    header.writeUInt32LE(2,4);
    header.writeUInt32LE(28 + json.length + padding.length + binary.length,8);
    header.writeUInt32LE(json.length + padding.length,12);
    header.write("JSON",16);
    binHeader.writeUInt32LE(binary.length);
    binHeader.writeUInt32LE(0x004e4942,4);
    fs.writeFileSync(filename, Buffer.concat([header,json,padding,binHeader,binary]));
  }
}

module.exports = {Mesh, TAU};
