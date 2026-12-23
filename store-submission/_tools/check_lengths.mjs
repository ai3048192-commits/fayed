// Checks store texts against official limits. Run from store-submission/.
import fs from 'node:fs';
const sec = (file, re) => {
  const t = fs.readFileSync(file, 'utf8');
  const parts = {}; let cur = null;
  for (const line of t.split(/\r?\n/)) {
    const m = line.match(re); if (m) { cur = m[1]; parts[cur] = []; continue; }
    if (cur) parts[cur].push(line);
  }
  return Object.fromEntries(Object.entries(parts).map(([k, v]) => [k, v.join('\n').trim()]));
};
const eq = /^===== (AR|EN)\b.*=====$/;
const xml = (file) => Object.fromEntries([...fs.readFileSync(file, 'utf8').matchAll(/<([a-zA-Z-]+)>\n([\s\S]*?)\n<\/\1>/g)].map((m) => [m[1], m[2].trim()]));
const len = (s) => [...s].length; // code points
const bytes = (s) => Buffer.byteLength(s, 'utf8');
const rows = []; let bad = 0;
const check = (name, parts, max, by = len) => { for (const [k, v] of Object.entries(parts)) { const n = by(v); const ok = n <= max && n > 0; if (!ok) bad++; rows.push(`${ok ? 'ok  ' : 'FAIL'} ${name} [${k}] ${n}/${max}${by === bytes ? ' bytes' : ''}`); } };
check('Play title', { AR: 'حياة لغيرك', EN: 'Life for Others' }, 30);
check('Play short description', sec('01-Google-Play/SHORT-DESCRIPTION.txt', eq), 80);
check('Play full description', sec('01-Google-Play/APP-DESCRIPTION.txt', eq), 4000);
check('Play release notes', xml('01-Google-Play/RELEASE-NOTES.txt'), 500);
check('Apple name', sec('02-Apple-App-Store/APP-NAME.txt', eq), 30);
check('Apple subtitle', sec('02-Apple-App-Store/SUBTITLE.txt', eq), 30);
check('Apple promotional text', sec('02-Apple-App-Store/PROMOTIONAL-TEXT.txt', eq), 170);
check('Apple description', sec('02-Apple-App-Store/DESCRIPTION.txt', eq), 4000);
check('Apple keywords', sec('02-Apple-App-Store/KEYWORDS.txt', eq), 100, bytes);
check('Apple what\'s new', sec('02-Apple-App-Store/RELEASE-NOTES.txt', eq), 4000);
console.log(rows.join('\n')); console.log(bad ? `${bad} FAILED` : 'all within limits'); process.exit(bad ? 1 : 0);
