+-[ writing standards ]------------------------------+
| heraldstack style for muse-code-handbook |
+---------------------------------------------------+

| field          | value                                                                                            |
| -------------- | ------------------------------------------------------------------------------------------------ |
| doc id         | hs-muse-iso-writing-standards                                                                    |
| version        | 0.2.0                                                                                            |
| owner          | bryanchasko + heraldstack                                                                        |
| classification | public — phi redacted                                                                            |
| last reviewed  | 2026-09-02                                                                                       |
| review cycle   | 90 days                                                                                          |
| canonical      | https://github.com/chasko-labs/muse-code-handbook/blob/main/docs/compliance/writing-standards.md |
| compliance     | heraldstack-mcp/STYLE_GUIDE.md + heraldstack-mcp/docs/writing-style-guide.md                     |

## purpose

every doc in this handbook reads like heraldstack — lowercase plain ascii future-facing tone and the same lint gate that guards `heraldstack-mcp` — so lessons remain concise and diffs stay clean

## 1. source

canonical is `heraldstack-mcp/STYLE_GUIDE.md` — this file is a mirror plus the doc-control header required by iso pattern — on conflict the canonical heraldstack file wins

## 2. voice

- lowercase plain ascii throughout docs and commit messages
- future-facing tense — `builds` `runs` `ships` not `built` `ran` `shipped`
- concise — revise to remove `and` where prose flows without it
- no periods at end of readme paragraphs
- no verbal ticks — `absolutely` `actually` `aligns` `surpassing` `unfortunately` `impacting` `uh` — see `heraldstack-mcp/docs/verbal-ticks-registry.md`
- no corporate hedge language

## 3. banned words

| banned      | use instead                          |
| ----------- | ------------------------------------ |
| master      | root primary authoritative canonical |
| spearheaded | built led drove shipped              |

flag on sight — replace without ceremony

## 4. headers and ascii art

every readme starts with an ascii art header — plain ascii only `+ - | . [ ] / \ _ ^ ~ = < > * # @` — no unicode box drawing — no emoji in header

pattern:

```
  +-[ repo-name ]------------------------------------------+
  |  one-line description                                  |
  +---------------------------------------------------------+
```

## 5. emoji

only the swear emoji is allowed anywhere in the codebase — everything else plain ascii — shield badges (`img.shields.io`) tolerated on public repos only where they convey live build status

## 6. lists and formatting

- numbered lists only when order genuinely matters — sequential procedure steps
- prose and plain bullet lists for everything else
- no bullet points inside bullet points
- no bold headers inside list items unless unavoidable
- keep bullet text to one line where possible

## 7. readme structure

```
[ascii header]

one-line description

## [section]
...
```

- sections only when they add navigation value — no section for a single sentence
- no `---` between every section
- description and structure before contributing and setup

## 8. commits and pr descriptions

- imperative mood — `fix` `add` `remove` `refactor` not `fixed` `adds` `removing`
- no period at end of subject line
- subject under 72 chars
- same voice rules as docs

## 9. lint gate

this repo inherits the global pre-commit hook at `~/.config/git/hooks/pre-commit` — same as `heraldstack-mcp`:

- `prettier --check` for `md json yaml yml js ts`
- `rustfmt --check` for `rs`
- hard block on `.github/workflows/` — no github actions — ci lives on aws codebuild

run `npx prettier --write .` before committing docs

## 10. agent application

agents apply this guide on every edit and flag violations in review — scribe variants validate before push — brevity beats coverage

## 11. references

- `https://github.com/BryanChasko/heraldstack-mcp/blob/main/STYLE_GUIDE.md`
- `heraldstack-mcp/docs/writing-style-guide.md` — token-efficient agent context version
- `heraldstack-mcp/docs/verbal-ticks-registry.md` — redirection phrases per persona
