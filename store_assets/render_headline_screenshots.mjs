#!/usr/bin/env node
/**
 * Render high-converting Japanese App Store headline screenshots for こころトーク.
 * Uses Playwright Chromium + bundled NotoSansJP fonts (no Kids-category prohibited terms!).
 *
 * Output:
 *   store_assets/marketing/6.9-inch/   (1320x2868)
 *   store_assets/marketing/6.5-inch/   (1242x2688)
 *   store_assets/marketing/ipad-13inch/(2048x2732)
 */
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';

const require = createRequire(import.meta.url);
const { chromium } = require('/home/hikuzawa/projects/todostats/node_modules/playwright');

const ROOT = path.resolve(path.dirname(new URL(import.meta.url).pathname));
const OUT_ROOT = path.join(ROOT, 'marketing');
const FONT_BOLD = '/home/hikuzawa/projects/todostats/public/fonts/NotoSansJP-Bold.ttf';
const FONT_REG = '/home/hikuzawa/projects/todostats/public/fonts/NotoSansJP-Regular.ttf';

// Guardrail: Apple Guideline 2.3.8 (app is NOT in Kids category).
const FORBIDDEN_TERMS = ['こども', '子ども', '子供', 'キッズ', '幼児', '小学生', '赤ちゃん'];

const SLIDES = [
  {
    out: '01_hero_speak.png',
    srcIphone: '6.9-inch/02_sentence.png',
    srcIpad: 'ipad-13inch/02_sentence.png',
    bg: 'linear-gradient(160deg, #EDE9FE 0%, #FFF7ED 55%, #FCE7F3 100%)',
    accent: '#6D28D9',
    pillBg: 'rgba(109,40,217,0.10)',
    eyebrow: '絵カード音声アプリ',
    headline: 'タップするだけで、<br>思いが伝わる。',
    chips: ['広告なし', '自然な4つの声', 'オフライン対応'],
  },
  {
    out: '02_feelings.png',
    srcIphone: '6.9-inch/03_feelings.png',
    srcIpad: 'ipad-13inch/03_feelings.png',
    bg: 'linear-gradient(160deg, #FFE4E6 0%, #FFFBEB 55%, #E0F2FE 100%)',
    accent: '#BE123C',
    pillBg: 'rgba(190,18,60,0.10)',
    eyebrow: 'きもち・基本ことば40枚',
    headline: '今のきもちも、<br>やさしくおしゃべり。',
    chips: ['大きなカード', '写真カード追加OK', '声の速度も調整'],
  },
];

for (const s of SLIDES) {
  const txt = `${s.eyebrow} ${s.headline} ${s.chips.join(' ')}`;
  for (const term of FORBIDDEN_TERMS) {
    if (txt.includes(term)) throw new Error(`Forbidden term "${term}" in slide ${s.out}`);
  }
}

const TARGETS = [
  { name: '6.9-inch', w: 1320, h: 2868, isIpad: false },
  { name: '6.5-inch', w: 1242, h: 2688, isIpad: false },
  { name: 'ipad-13inch', w: 2048, h: 2732, isIpad: true },
];

const toDataUri = (filePath, mime = 'image/png') => {
  const b64 = fs.readFileSync(filePath).toString('base64');
  return `data:${mime};base64,${b64}`;
};

const fontBoldUri = toDataUri(FONT_BOLD, 'font/ttf');
const fontRegUri = toDataUri(FONT_REG, 'font/ttf');

