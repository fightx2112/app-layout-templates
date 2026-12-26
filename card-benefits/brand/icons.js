// Regenerates every app icon from logo.svg: node brand/icons.js
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path');
const app = path.join(__dirname, '..', 'app');
const base = fs.readFileSync(path.join(__dirname, 'logo.svg'), 'utf8');
// Colours in the order of `tokens`: background, back card, middle card (top,
// bottom), front card (light, mid, dark). Keep the names in step with
// lib/app_icon.dart.
const tokens = ['#0B0B0C', '#6E5626', '#C9A355', '#7C5C22', '#F8E7B4', '#D4AF62', '#9A7430'];
const colors = {
  classic: tokens,
  gold: ['#D9BC7A', '#9C7F45', '#4A3A18', '#2C2210', '#3A3428', '#1B1813', '#0B0B0C'],
  emerald: ['#10261F', '#3F6B4A', '#9DC257', '#577A2C', '#EBFFB8', '#C8F169', '#7FA238'],
  midnight: ['#070D19', '#2F4C7A', '#6E9BDD', '#35588F', '#E3EFFF', '#9CC3FF', '#5B87CC'],
  ivory: ['#FAF6EC', '#D8C69B', '#B29149', '#7A5F24', '#B8964C', '#8A6A22', '#4E3B12'],
};
const svg = palette =>
  tokens.reduce((s, from, i) => s.replaceAll(from, `__${i}__`), base)
    .replace(/__(\d)__/g, (_, i) => palette[i]);
const cap = s => s[0].toUpperCase() + s.slice(1);
const densities = { mdpi: 48, hdpi: 72, xhdpi: 96, xxhdpi: 144, xxxhdpi: 192 };
const assets = path.join(app, 'ios/Runner/Assets.xcassets');
const targets = []; // [file, pixels, colorway]

const primary = path.join(assets, 'AppIcon.appiconset');
for (const i of JSON.parse(fs.readFileSync(path.join(primary, 'Contents.json'))).images)
  targets.push([path.join(primary, i.filename), parseFloat(i.size) * parseInt(i.scale), 'classic']);
for (const name of Object.keys(colors)) {
  const suffix = name === 'classic' ? '' : '_' + name;
  for (const [d, s] of Object.entries(densities))
    targets.push([path.join(app, `android/app/src/main/res/mipmap-${d}/ic_launcher${suffix}.png`), s, name]);
  targets.push([path.join(app, `assets/icons/${name}.png`), 192, name]);
  if (name === 'classic') continue;
  const set = path.join(assets, `AppIcon-${cap(name)}.appiconset`);
  fs.mkdirSync(set, { recursive: true });
  fs.writeFileSync(path.join(set, 'Contents.json'), JSON.stringify({
    images: [{ filename: 'icon.png', idiom: 'universal', platform: 'ios', size: '1024x1024' }],
    info: { author: 'xcode', version: 1 },
  }, null, 2) + '\n');
  targets.push([path.join(set, 'icon.png'), 1024, name]);
}
for (const [f, s] of [['favicon.png', 32], ['icons/Icon-192.png', 192], ['icons/Icon-512.png', 512],
  ['icons/Icon-maskable-192.png', 192], ['icons/Icon-maskable-512.png', 512]])
  targets.push([path.join(app, 'web', f), s, 'classic']);

(async () => {
  fs.mkdirSync(path.join(app, 'assets/icons'), { recursive: true });
  const b = await chromium.launch();
  const p = await b.newPage();
  for (const [file, size, name] of targets) {
    const s = Math.round(size);
    await p.setViewportSize({ width: s, height: s });
    await p.setContent('<style>body{margin:0}svg{display:block;width:100vw;height:100vh}</style>' + svg(colors[name]));
    await p.screenshot({ path: file });
  }
  await b.close();
  console.log(targets.length, 'icons written');
})();
