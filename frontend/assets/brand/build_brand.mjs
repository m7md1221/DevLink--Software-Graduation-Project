// Writes the DevLink logo sources (SVG) and an HTML page used to render the PNG exports.
// Run: node assets/brand/build_brand.mjs   (from frontend/). Renders are made by render_brand.mjs.
import fs from 'node:fs';
import path from 'node:path';

const dir = path.dirname(new URL(import.meta.url).pathname.replace(/^\/(\w:)/, '$1'));
const out = (p, s) => { fs.mkdirSync(path.dirname(path.join(dir, p)), { recursive: true }); fs.writeFileSync(path.join(dir, p), s); };

// Brand colours are the design-system tokens (docs/DESIGN_SYSTEM.md §2).
const C = {
  primary: '#0E5A83', onPrimary: '#FFFFFF', accentOnPrimary: '#F2B866',
  ink: '#14273A', paper: '#F7F6F2',
  darkTile: '#7CC4EA', darkGlyph: '#0F1B26', darkAccent: '#A0500A',
};

// Each glyph is drawn on a 64-unit grid, centred, with a 6-unit stroke so it holds at 16 px (1.5 px lines).
export const glyphs = {
  // A — Linked D: two nodes (customer, developer) joined by one link that draws the D.
  linkedD: (fg, accent) => `
    <path d="M23 17 H32 A15 15 0 0 1 32 47 H23" fill="none" stroke="${fg}" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/>
    <circle cx="23" cy="17" r="6.5" fill="${fg}"/>
    <circle cx="23" cy="47" r="6.5" fill="${accent}"/>`,
  // B — Bracket D: a code bracket and an open curve read together as D.
  bracketD: (fg, accent) => `
    <path d="M25 17 H18 V47 H25" fill="none" stroke="${fg}" stroke-width="6" stroke-linejoin="round" stroke-linecap="round"/>
    <path d="M31 17 A15 15 0 0 1 31 47" fill="none" stroke="${accent}" stroke-width="6" stroke-linecap="round"/>`,
  // C — Scope check: a requirement box with its check, between brackets.
  scopeCheck: (fg, accent) => `
    <path d="M21 17 H15 V47 H21" fill="none" stroke="${fg}" stroke-width="6" stroke-linejoin="round" stroke-linecap="round"/>
    <path d="M43 17 H49 V47 H43" fill="none" stroke="${fg}" stroke-width="6" stroke-linejoin="round" stroke-linecap="round"/>
    <path d="M23 32.5 L29.5 39 L41.5 25" fill="none" stroke="${accent}" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/>`,
};

const tile = (fill) => `<rect width="64" height="64" rx="14" fill="${fill}"/>`;
const svg = (body, size = 64) =>
  `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="${size}" height="${size}" role="img" aria-label="DevLink">${body}\n</svg>\n`;

export const full = (g) => svg(tile(C.primary) + glyphs[g](C.onPrimary, C.accentOnPrimary));
export const dark = (g) => svg(tile(C.darkTile) + glyphs[g](C.darkGlyph, C.darkAccent));
export const mono = (g, colour = 'currentColor') => svg(glyphs[g](colour, colour));

// Maskable icons need the art inside the central 80% circle, on a full-bleed background.
const maskable = (g) =>
  `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64"><rect width="64" height="64" fill="${C.primary}"/><g transform="translate(9.6 9.6) scale(0.7)">${glyphs[g](C.onPrimary, C.accentOnPrimary)}</g></svg>\n`;

const wordmark = (g, ink, tileFill, fg, accent) =>
  `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 248 64" width="248" height="64" role="img" aria-label="DevLink">
  <rect width="64" height="64" rx="14" fill="${tileFill}"/>${glyphs[g](fg, accent)}
  <text x="80" y="44" font-family="IBM Plex Sans, IBMPlexSans, sans-serif" font-weight="600" font-size="34" letter-spacing="0" fill="${ink}">DevLink</text>
</svg>\n`;

