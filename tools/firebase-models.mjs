// Only publish the manifest's allowlist. Never point Hosting at the repository.
import {createHash} from 'node:crypto';
import {createReadStream} from 'node:fs';
import {copyFile, mkdir, readFile, rm, stat} from 'node:fs/promises';
import {fileURLToPath} from 'node:url';
import {resolve} from 'node:path';

const root = fileURLToPath(new URL('../', import.meta.url));
const manifest = JSON.parse(await readFile(resolve(root, 'assets/models/stt/model_manifest.json'), 'utf8'));
const target = resolve(root, 'build/firebase-models');
const [mode = 'stage', site] = process.argv.slice(2);
if (!['stage', 'verify', 'emulator'].includes(mode) ||
    (mode === 'verify' && !/^[a-z0-9][a-z0-9-]{0,28}[a-z0-9]$/.test(site ?? ''))) {
  throw Error('Usage: node tools/firebase-models.mjs [stage | emulator | verify SITE_ID]');
}
if (!/^\d+\.\d+\.\d+$/.test(manifest.version)) throw Error('Invalid manifest version');
const folder = 'models/v' + manifest.version;
const entries = new Map();
for (const [code, item] of Object.entries(manifest.languages)) {
  if (!/^[a-z]{2}$/.test(code)) throw Error('Invalid language code');
  for (const key of ['model', 'tokens']) {
    const name = item[key + 'File'];
    const expected = key === 'model' ? 'stt-' + code + '-model.int8.onnx' :
      'stt-' + (code === 'en' ? 'en' : 'indic') + '-tokens.txt';
    if (name !== expected) throw Error('Unexpected filename: ' + name);
    const size = item[key + 'SizeBytes'], hash = item[key + 'Sha256'];
    const previous = entries.get(name);
    if (previous && (size !== previous.size || hash !== previous.hash)) {
      throw Error('Inconsistent shared tokenizer: ' + name);
    }
    const asset = key === 'model' ? code + '/model.int8.onnx' :
      (code === 'en' ? 'en/tokens.txt' : 'indic-tokens.txt');
    entries.set(name, {size, hash, asset});
  }
}
if (!entries.size) throw Error('Empty model catalog');
if (mode === 'stage') {
  await rm(target, {recursive: true, force: true});
  await mkdir(resolve(target, folder), {recursive: true});
}
let total = 0;
for (const [name, {size, hash, asset}] of entries) {
  let input;
  if (mode === 'stage') {
    const exported = resolve(root, 'release-models', name);
    const source = (await stat(exported).catch(() => null))?.isFile() ?
      exported : resolve(root, 'assets/models/stt', asset);
    const dest = resolve(target, folder, name);
    await copyFile(source, dest);
    input = createReadStream(dest);
  } else {
    const base = mode === 'emulator' ? 'http://127.0.0.1:5017' : 'https://' + site + '.web.app';
    const res = await fetch([base, folder, name].join('/'), {redirect: 'error'});
    if (res.status !== 200) throw Error(name + ': HTTP ' + res.status);
    input = res.body;
  }
  const digest = createHash('sha256');
  let received = 0;
  for await (const chunk of input) {
    digest.update(chunk);
    received += chunk.length;
  }
  if (received !== size || digest.digest('hex') !== hash) {
    if (mode === 'stage') await rm(target, {recursive: true, force: true});
    throw Error(name + ' failed size or SHA-256 verification. Check Git LFS and the export.');
  }
  console.log('OK', name, received);
  total += received;
}
console.log(mode, entries.size, 'verified files,', total, 'bytes');
