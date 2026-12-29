import { copyFile, mkdir, readFile, readdir, rm, stat, writeFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.dirname(fileURLToPath(import.meta.url));
const output = path.join(root, 'dist');
const [repoOwner = '', repoName = ''] = (process.env.GITHUB_REPOSITORY || '').split('/');
const basePath = repoName && repoName.toLowerCase() !== `${repoOwner}.github.io`.toLowerCase() ? `/${repoName}/` : '/';
await rm(output, { recursive: true, force: true });
await mkdir(output, { recursive: true });
let html = await readFile(path.join(root, 'index.html'), 'utf8');
html = html.replace('<script src="/supabase-config.js"></script>', '<script src="supabase-config.js"></script>');
await writeFile(path.join(output, 'index.html'), html, 'utf8');
const manifest = JSON.parse(await readFile(path.join(root, 'manifest.webmanifest'), 'utf8'));
manifest.id = basePath;
manifest.start_url = basePath;
manifest.scope = basePath;
for (const icon of manifest.icons || []) icon.src = `${basePath}${icon.src.replace(/^\/+/, '')}`;
await writeFile(path.join(output, 'manifest.webmanifest'), `${JSON.stringify(manifest, null, 2)}\n`, 'utf8');
await copyFile(path.join(root, 'sw.js'), path.join(output, 'sw.js'));
await copyFile(path.join(root, 'icon.svg'), path.join(output, 'icon.svg'));
await writeFile(path.join(output, '.nojekyll'), '', 'utf8');

const localEnv = Object.fromEntries((await readFile(path.join(root, '.env.local'), 'utf8').catch(() => '')).split(/\r?\n/).map(line => {
  const match = line.match(/^\s*(SUPABASE_URL|SUPABASE_ANON_KEY)\s*=\s*(.*?)\s*$/);
  return match ? [match[1], match[2].replace(/^['"]|['"]$/g, '')] : [];
}));
const config = {
  url: process.env.SUPABASE_URL || localEnv.SUPABASE_URL || '',
  anonKey: process.env.SUPABASE_ANON_KEY || localEnv.SUPABASE_ANON_KEY || '',
  basePath,
};
const hostedFiles = [];
const maxAssetBytes = 25 * 1024 * 1024;

async function copyCourseFiles(source, destination) {
  await mkdir(destination, { recursive: true });
  for (const entry of await readdir(source, { withFileTypes: true })) {
    const from = path.join(source, entry.name);
    const to = path.join(destination, entry.name);
    if (entry.isDirectory()) {
      await copyCourseFiles(from, to);
    } else if (entry.isFile() && ['.pdf', '.docx'].includes(path.extname(entry.name).toLowerCase())) {
      const info = await stat(from);
      if (info.size <= maxAssetBytes) {
        await copyFile(from, to);
        hostedFiles.push(path.relative(root, from).split(path.sep).join('/'));
      }
    }
  }
}

for (const folder of ['PDFs', 'assigments']) {
  await copyCourseFiles(path.join(root, folder), path.join(output, folder));
}
await writeFile(
  path.join(output, 'supabase-config.js'),
  `window.EEE_SUPABASE_CONFIG = ${JSON.stringify({ url: config.url, anonKey: config.anonKey })};\nwindow.EEE_BASE_PATH = ${JSON.stringify(basePath)};\nwindow.EEE_HOSTED_FILES = ${JSON.stringify(hostedFiles)};\n`,
  'utf8',
);
console.log('Built the EEE site in dist (temporary files excluded).');