const chosen = 'bracketD';
for (const g of Object.keys(glyphs)) {
  out(`concepts/${g}.svg`, full(g));
  out(`concepts/${g}-mono.svg`, mono(g, C.ink));
}
out('logo.svg', full(chosen));
out('logo-mono.svg', mono(chosen));
out('logo-dark.svg', dark(chosen));
out('logo-maskable.svg', maskable(chosen));
out('wordmark.svg', wordmark(chosen, C.ink, C.primary, C.onPrimary, C.accentOnPrimary));
out('wordmark-dark.svg', wordmark(chosen, '#EAF0F4', C.darkTile, C.darkGlyph, C.darkAccent));

// The page the renderer photographs: concepts sheet plus every export, each in its own box.
const sizes = [16, 32, 64, 256];
const row = (g, bg, label, maker) => `
  <div class="row" style="background:${bg}"><div class="label" style="color:${bg === C.paper ? C.ink : '#EAF0F4'}">${label}</div>
  ${sizes.map((s) => `<div class="cell">${maker(g).replace('width="64" height="64"', `width="${s}" height="${s}"`)}<span style="color:${bg === C.paper ? '#4F5D6B' : '#A9B8C4'}">${s}</span></div>`).join('')}
  <div class="cell">${mono(g, bg === C.paper ? C.ink : '#EAF0F4').replace('width="64" height="64"', 'width="64" height="64"')}<span style="color:${bg === C.paper ? '#4F5D6B' : '#A9B8C4'}">mono</span></div></div>`;
const names = { linkedD: 'A · Linked D', bracketD: 'B · Bracket D', scopeCheck: 'C · Scope check' };
const font = path.join(dir, '..', 'fonts', 'IBMPlexSans-SemiBold.ttf').replace(/\\/g, '/');
const page = `<!doctype html><meta charset="utf-8"><style>
@font-face{font-family:'IBM Plex Sans';font-weight:600;src:url('file:///${font}')}
body{margin:0;font:14px 'IBM Plex Sans',sans-serif;background:#fff}
#sheet{width:1500px;padding:24px;background:#fff}
h1{font-size:22px;margin:0 0 4px;color:${C.ink}} p{margin:0 0 16px;color:#4F5D6B}
.row{display:flex;align-items:center;gap:28px;padding:18px 20px;border-radius:8px;margin-bottom:10px}
.label{width:150px;font-weight:600}
.cell{display:flex;flex-direction:column;align-items:center;gap:6px;min-width:64px}
.cell span{font-size:12px}
.export{display:inline-block}
</style>
<div id="sheet"><h1>DevLink logo concepts</h1><p>Each concept at 16, 32, 64 and 256 px in full colour, plus one colour, on light and dark. Chosen: B · Bracket D — it stays a clear D at 16 px; A reads like a refresh arrow when small, and C blurs.</p>
${Object.keys(glyphs).map((g) => row(g, C.paper, names[g] + ' (light)', full) + row(g, '#0F1B26', names[g] + ' (dark)', full)).join('')}
</div>
<div id="exports" style="padding:20px">
 <div class="export" id="logo-512">${full(chosen).replace('width="64" height="64"', 'width="512" height="512"')}</div>
 <div class="export" id="logo-dark-512">${dark(chosen).replace('width="64" height="64"', 'width="512" height="512"')}</div>
 <div class="export" id="mono-512">${mono(chosen, C.ink).replace('width="64" height="64"', 'width="512" height="512"')}</div>
 ${[16, 32, 48, 192, 512].map((s) => `<div class="export" id="icon-${s}">${full(chosen).replace('width="64" height="64"', `width="${s}" height="${s}"`)}</div>`).join('\n ')}
 ${[192, 512].map((s) => `<div class="export" id="maskable-${s}">${maskable(chosen).replace('width="64" height="64"', `width="${s}" height="${s}"`)}</div>`).join('\n ')}
 <div class="export" id="wordmark">${wordmark(chosen, C.ink, C.primary, C.onPrimary, C.accentOnPrimary).replace('width="248" height="64"', 'width="992" height="256"')}</div>
 <div class="export" id="wordmark-dark" style="background:#0F1B26">${wordmark(chosen, '#EAF0F4', C.darkTile, C.darkGlyph, C.darkAccent).replace('width="248" height="64"', 'width="992" height="256"')}</div>
</div>`;
out('render.html', page);
console.log('wrote sources and render.html');
