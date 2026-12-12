// Brings the SHA-256 of each downloaded tool in line with its version
// (ADR 0010). Renovate runs it after it changed a `<NAME>_VERSION` in a
// workflow or script; it can be run by hand after such a change as well:
//
//   node .github/scripts/renovate-checksums.mjs
//
// It looks at the lines that differ from HEAD. For every `<NAME>_VERSION`
// among them with a `<NAME>_SHA256` on the next line, it reads
// the checksum from the project's own list where there is one (Node.js,
// Flutter, Zig) and otherwise downloads the file over HTTPS and hashes it. The
// checksum then pins that download, as one taken by hand would.
import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { readFileSync, writeFileSync } from 'node:fs';

const github =
  (repo, file, tag = (v) => `v${v}`) =>
  (v) =>
    `https://github.com/${repo}/releases/download/${tag(v)}/${file(v)}`;

// SQLite's file names hold the version as 3540100 for 3.54.1, in a directory
// named after the year of the release (app/tool/fetch_sqlite.sh).
async function sqlite(v) {
  const [major, minor, patch] = v.split('.');
  const number = `${major}${minor.padStart(2, '0')}${patch.padStart(2, '0')}00`;
  for (let year = new Date().getFullYear(); year >= 2026; year--) {
    const url = `https://sqlite.org/${year}/sqlite-amalgamation-${number}.zip`;
    if ((await fetch(url, { method: 'HEAD' })).ok) return download(url);
  }
}

// The files the workflows, .github/scripts/release.sh and app/tool download,
// by the name before _VERSION: the project's list of checksums, or else the
// URL to download. Keep in step with them.
const tools = {
  NODE: {
    list: async (v) => {
      const sums = await text(`https://nodejs.org/dist/v${v}/SHASUMS256.txt`);
      const line = sums.split('\n').find((l) => l.endsWith(`  node-v${v}-linux-x64.tar.xz`));
      return line?.split(' ')[0];
    },
  },
  FLUTTER: {
    list: async (v) => {
      const list = JSON.parse(
        await text(
          'https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json',
        ),
      );
      const archive = `stable/linux/flutter_linux_${v}-stable.tar.xz`;
      return list.releases.find((r) => r.archive === archive)?.sha256;
    },
  },
  // The same Flutter for the iOS build on GitHub's macOS runner (ios.yaml).
  FLUTTER_MACOS: {
    list: async (v) => {
      const list = JSON.parse(
        await text(
          'https://storage.googleapis.com/flutter_infra_release/releases/releases_macos.json',
        ),
      );
      const archive = `stable/macos/flutter_macos_arm64_${v}-stable.zip`;
      return list.releases.find((r) => r.archive === archive)?.sha256;
    },
  },
  ZIG: {
    list: async (v) => {
      const index = JSON.parse(await text('https://ziglang.org/download/index.json'));
      return index[v]?.['x86_64-linux']?.shasum;
    },
  },
  CARGO_ZIGBUILD: {
    url: github('rust-cross/cargo-zigbuild', () => 'cargo-zigbuild-x86_64-unknown-linux-musl.tar.xz'),
  },
  CARGO_AUDITABLE: {
    url: github(
      'rust-secure-code/cargo-auditable',
      () => 'cargo-auditable-x86_64-unknown-linux-musl.tar.xz',
    ),
  },
  CARGO_DENY: {
    url: github(
      'EmbarkStudios/cargo-deny',
      (v) => `cargo-deny-${v}-x86_64-unknown-linux-musl.tar.gz`,
      (v) => v,
    ),
  },
  REGCTL: { url: github('regclient/regclient', () => 'regctl-linux-amd64') },
  COSIGN: { url: github('sigstore/cosign', () => 'cosign-linux-amd64') },
  SQLITE: { list: sqlite },
  SYFT: { url: github('anchore/syft', (v) => `syft_${v}_linux_amd64.tar.gz`) },
};

// No request may keep Renovate waiting for long.
const get = (url) => fetch(url, { signal: AbortSignal.timeout(5 * 60 * 1000) });

async function text(url) {
  const response = await get(url);
  if (!response.ok) throw new Error(`${url}: HTTP ${response.status}`);
  return response.text();
}

async function download(url) {
  const response = await get(url);
  if (!response.ok) throw new Error(`${url}: HTTP ${response.status}`);
  const hash = createHash('sha256');
  for await (const chunk of response.body) hash.update(chunk);
  return hash.digest('hex');
}

const git = (...args) => execFileSync('git', args, { encoding: 'utf8' });

// VERSION lines as YAML (`NAME_VERSION: 1.2.3`) or shell (`NAME_VERSION=1.2.3`).
const versionLine = /^\s*([A-Z][A-Z0-9_]*)_VERSION(?::\s*|=)"?([^"\s]+)"?\s*$/;

let failed = false;
for (const file of git('diff', '--name-only', 'HEAD').split('\n').filter(Boolean)) {
  const changed = new Set(
    git('diff', '--unified=0', 'HEAD', '--', file)
      .split('\n')
      .filter((l) => l.startsWith('+') && !l.startsWith('+++'))
      .map((l) => l.slice(1)),
  );
  const lines = readFileSync(file, 'utf8').split('\n');
  let edited = false;
  for (const [index, line] of lines.entries()) {
    const match = changed.has(line) && versionLine.exec(line);
    if (!match) continue;
    const [, name, version] = match;
    const tool = tools[name];
    const shaIndex = index + 1;
    if (!new RegExp(`^\\s*${name}_SHA256(:|=)`).test(lines[shaIndex] ?? '')) continue;
    if (!tool) {
      console.error(`${file}: no download known for ${name}_VERSION; add it to this script`);
      failed = true;
      continue;
    }
    try {
      const sha = tool.list ? await tool.list(version) : await download(tool.url(version));
      if (!/^[0-9a-f]{64}$/.test(sha ?? '')) throw new Error(`no SHA-256 for ${version}`);
      lines[shaIndex] = lines[shaIndex].replace(/[0-9a-f]{64}/, sha);
      edited = true;
      console.log(`${file}: ${name} ${version} ${sha}`);
    } catch (error) {
      console.error(`${file}: ${name} ${version}: ${error.message}`);
      failed = true;
    }
  }
  if (edited) writeFileSync(file, lines.join('\n'));
}
process.exit(failed ? 1 : 0);
