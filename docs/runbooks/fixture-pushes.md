# runbook — fixture pushes in tests

the floor `push-main` deny matches command text: any tool-call command shaped `git push ... main` is denied, even when the remote is a scratch `file://` fixture the test just created. the floor cannot tell a fixture remote from origin.

rules:

- test fixtures that need a `main` push put the push inside the test script. the floor scans the outer tool-call command only, so pushes nested in a script run.
- never add a floor carve-out for fixture text. the deny stays literal.
- name the fixture remote `origin` and the branch `main` only when the case needs `refs/remotes/origin/main` (for example `prune-contained` cherry proofs). otherwise use throwaway names that do not contain `main` or `master`.
- a test that asserts a deny must feed the tool call the exact user command shape, not the fixture setup.
