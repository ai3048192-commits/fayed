// Every message a migration raises has an English version in the app
// (mobile/lib/core/errors/server_messages_en.dart). Plain text check, no database.
import fs from 'node:fs';

const dir = new URL('../migrations/', import.meta.url);
const msgs = new Set();
for (const f of fs.readdirSync(dir).filter((x) => x.endsWith('.sql'))) {
  for (const m of fs.readFileSync(new URL(f, dir), 'utf8').matchAll(/raise exception '([^']*)'/g)) msgs.add(m[1]);
}
const dart = fs.readFileSync(new URL('../../mobile/lib/core/errors/server_messages_en.dart', import.meta.url), 'utf8');
const keys = new Set([...dart.matchAll(/^  '([^']+)':/gm)].map((m) => m[1]));
const patterns = [...dart.matchAll(/RegExp\(r'\^(.+?)\$'\)/g)].map((m) => new RegExp('^' + m[1] + '$'));
// A message with % placeholders matches a pattern once the placeholders hold sample values.
const sample = (m) => m.replace(/"%"/g, '"السبب"').replace(/%/g, '3');
const internal = (m) => /^public\.%/.test(m); // migration-time assertions, never shown to users
const missing = [...msgs].filter((m) => !internal(m) && !keys.has(m) && !patterns.some((re) => re.test(sample(m))));
for (const m of missing) console.log('  FAIL  no English text for:', m);
console.log(`\nRESULT: ${msgs.size - missing.length} covered, ${missing.length} missing`);
process.exit(missing.length ? 1 : 0);
