# nils-homepage

Single-page CV built with Astro, deployed to GitHub Pages.

**To change the content, edit one file: `src/data/cv.yaml`.** Name, role, links,
about text, experience, projects, skills, certifications and education all live
there. Everything in it is placeholder text for now.

## Layout

One scrolling page: a sticky side column (name, role, section nav, links) and a
main column with About, Experience, Projects, Skills and certifications, and
Education. Experience and Education rows get a thin year rail beside the cards.
On a phone the side column becomes a header and the rail is hidden.

- `src/pages/index.astro`: the page, the build-time date check and the schema.org `Person` data.
- `src/components/Row.astro`: one timeline row.
- `src/styles.css`: palette, layout and animation. One light theme, no toggle.
  Animation is CSS only and switches off for `prefers-reduced-motion`.
- `public/`: favicons and the link-preview card. These are **generated**; re-run
  `pwsh tools\make-images.ps1` after changing the mark, title or tagline, then commit.

Dates in `cv.yaml` are `YYYY-MM` (or `present`). A malformed or reversed date fails the build.

There is deliberately no email address on the page. LinkedIn and GitHub are the contact routes.

## Not indexed, not scraped

The page carries `<meta name="robots" content="noindex, nofollow, noarchive, noimageindex, noai, noimageai">`.
Well-behaved search engines and AI crawlers honour it; badly behaved ones don't, so
it is a request, not a lock.

`robots.txt` is only read at the **root of a domain**, so a file under
`/nils-homepage/` is ignored by crawlers. Blocking AI crawlers there needs a
`noodle-.github.io` repo or a custom domain serving a root `robots.txt`.
Do not block ordinary search engines in it: they must fetch the page to see `noindex`.

## Develop

```powershell
npm install
npm run dev      # http://localhost:4321/nils-homepage/
npm run build    # writes dist/
```

## Publish

Merge to `main`; GitHub Actions builds and deploys. Pull requests build but do not deploy.

The repo's **Pages source must be "GitHub Actions"** (Settings, Pages), as before.

## Claude skills

`.claude/skills/` holds Emil Kowalski's animation and design skills
(from github.com/emilkowalski/skills, MIT; licence in `EMIL-KOWALSKI-LICENSE`),
so Claude Code sessions in this repo follow them when working on motion.
