// Genera los SVG de la app a partir del juego web (index.html).
// Uso: node tool/export_art.js ../primeras-palabras/palabritas/index.html
const fs = require('fs'), path = require('path');
const src = fs.readFileSync(process.argv[2], 'utf8');
const js = src.slice(src.lastIndexOf('<script>') + 8, src.lastIndexOf('</script>'));
const cut = (a, b) => { const i = js.indexOf(a), j = js.indexOf(b, i); if (i < 0 || j < 0) throw new Error('No encontré ' + a); return js.slice(i, j); };
const code = [
  cut('const W = [', 'const KEY'),
  cut('/* ---------- Dibujo: Pío', '/* ---------- Mapa ---------- */'),
  cut('/* ---------- Mapa ---------- */', 'const scrollToCur'),
  cut('/* ---------- Escena para aprender', 'const setLine'),
].join('\n');
let out = '';
const $ = () => ({ set innerHTML(v) { out = v }, set textContent(v) {} });
const S = { done: {}, open: 1 };
const api = new Function('$', 'S', code + '\nreturn {W,ART,INK,PIO,COCO,tree,bush,cloud,drawMap,H,N,pts,SYL,SCENE};')($, S);
const clean = s => s
  .replace(/\sclass="[^"]*"/g, '')
  .replace(/\sstyle="animation-delay:[^"]*"/g, '')
  .replace(/var\(--sand\)/g, '#f6dfa8');
const svg = (vb, body, extra = '') => clean(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="${vb}"${extra}>${body}</svg>`);
const ascii = k => k.normalize('NFD').replace(/[̀-ͯ]/g, '');
const write = (f, s) => { fs.mkdirSync(path.dirname(f), { recursive: true }); fs.writeFileSync(f, s); };
const G = b => `<g stroke="${api.INK}" stroke-width="5" stroke-linejoin="round" stroke-linecap="round">${b}</g>`;

// Palabras
for (const k of Object.keys(api.ART)) {
  write(`assets/art/${ascii(k)}.svg`, svg('0 0 200 200', `<ellipse cx="100" cy="188" rx="62" ry="8" fill="#000" fill-opacity=".08"/>${G(api.ART[k])}`));
}
// Personajes
write('assets/chars/pio.svg', svg('-52 -66 104 118', api.PIO));
write('assets/chars/coco.svg', svg('-42 -86 84 140', api.COCO));
// Escena
const land = api.SCENE.match(/<svg class="land"[\s\S]*?<\/svg>/)[0]
  .replace('<svg class="land"', '<svg xmlns="http://www.w3.org/2000/svg"');
// Relleno debajo de las curvas de la tierra: algunos lectores de SVG dejan huecos en las olas.
write('assets/scene/land.svg', clean(land).replace('<rect y="71" width="400" height="6" fill="#7bc950"/>',
  '<rect y="71" width="400" height="9" fill="#7bc950"/><rect y="79" width="400" height="21" fill="#8a5631"/>'));
write('assets/scene/tree.svg', svg('-40 -40 80 80', api.tree(0, 0, 1)));
write('assets/scene/bush.svg', svg('-28 -24 56 40', api.bush(0, 0)));
write('assets/scene/cloud.svg', svg('-60 -34 120 50', api.cloud(0, 0, 1)));
write('assets/scene/sun.svg', svg('-50 -50 100 100', '<circle r="44" fill="#ffe066" fill-opacity=".35"/><circle r="32" fill="#ffe066"/>'));
// Mapa: fondo sin nodos, sin Pío y sin textos (los pone Flutter)
api.W.forEach = () => {};
api.drawMap();
let map = out.replace(/<g id="pio"[\s\S]*?<\/g><\/g>/, '')
  .replace(/<g transform="translate\(200 [\d.]+\)"><text[\s\S]*?<\/g>/, '')
  .replace(/<svg viewBox="([^"]+)"[^>]*>/, '<svg xmlns="http://www.w3.org/2000/svg" viewBox="$1">')
  .replace(/stroke="url\(#wa\)"/g, 'stroke="#74cff2"');
write('assets/map/map_bg.svg', clean(map));
// Datos para Dart
fs.writeFileSync('tool/export_info.json', JSON.stringify({ H: api.H, N: api.N, pts: api.pts, SYL: api.SYL, art: Object.keys(api.ART) }, null, 1));
console.log('ok', Object.keys(api.ART).length, 'dibujos, H=', api.H);
