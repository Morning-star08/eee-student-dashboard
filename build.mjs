import { copyFile, mkdir, readdir, rm, stat, writeFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.dirname(fileURLToPath(import.meta.url));
const output = path.join(root, 'dist');
await rm(output, { recursive: true, force: true });
await mkdir(output, { recursive: true });
for (const file of ['dashboard.html', 'manifest.webmanifest', 'sw.js', 'icon.svg']) {
  await copyFile(path.join(root, file), path.join(output, file));
}
await copyFile(path.join(root, 'dashboard.html'), path.join(output, 'index.html'));

const config = { url: process.env.SUPABASE_URL || '', anonKey: process.env.SUPABASE_ANON_KEY || '' };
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
  `window.EEE_SUPABASE_CONFIG = ${JSON.stringify(config)};\nwindow.EEE_HOSTED_FILES = ${JSON.stringify(hostedFiles)};\n`,
  'utf8',
);
console.log('Built the EEE site in dist (temporary files excluded).');
