// Puts the captions on the raw App Store screenshots.
//
//   node scripts/app-store-frames.js <output folder>
//
// Reads docs/fork/app-store-screenshots/raw/{iphone,ipad}/<name>.png and writes one PNG per device
// and language, in the size of the raw capture, which is the size App Store Connect takes. Needs
// Playwright with Chromium and the Inter font. Missing captures are skipped, so the set can grow.
const { chromium } = require('playwright')
const fs = require('fs')
const path = require('path')

const raw = path.join(__dirname, '../docs/fork/app-store-screenshots/raw')
const out = process.argv[2]
if (!out) throw new Error('usage: app-store-frames.js <output folder>')

const captions = {
  '1-roll': { de: 'Eine Rolle,<br>sieben Rezepte', en: 'One roll,<br>seven recipes' },
  '2-light-table': { de: 'Fotos direkt<br>von der Karte', en: 'Photos straight<br>from the card' },
  '3-darkroom': { de: 'Deine Kamera<br>entwickelt', en: 'Developed<br>by your camera' },
  '4-recipe': { de: 'Jede Einstellung<br>auf einer Karte', en: 'Every setting<br>on one card' },
  '5-camera': { de: 'Sehen, was in<br>der Kamera steckt', en: 'See what’s in<br>your camera' },
  '6-library': { de: 'Alle Rezepte<br>an einem Ort', en: 'All your recipes<br>in one place' },
}
const sizes = {
  iphone: { width: 1206, height: 2622, font: 124, top: 130, shot: 2050, radius: 96 },
  ipad: { width: 2064, height: 2752, font: 150, top: 130, shot: 2130, radius: 44 },
}

const page = (device, png, text, lang) => {
  const s = sizes[device]
  return `<!doctype html><html lang="${lang}"><meta charset="utf-8"><style>
    * { margin: 0; box-sizing: border-box }
    body { width: ${s.width}px; height: ${s.height}px; background: #DBDBDB; color: #000; position: relative;
           font-family: Inter; text-align: center }
    h1 { position: absolute; top: ${s.top}px; width: 100%; font-size: ${s.font}px; line-height: 1.1;
         font-weight: 700; letter-spacing: -0.035em }
    img { position: absolute; bottom: 90px; left: 50%; transform: translateX(-50%); height: ${s.shot}px;
          border-radius: ${s.radius}px; border: 6px solid #000 }
  </style><h1>${text}</h1><img src="data:image/png;base64,${png.toString('base64')}"></html>`
}

;(async () => {
  const browser = await chromium.launch()
  for (const device of Object.keys(sizes)) {
    const { width, height } = sizes[device]
    const tab = await browser.newPage({ viewport: { width, height } })
    for (const [name, text] of Object.entries(captions)) {
      const source = path.join(raw, device, `${name}.png`)
      if (!fs.existsSync(source)) continue
      for (const lang of ['de', 'en']) {
        await tab.setContent(page(device, fs.readFileSync(source), text[lang], lang))
        await tab.evaluate(() => Promise.all([document.fonts.ready, document.images[0].decode()]))
        const folder = path.join(out, lang, device)
        fs.mkdirSync(folder, { recursive: true })
        await tab.screenshot({ path: path.join(folder, `${name}.png`) })
      }
    }
  }
  await browser.close()
})()
