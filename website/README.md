# Interactive documentation

The Next.js site exports static HTML, CSS and JavaScript for GitHub Pages at
https://adakhaddad.github.io/progleprot/.

## Local development

Use Node.js 22 and npm.

```bash
cd website
npm ci
npm run dev
```

Open http://localhost:3000. For a production export, run `npm run build`.
The files are written to `out/` and expect the `/progleprot` base path.

## Content

- `lib/guides.ts` contains the step-by-step lessons.
- `components/labs.tsx` contains the Model Record calculator and limited browser assembler.
- `components/wiring.tsx` contains the PCM5102A wiring checklist.
- `components/docs-app.tsx` contains navigation, search and presentation mode.
- `app/globals.css` contains the responsive design.

The calculator decodes user-entered values. The scratchpad supports a subset
of the ISA and does not simulate execution. Use the repository assembler and
testbenches to verify a complete program.

## Publishing

The existing Tiny Tapeout GDS workflow builds this site after generating the
chip viewer. It combines the static export and the viewer artifacts in one
Pages deployment. The viewer remains available at `/progleprot/chip-viewer.html`.
GitHub Pages must be configured to use GitHub Actions. Changes publish after
the GDS workflow reaches its viewer job, which can take a while.
