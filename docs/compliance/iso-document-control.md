+-[ iso document control ]-----------------------------+
| heraldstack doc control for muse-code-handbook |
+------------------------------------------------------+

| field          | value                                                                                               |
| -------------- | --------------------------------------------------------------------------------------------------- |
| doc id         | hs-muse-iso-doc-control                                                                             |
| version        | 0.2.0                                                                                               |
| owner          | bryanchasko + heraldstack                                                                           |
| classification | public — phi redacted                                                                               |
| last reviewed  | 2026-09-02                                                                                          |
| review cycle   | 30 days                                                                                             |
| canonical      | https://github.com/chasko-labs/muse-code-handbook/blob/main/docs/compliance/iso-document-control.md |
| compliance     | iso 9001:2015 s7.5 + heraldstack STYLE_GUIDE.md                                                     |

## purpose

this file defines how every doc in this repo stays iso-compliant from the start — so lessons about muse spark glimmer and muse code remain findable auditable and phi-safe as the repo grows

## 1. control block — every doc carries one

every markdown file opens with a control table or references its parent control — no doc ships without:

- doc id — `hs-muse-<area>-<slug>` — lowercase hyphenated — see naming conventions
- version — semver `0.1.0` → `1.0.0` on first stable release — bump on any normative change
- owner — person + collective — `bryanchasko + heraldstack`
- classification — `public — phi redacted` or `private` — public never carries phi secrets or account numbers
- last reviewed — `YYYY-MM-DD` — updated on every merge to main
- review cycle — `30 days` for handbook `90 days` for architecture
- canonical — github url to main branch file
- compliance — `heraldstack STYLE_GUIDE.md + iso 9001 s7.5`

template:

```
| field | value |
|-------|-------|
| doc id | hs-muse-<area>-<slug> |
| version | 0.2.0 |
| owner | bryanchasko + heraldstack |
| classification | public — phi redacted |
| last reviewed | 2026-09-02 |
| review cycle | 30 days |
```

## 2. lifecycle

- draft — lives in branch not yet merged — no review date required
- effective — merged to main — control block present and `rg -n "946179|AKIA|arn:aws:iam" docs/` clean
- reviewed — every 30 days — owner confirms still accurate or opens a fix lesson
- superseded — replaced by newer version — old file keeps a `superseded by <new-doc-id>` note at top
- archived — moved to `docs/archive/` with archived date

## 3. phi redaction gate — publish check

before any push to this public repo run:

```
rg -n "946179|AKIA|arn:aws|age1|META_API_KEY" docs/
rg -n "bryanchasko-kiro.*946179" docs/  # account numbers redacted as <redacted>
```

fail on any hit — secrets live in aws ssm `/heraldstack/shared/*` never on disk — lesson docs use `<redacted>` for account ids

## 4. versioning

- patch — typo formatting link fix
- minor — new lesson runbook architecture page — still backward compatible
- major — restructures layout or changes compliance rules — requires adr in `docs/adr/`

commit subject follows heraldstack style — imperative future-facing lowercase — `add iso doc control` not `added`

## 5. retention

handbook docs are living — no expiry — archive only when superseded — git history is the audit trail — every change carries a dated commit and a dated lesson

## 6. references

- heraldstack `STYLE_GUIDE.md` — ascii headers lowercase no banned words future-facing
- heraldstack `docs/adr/0002-slug-standard-hs-prefix.md` — slug naming
- iso 9001:2015 s7.5 documented information — control and retention pattern applied here without claiming certification
