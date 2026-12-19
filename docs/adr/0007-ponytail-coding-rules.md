# 0007. Follow the Ponytail coding rules

Date: 2026-12-19 · Status: Accepted

## Context
Claude writes almost all of this project's code, in sessions on Scott's Mac and in cloud tasks. Scott isn't a developer, so he can't easily spot code that is bigger or more elaborate than it needs to be, and bigger code is harder to check and easier to break. Ponytail (github.com/DietrichGebert/ponytail, MIT license) is a short set of rules for AI coding agents that pushes the other way: the smallest change that fully works.

## Decision
Keep Ponytail's rules, unchanged and credited, in `AGENTS.md` at the top of the repo, the file most AI coding tools read on their own, and point `CLAUDE.md` at it so Claude Code follows it too. Where the two differ, `CLAUDE.md` wins. The same file is in the website (`bearhenson/pale-blue-web`).

## Consequences
- Changes should come out smaller, reuse more of what's already here, and end with a line or two on what was skipped and any risk.
- New logic gets a small check, which this project rarely had before.
- One more file to keep in step: `AGENTS.md` is only ever updated by copying a newer Ponytail, never edited by hand.
- Ponytail's "skip what nobody asked for" never covers this project's own rules: README, CHANGELOG, decision records and Notion stay part of every change.
