// Exports the clay icons of src/shared/ui/quest-icons as static SVG image sets for the iOS asset catalog.
// Run from the repository root: `node ios/scripts/export-icons.mjs` (or `make icons` in ios/).
// Each icon gets two sets: `<name>-sm` (small sizes, details hidden as on the web) and `<name>-lg` (32pt and up).
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';
import { JSDOM } from 'jsdom';
import { createElement } from 'react';
import { renderToStaticMarkup } from 'react-dom/server';
import { build } from 'rolldown';

const root = resolve(import.meta.dirname, '../..');
const out = join(root, 'ios/ReadingQuest/Resources/Assets.xcassets/Icons');

// Inside node_modules so the bundle resolves react from the repository.
mkdirSync(join(root, 'node_modules/.cache'), { recursive: true });
const temp = mkdtempSync(join(root, 'node_modules/.cache/quest-icons-'));
const bundle = join(temp, 'icons.mjs');
await build({
  input: join(root, 'src/shared/ui/quest-icons/icons.tsx'),
  external: (id) => id === 'react' || id.startsWith('react/'),
  output: { file: bundle, format: 'esm' },
  logLevel: 'silent',
});
const icons = await import(pathToFileURL(bundle).href);
rmSync(temp, { recursive: true, force: true });

/** IconQuest → quest, MedalFirstPage → medal-first-page. */
const assetName = (exportName) =>
  exportName
    .replace(/^Icon/, '')
    .replace(/([a-z0-9])([A-Z])/g, '$1-$2')
    .toLowerCase();

/** Removes what only the web needs: classes, motion styles, aria; hides small-size details like `.is-sm .i-detail`. */
function staticSvg(markup, detail) {
  const { document } = new JSDOM(`<body>${markup}</body>`, { contentType: 'text/html' }).window;
  const svg = document.querySelector('svg');
  if (detail === 'sm') svg.querySelectorAll('.i-detail').forEach((node) => node.remove());
  svg.querySelectorAll('text').forEach((node) => node.textContent?.trim() || node.remove());
  for (const node of [svg, ...svg.querySelectorAll('*')]) {
    for (const attribute of ['class', 'style', 'aria-hidden', 'overflow']) node.removeAttribute(attribute);
  }
  svg.setAttribute('xmlns', 'http://www.w3.org/2000/svg');
  svg.setAttribute('width', '24');
  svg.setAttribute('height', '24');
  return `${svg.outerHTML}\n`;
}

rmSync(out, { recursive: true, force: true });
mkdirSync(out, { recursive: true });
writeFileSync(join(out, 'Contents.json'), JSON.stringify({ info: { author: 'xcode', version: 1 } }, null, 2));

const names = Object.keys(icons)
  .filter((name) => /^(Icon|Medal)[A-Z]/.test(name) && typeof icons[name] === 'function')
  .sort();
/** Extra variants: the level shield without its value (iOS draws the number) and the filled star. */
const VARIANTS = [
  { exportName: 'IconLevel', name: 'level-shield', props: { value: '' } },
  { exportName: 'IconStar', name: 'star-filled', props: { filled: true } },
];
const sets = [...names.map((exportName) => ({ exportName, name: assetName(exportName), props: {} })), ...VARIANTS];

for (const { exportName, name: base, props } of sets) {
  for (const detail of ['sm', 'lg']) {
    const name = `${base}-${detail}`;
    const dir = join(out, `${name}.imageset`);
    mkdirSync(dir);
    writeFileSync(
      join(dir, `${name}.svg`),
      staticSvg(renderToStaticMarkup(createElement(icons[exportName], { ...props, detail })), detail),
    );
    writeFileSync(
      join(dir, 'Contents.json'),
      JSON.stringify(
        {
          images: [{ filename: `${name}.svg`, idiom: 'universal' }],
          info: { author: 'xcode', version: 1 },
          properties: { 'preserves-vector-representation': true, 'template-rendering-intent': 'original' },
        },
        null,
        2,
      ),
    );
  }
}
console.log(`Exported ${sets.length} icons × 2 sizes to ${out}`);
