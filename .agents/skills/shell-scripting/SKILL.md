---
description: |
  Conventions for writing shell scripts: A MUST USE whenever a new shell script is written or an
  existing one is modified.
name: shell-scripting
---

This skill describes the conventions that every shell script in this repository must follow.

## Shebang

Every script must start with a shebang line naming the interpreter explicitly:

- `#!/usr/bin/env bash` for bash scripts;
- `#!/usr/bin/env sh` for POSIX shell scripts.

Bare `#!/bin/sh` or `#!/bin/bash` must be avoided, since the `env` form resolves the interpreter
through `PATH` and keeps the script portable across systems.

## Temporary Files

Temporary files and directories must be created with `mktemp` only. Predictable paths such as
`/tmp/my-script.log` must be avoided, since they collide between concurrent runs and are a
security risk. The template must include a descriptive name alongside the random part, so the
created paths remain recognizable when exploring `/tmp`. Cleanup of the created paths must be
arranged with a `trap` on exit:

``` sh
tmpdir=$(mktemp -d /tmp/myscript-XXXXXX)
trap 'rm -rf "$tmpdir"' EXIT
```

## Dependencies Comment

Every script must keep a comment section at the top listing its requirements, devised into two
parts:

1.  executables that come preinstalled on most Linux/macOS systems;
2.  executables that often should be installed manually.

The sections must be kept in sync with the actual requirements of the script:

``` sh
#!/usr/bin/env bash
#
# Requirements:
#   Preinstalled: awk, grep, sed
#   Manual:       jq, shellcheck
```

## Usage Help Command

Every script accepting arguments must support a help command that prints a usage message and exits
successfully. The `-h` and `--help` flags must be handled before any other argument parsing:

``` sh
usage() {
  cat <<EOF
Usage: ${0##*/} [-h] FILE...

Prints the line count of each given file.
EOF
}

case "${1-}" in
  -h|--help) usage; exit 0 ;;
esac
```

## Variable Names

Variable names must be written in lowercase, with words separated by underscores (`output_file`,
not `OUTPUT_FILE`). Uppercase names must be used for environment variables that act as
configuration for the script, i.e. for any variables coming from the outside:

``` sh
# LOG_LEVEL and OUTPUT_DIR are configuration from the environment;
# output_file is the script's own variable.
: "${LOG_LEVEL:=info}"
: "${OUTPUT_DIR:=/tmp}"
output_file="$OUTPUT_DIR/result.log"
```
