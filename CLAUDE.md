# YouTube Kbd Nav

A browser extension (Manifest V3, written in Dart and compiled with `dart compile js`) that adds keyboard shortcuts to YouTube.

## Workflow

- **Commit and push your work as soon as each piece of it is done and verified. Don't wait to be asked.**
- Work directly on `master`: no feature branches or pull requests. Push with `git push origin master`.
- Make separate commits for separate things, not one big commit: e.g. the code with its tests, then the README, the UML diagram (`docs/uml.puml`) and the changelog, each in its own commit.
- Commit messages are lowercase and describe what changed, with ` | ` between clauses, e.g.:
  - `the player now keeps the focus on video pages | only `\` takes it away`
  - `updated the README`
- Before committing, make sure these pass (CI runs them too, plus `tool/build.sh`):

  ```sh
  dart format .
  dart analyze --fatal-infos --fatal-warnings
  dart test
  ```

- Only bump the version, tag or create GitHub releases when asked.

## Conventions

- New user-facing changes go under an `## Unreleased` section at the top of `CHANGELOG.md`, until a release is asked for.
- When shortcuts change, also update the README's shortcut table and `docs/uml.puml`.
- Some files use CRLF line endings (e.g. `README.md`, `web/manifest.json`): keep them as they are when editing.
- YouTube's HTML changes often: check selectors against the live site before relying on them.
