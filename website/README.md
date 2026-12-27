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
- `components/docs-app.tsx` contains navigation and search.
- `components/gds-viewer.tsx` provides zoom and pan for the routed layout.
- `components/presenter.tsx` and `components/slide-visual.tsx` provide slide navigation, optional auto-advance and animated diagrams.
- `app/globals.css` contains the responsive design.

Presentation motion can be paused and respects the operating system’s reduced-motion preference. The GDS image is an earlier snapshot. The physical-design guide links the passing run and its exact revision.

The calculator decodes user-entered values. The scratchpad supports a subset
of the ISA and does not simulate execution. Use the repository assembler and
testbenches to verify a complete program.

## Publishing

The existing Tiny Tapeout GDS workflow builds this site after generating the
chip viewer. It combines the static export and the viewer artifacts in one
Pages deployment. The viewer remains available at `/progleprot/chip-viewer.html`.
GitHub Pages must be configured to use GitHub Actions. Changes publish after
the GDS workflow reaches its viewer job, which can take a while.
