# Global instructions

- Never include "Co-Authored-By: Claude", "Generated with Claude Code", or any other Claude/AI attribution in commit messages or PR bodies. Write only the descriptive message itself.
- Before every commit, run the `ponytail:ponytail-review` skill on the diff. Fix what it finds, or tell me why a finding should stay.
- This is macOS: scripts must allow for BSD tools (sed has no `\b`; `cp -n` exits non-zero under `set -e`).
- For a design change, propose the approach in a few lines before you build it.
- When the task is finished, stop any dev server you started (check the port it used).