function buildHtml(slide, target, imgUri) {
  const { w, h, isIpad } = target;
  const padX = Math.round(w * (isIpad ? 0.08 : 0.07));
  const eyebrowSize = Math.round(w * (isIpad ? 0.024 : 0.036));
  const headlineSize = Math.round(w * (isIpad ? 0.055 : 0.082));
  const chipSize = Math.round(w * (isIpad ? 0.021 : 0.031));
  const frameRadius = Math.round(w * (isIpad ? 0.028 : 0.068));
  const bezel = Math.round(w * (isIpad ? 0.011 : 0.02));
  const frameW = Math.round(w * (isIpad ? 0.68 : 0.70));
  const topGap = Math.round(h * (isIpad ? 0.048 : 0.045));

  return `<!doctype html>
<html lang="ja">
<head>
<meta charset="utf-8">
<style>
  @font-face { font-family: 'NotoJP'; src: url('${fontBoldUri}') format('truetype'); font-weight: 700; }
  @font-face { font-family: 'NotoJP'; src: url('${fontRegUri}') format('truetype'); font-weight: 400; }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body {
    width: ${w}px;
    height: ${h}px;
    overflow: hidden;
    background: ${slide.bg};
    font-family: 'NotoJP', sans-serif;
    display: flex;
    flex-direction: column;
    align-items: center;
    padding-top: ${topGap}px;
    padding-left: ${padX}px;
    padding-right: ${padX}px;
  }
  .eyebrow {
    font-size: ${eyebrowSize}px;
    font-weight: 700;
    color: ${slide.accent};
    background: ${slide.pillBg};
    padding: ${Math.round(eyebrowSize * 0.32)}px ${Math.round(eyebrowSize * 0.85)}px;
    border-radius: 999px;
    letter-spacing: 0.04em;
    margin-bottom: ${Math.round(h * 0.016)}px;
  }
  .headline {
    font-size: ${headlineSize}px;
    font-weight: 700;
    line-height: 1.24;
    text-align: center;
    color: #1F2430;
    letter-spacing: -0.01em;
    margin-bottom: ${Math.round(h * 0.02)}px;
  }
  .chips {
    display: flex;
    flex-wrap: nowrap;
    justify-content: center;
    gap: ${Math.round(w * 0.016)}px;
    margin-bottom: ${Math.round(h * 0.032)}px;
  }
  .chip {
    font-size: ${chipSize}px;
    font-weight: 700;
    color: #374151;
    background: rgba(255,255,255,0.86);
    border: 2px solid rgba(17,24,39,0.08);
    padding: ${Math.round(chipSize * 0.34)}px ${Math.round(chipSize * 0.72)}px;
    border-radius: 999px;
    box-shadow: 0 6px 18px rgba(17,24,39,0.06);
    white-space: nowrap;
  }
  .phone-wrap {
    width: ${frameW}px;
    flex: 1;
    display: flex;
    justify-content: center;
    align-items: flex-start;
  }
  .phone {
    width: 100%;
    background: #1E2028;
    border-radius: ${frameRadius}px;
    padding: ${bezel}px;
    box-shadow:
      0 ${Math.round(h * 0.016)}px ${Math.round(h * 0.04)}px rgba(31,36,48,0.22),
      0 2px 8px rgba(31,36,48,0.10);
  }
  .screen {
    width: 100%;
    display: block;
    border-radius: ${Math.max(12, frameRadius - bezel)}px;
  }
</style>
</head>
<body>
  <div class="eyebrow">${slide.eyebrow}</div>
  <h1 class="headline">${slide.headline}</h1>
  <div class="chips">${slide.chips.map((c) => `<span class="chip">✓ ${c}</span>`).join('')}</div>
  <div class="phone-wrap">
    <div class="phone">
      <img class="screen" src="${imgUri}" alt="">
    </div>
  </div>
</body>
</html>`;
}

const browser = await chromium.launch({ headless: true });
try {
  for (const target of TARGETS) {
    const outDir = path.join(OUT_ROOT, target.name);
    fs.mkdirSync(outDir, { recursive: true });
    const page = await browser.newPage({ viewport: { width: target.w, height: target.h }, deviceScaleFactor: 1 });
    for (const slide of SLIDES) {
      const srcPath = path.join(ROOT, target.isIpad ? slide.srcIpad : slide.srcIphone);
      const imgUri = toDataUri(srcPath, 'image/png');
      const html = buildHtml(slide, target, imgUri);
      await page.setContent(html, { waitUntil: 'load' });
      await page.evaluate(() => document.fonts.ready);
      const outPath = path.join(outDir, slide.out);
      await page.screenshot({ path: outPath, type: 'png' });
      const kb = (fs.statSync(outPath).size / 1024).toFixed(1);
      console.log(`OK ${target.name}/${slide.out} (${target.w}x${target.h}, ${kb} KB)`);
    }
    await page.close();
  }
} finally {
  await browser.close();
}
