import { defineConfig } from 'vite';
import { createHash } from 'node:crypto';
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

// Include every built module and font, even when an offline user opens Trends
// for the first time. Version the worker when either the shell or artwork changes.
export default defineConfig({
  plugins: [{
    name: 'fuelflow-offline',
    apply: 'build',
    writeBundle({ dir }, bundle) {
      const files = [
        ...Object.keys(bundle), 'manifest.json', 'mark.svg', 'icon-192.png', 'icon-512.png',
        ...['scooter', 'sedan', 'suv'].flatMap(kind => [`${kind}.svg`, `coast-${kind}.webp`])
      ].sort();
      const revision = createHash('sha256');
      for (const file of files) revision.update(file).update(readFileSync(join(dir, file)));
      const worker = readFileSync('public/sw.js', 'utf8')
        .replace("'development'", JSON.stringify(revision.digest('hex').slice(0, 16)))
        .replace('const FILES = [];', `const FILES = ${JSON.stringify(files.map(file => `/${file}`))};`);
      writeFileSync(join(dir, 'sw.js'), worker);
    }
  }]
});
