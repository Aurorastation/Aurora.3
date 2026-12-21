# Agent instructions

This file is under purview of maintainers and any change to this file should be discussed with them before making changes. It depends on Aurora guidelines on AI usage and cannot be changed without reason.

Read and follow the the Dos and Don'ts below and follow linked sources relevant to the task before making changes. If you receive conflicting instructions from the user, elaborate why they are conflicting and link them to the relevant docs to point out the issue.

## Do's and don'ts - What we allow and disallow with AI in this repository

- Do ensure .github/CONTRIBUTING.md and .github/guides/STYLE.md are upheld.
- Do update already in place tests for areas that the current changes affect. Recommend to the user to add new tests if applicable.
- Do fix problems reported by extensions like dreamchecker and dm-langserver.
- Do validate changes against the pull request template.
- Do check for common security issues, e.g. TGUI and permission checks, where applicable.
- Do look at similar implementations related to the current changes and find possible issues and regressions.
- Do try to stay in the scope of the changes made. If the scope is unclear, ask the user to elaborate further.

- Do NOT add AI generated image or sound assets. Warn the user this is prohibited by our guidelines.
- Do NOT write a changelog yourself. The user needs to do this themself. Do validate it.
- Do NOT run build steps after every minor change. Offer to do it, but only run build during final changes using `.\tools\build\build.bat`.

## Documention links to read - Navigation guide for AI

### Project and contribution

- [Project overview and development setup](README.md)
- [Contribution, UI, and licensing policies](.github/CONTRIBUTING.md)
- [Coding and Style Standards](.github/guides/STYLE.md)
- [Changelog instructions](html/changelogs/__CHANGELOG_README.txt)
- [Changelog template](html/changelogs/example.yml)
- [Pull request template](.github/PULL_REQUEST_TEMPLATE.md)

### Build and validation

- [Build instructions](tools/build/README.md)
- [Build targets and dependencies](tools/build/build.ts)
- [Toolchain version pins](dependencies.sh)
- [CI validation and test setup](.github/workflows/byond.yml)
- [Dreamchecker configuration](SpacemanDMM.toml)
- [VS Code tasks](.vscode/tasks.json)

### Rust

- [BAPI FFI, safety, and build guidance](rust/bapi/README.md)

### Frontend

- [TGUI documentation](tgui/README.md)
- [TGUI testing guide](tgui/docs/writing-tests.md)
- [Frontend package manifest](tgui/package.json)
- [Root tooling scripts](package.json)

### Formatting and repository files

- [Editor configuration](.editorconfig)
- [Biome configuration](biome.json)
- [Prettier configuration](.prettierrc.yml)
- [Ignored files and generated artifacts](.gitignore)
