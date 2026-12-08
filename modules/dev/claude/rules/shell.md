---
paths:
  - "**/*.sh"
  - "**/*.bash"
  - "**/justfile"
---

# Shell

- Bash scripts start with `#!/usr/bin/env bash` and `set -euo pipefail`. In Nix-built scripts use `pkgs.writeShellScript`/`writeShellApplication` instead of a shebang path.
- Run `shellcheck` and `shfmt -i 2 -w` on scripts you touch.
- Quote every expansion; use arrays for argument lists.
