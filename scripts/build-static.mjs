// Builds the live site: the Awelen Community v3 (single file) at /, and the Linilis test checkout at /linili/.
// The earlier React app is kept in src/ and can still be built with `npm run build:react`.
import { cpSync, rmSync, mkdirSync } from 'node:fs';
rmSync('dist', { recursive: true, force: true });
mkdirSync('dist', { recursive: true });
cpSync('site', 'dist', { recursive: true });
console.log('Built dist/ from site/: Awelen Community v3 at /, Linilis test checkout at /linili/');
