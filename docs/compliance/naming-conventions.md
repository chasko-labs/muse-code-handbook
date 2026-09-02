+-[ naming conventions ]-----------------------------+
| heraldstack slugs for muse-code-handbook |
+---------------------------------------------------+

| field          | value                                                                                             |
| -------------- | ------------------------------------------------------------------------------------------------- |
| doc id         | hs-muse-iso-naming-conventions                                                                    |
| version        | 0.2.0                                                                                             |
| owner          | bryanchasko + heraldstack                                                                         |
| classification | public — phi redacted                                                                             |
| last reviewed  | 2026-09-02                                                                                        |
| review cycle   | 90 days                                                                                           |
| canonical      | https://github.com/chasko-labs/muse-code-handbook/blob/main/docs/compliance/naming-conventions.md |
| compliance     | heraldstack adr-0002 + STYLE_GUIDE.md                                                             |

## purpose

one naming pattern across heraldstack so grep finds every variant — this repo follows it from day one for lessons runbooks and doc ids

## 1. repo slug

`muse-code-handbook` — lowercase hyphenated — matches github `chasko-labs/muse-code-handbook` — no underscores no capitals

local path `~/code/chasko-labs/muse-code-handbook` mirrors the github slug

## 2. doc ids

`hs-muse-<area>-<slug>`

- `hs-` — heraldstack prefix — keeps the namespace searchable across orgs
- `muse` — collective for this handbook — muse spark glimmer and muse code
- `<area>` — `iso` `arch` `lesson` `runbook` `adr`
- `<slug>` — hyphenated lowercase — e.g. `doc-control` `spark-glimmer` `skills-hygiene`

examples:

- `hs-muse-iso-doc-control`
- `hs-muse-arch-spark-glimmer`
- `hs-muse-lesson-2026-09-02-skills-hygiene`
- `hs-muse-runbook-skills-cleanup`

doc id maps to file path — `hs-muse-iso-doc-control` → `docs/compliance/iso-document-control.md`

## 3. lesson files

`YYYY-MM-DD-<slug>.md` — e.g. `2026-09-02-skills-hygiene.md`

- date is the merge date
- slug is lowercase hyphenated — no capitals no underscores
- one lesson per change — header carries its doc id

## 4. agent slugs — for future muse variants

when this handbook spawns muse agent variants they follow `heraldstack/docs/adr/0002-slug-standard-hs-prefix.md`:

```
hs-<collective>-<tier>-<persona>-<role>
```

for muse the collective is `muse` — tiers mirror other collectives:

- `muse-entropy-harald-core-anchor` → `hs-muse-entropy-harald-core-anchor`
- `muse-theseus-orin-github-ops` → `hs-muse-theseus-orin-github-ops`

persona ids come from `heraldstack/personas/registry.json` — e.g. `harald` `orin` `stratia` `scribe`

## 5. branches and commits

- branches — `hs-muse/<slug>` — e.g. `hs-muse/skills-hygiene` `hs-muse/iso-control`
- commits — imperative lowercase future-facing — `add iso doc control` `fix vitals frontmatter` — no period at end — subject under 72 chars — mirrors STYLE_GUIDE.md
- no `master` — use `main` `root` `primary` `canonical`

## 6. banned file names

- no `README` in subdirs — only root `README.md` and `docs/*/README.md` when needed
- no spaces in file names
- no capitals in slugs — `Muse-Spark.md` is a violation

## 7. references

- `heraldstack/docs/adr/0002-slug-standard-hs-prefix.md` — canonical slug standard
- `heraldstack/personas/registry.json` — persona ids
- `heraldstack-mcp/STYLE_GUIDE.md` — b cased words and voice
