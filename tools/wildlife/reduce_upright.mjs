// Run from the scratch directory containing the extracted .i and .v files.
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { pathToFileURL } from 'node:url';

const require = createRequire(path.resolve('package.json'));
const { MeshoptSimplifier } = await import(pathToFileURL(require.resolve('meshoptimizer')));
await MeshoptSimplifier.ready;

function read(name, Type) {
  const bytes = fs.readFileSync(name);
  return new Type(bytes.buffer, bytes.byteOffset, bytes.byteLength / Type.BYTES_PER_ELEMENT);
}

for (const kind of process.argv.slice(2)) {
  const vertices = read(kind + '.v', Float32Array);
  const indices = read(kind + '.i', Uint32Array);
  const count = vertices.length / 8;
  const positions = new Float32Array(count * 3);
  const attrs = new Float32Array(count * 5);
  for (let j = 0; j < count; j++) {
    for (let k = 0; k < 3; k++) positions[j * 3 + k] = vertices[j * 8 + k];
    for (let k = 0; k < 5; k++) attrs[j * 5 + k] = vertices[j * 8 + 3 + k];
  }
  // Protect texture seams in close-up. Both variants start from the full-resolution sculpt.
  for (const hd of [true, false]) {
    const target = hd ? 300000 : kind === 'bear' ? 30000 : 22000;
    const flags = hd ? ['RegularizeLight'] : ['RegularizeLight', 'Permissive', 'Prune'];
    const weights = hd ? [1, 1, .12, .12, .12] : [.54, .54, .075, .075, .075];
    const [faces, error] = MeshoptSimplifier.simplifyWithAttributes(
      indices, positions, 3, attrs, 5, weights, null, target * 3, hd ? .006 : .028, flags
    );
    const name = kind + (hd ? '.gallery' : '.battle');
    console.log(name, faces.length / 3, error);
    fs.writeFileSync(name, faces);
  }
}
