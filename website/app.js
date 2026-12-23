const REPO = 'LiteBands-Pro/CaxolOS';
let rel = { tag: 'v1.1.2-alpha', iso: 'caxolos-2026.12.22-x86_64.iso',
  sha: '61540a231dc8396a5644aa0b8d7d1f95ca6ebd671e3e01a90f0b8bc31358151d' };
const $ = id => document.getElementById(id);
const url = i => `https://github.com/${REPO}/releases/download/${rel.tag}/${rel.iso}.0${i}.part`;

function render() {
  $('ver').textContent = rel.tag;
  [0, 1].forEach(i => $('p' + i).href = url(i));
  $('cmd').textContent = `# Linux / macOS\ncat ${rel.iso}.0*.part > ${rel.iso}\n\nrem Windows (cmd)\ncopy /b ${rel.iso}.00.part+${rel.iso}.01.part ${rel.iso}`;
  $('sum').textContent = rel.sha || 'See the .sha256 file on the release page';
}

function script(os) {
  const n = rel.iso;
  if (os === 'win') return ['get-caxolos.bat', [
    '@echo off', 'cd /d "%~dp0"',
    `curl.exe -L -f -C - -o ${n}.00.part ${url(0)} || goto fail`,
    `curl.exe -L -f -C - -o ${n}.01.part ${url(1)} || goto fail`,
    `copy /b ${n}.00.part+${n}.01.part ${n} || goto fail`,
    `certutil -hashfile ${n} SHA256 | findstr /i ${rel.sha} || goto fail`,
    `del ${n}.00.part ${n}.01.part`, `echo Done. ${n} is verified.`, 'pause', 'exit /b',
    ':fail', 'echo Failed. Run this file again, or delete the .part files and retry.', 'pause', ''].join('\r\n')];
  return ['get-caxolos.sh', [
    '#!/bin/sh', 'set -e', 'cd "$(dirname "$0")"',
    ...[0, 1].map(i => `[ -f ${n}.0${i}.done ] || { curl -fL -C - -o ${n}.0${i}.part ${url(i)} && touch ${n}.0${i}.done; }`),
    `cat ${n}.00.part ${n}.01.part > ${n}`,
    'if command -v sha256sum >/dev/null; then H=sha256sum; else H="shasum -a 256"; fi',
    `echo "${rel.sha}  ${n}" | $H -c -`,
    `rm ${n}.0*.part ${n}.0*.done`, ''].join('\n')];
}

document.querySelectorAll('[data-os]').forEach(b => b.onclick = () => {
  if (!rel.sha) { location.href = `https://github.com/${REPO}/releases/tag/${rel.tag}`; return; }
  const [name, text] = script(b.dataset.os);
  const a = Object.assign(document.createElement('a'), { download: name, href: URL.createObjectURL(new Blob([text])) });
  a.click();
  $('how').textContent = b.dataset.os === 'win'
    ? `Saved ${name}. Double-click it (if Windows warns you, open it in Notepad to check it, then choose Run anyway).`
    : `Saved ${name}. In a terminal, run: sh ${name}`;
});

// Use the newest non-nightly release when GitHub answers; otherwise keep the one above.
fetch(`https://api.github.com/repos/${REPO}/releases?per_page=20`).then(r => r.ok ? r.json() : Promise.reject()).then(async list => {
  const r = list.find(x => !x.draft && !x.tag_name.startsWith('nightly') && x.assets.filter(a => a.name.endsWith('.part')).length === 2);
  if (!r || r.tag_name === rel.tag) return;
  const parts = r.assets.filter(a => a.name.endsWith('.part')).sort((a, b) => a.name.localeCompare(b.name));
  // Release asset contents can't be read cross-origin, so a new release has no checksum here: send people to its page.
  rel = { tag: r.tag_name, iso: parts[0].name.replace('.00.part', ''), sha: '' };
  parts.forEach((p, i) => $('s' + i).textContent = (p.size / 2 ** 20).toFixed(0) + ' MiB');
  render();
}).catch(() => {});
render();
