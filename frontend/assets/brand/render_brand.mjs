// Browser script (browser-automation --script): photographs render.html into the PNG exports.
// Paths come from env OUT_BRAND (assets/brand), OUT_WEB (web) and OUT_DOCS (docs/design/logo).
export default async function run(page) {
  const brand = process.env.OUT_BRAND, web = process.env.OUT_WEB, docs = process.env.OUT_DOCS;
  await page.setViewportSize({ width: 1600, height: 1200 });
  await page.addStyleTag({ content: '.export{display:block;line-height:0} .export svg{display:block}' });
  await page.waitForTimeout(800);
  // Clip to the exact nominal size so icons are 32x32, 192x192 and so on, never off by a pixel.
  const shot = async (id, path, w, h, transparent = true) => {
    const el = page.locator(`#${id} svg`);
    await el.scrollIntoViewIfNeeded();
    const b = await el.boundingBox();
    await page.screenshot({ path, omitBackground: transparent, clip: { x: Math.round(b.x), y: Math.round(b.y), width: w, height: h } });
  };
  await page.locator('#sheet').screenshot({ path: `${docs}/concepts.png` });
  await shot('logo-512', `${brand}/logo-512.png`, 512, 512);
  await shot('logo-dark-512', `${brand}/logo-dark-512.png`, 512, 512);
  await shot('mono-512', `${brand}/logo-mono-512.png`, 512, 512);
  await shot('wordmark', `${brand}/wordmark.png`, 992, 256);
  await shot('wordmark-dark', `${brand}/wordmark-dark.png`, 992, 256, false);
  await shot('icon-32', `${web}/favicon.png`, 32, 32);
  await shot('icon-192', `${web}/icons/Icon-192.png`, 192, 192);
  await shot('icon-512', `${web}/icons/Icon-512.png`, 512, 512);
  await shot('maskable-192', `${web}/icons/Icon-maskable-192.png`, 192, 192, false);
  await shot('maskable-512', `${web}/icons/Icon-maskable-512.png`, 512, 512, false);
  return 'rendered';
}
