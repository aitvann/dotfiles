#!/usr/bin/env bash
# update-libraries.sh — index the documentation of the project's libraries, as listed in
# docs-mcp-server-libraries.toml, into the docs-mcp-server document store.
#
# Requirements (external commands):
#   Preinstalled (present on most Linux/macOS by default):
#     (none)
#   Not preinstalled (must be installed separately):
#     - dasel          TOML parsing (>= 3.12.0, for the `plain` output format)
#     - docs-mcp-server  the tool that indexes the docs

set -euo pipefail

# Print usage and a detailed description of what the script does
usage() {
    cat <<'EOF'
update-libraries.sh — index the documentation of the project's libraries into the
docs-mcp-server document store.

Usage:
  update-libraries.sh [libraries.toml] [--only name1,name2,...] [-- docs-mcp-server flags...]

Arguments:
  libraries.toml
      Path to the TOML file listing the libraries (default:
      docs-mcp-server-libraries.toml in the current directory).
  --only name1,name2,...
      Comma-separated list of library names. Only the listed libraries are
      processed; every other entry of the TOML file is ignored. The listed
      libraries are scraped unconditionally, so docs-mcp-server reports their
      own state (e.g. "Already scraped") instead of the script skipping them.
  --
      Delimiter. Everything after it is passed verbatim as extra flags to every
      `docs-mcp-server scrape` invocation (e.g. --replace, --max-pages N,
      --scope domain).
  -h, --help
      Show this help and exit.

The TOML file must contain one [[libraries]] table per library:

  [[libraries]]
  name = "react"
  description = "React JavaScript library"
  url = "https://react.dev/reference/react"

`name` is the library name under which the documentation is indexed in
docs_mcp_server; `url` is scraped; `description` is only shown in the script's
progress messages and must be a single line. The file is parsed as TOML by
dasel, so the full TOML syntax is accepted.

What the script does:
  1. Parses the TOML file into (name, description, url) entries, keeping only
     the entries named by --only when it is given.
  2. Lists the libraries already indexed in docs_mcp_server.
  3. For every entry (unless --only is given, in which case every entry is
     scraped unconditionally and docs-mcp-server reports its own state):
       - already indexed and not failed: skipped with a message;
       - indexed with status "failed": rescraped with --replace;
       - otherwise: scraped with `docs-mcp-server scrape <name> <url>`.
EOF
}

# Parse args: the optional TOML path and --only before `--`, docs-mcp-server
# flags after it (e.g. update-libraries.sh --only react,vue -- --max-pages 10)
toml_file="docs-mcp-server-libraries.toml"
only_names=""
extra_flags=()
while [[ $# -gt 0 ]]; do
    case "$1" in
    --)
        shift
        extra_flags=("$@")
        break
        ;;
    --only)
        [[ $# -ge 2 ]] || {
            echo "Error: --only requires a comma-separated list of library names" >&2
            exit 1
        }
        only_names="$2"
        shift 2
        ;;
    -h | --help)
        usage
        exit 0
        ;;
    -*)
        echo "Error: unknown flag: $1 (see --help)" >&2
        exit 1
        ;;
    *)
        toml_file="$1"
        shift
        ;;
    esac
done

# Print a script message so that it stands out among the output of the
# docs-mcp-server commands (bold when writing to a terminal).
if [[ -t 1 ]]; then
    highlight=$'\033[1m'
    highlight_off=$'\033[0m'
else
    highlight=""
    highlight_off=""
fi

say() {
    printf '%s===> %s%s\n' "$highlight" "$*" "$highlight_off"
}

[[ -f "$toml_file" ]] || {
    echo "Error: no such file: $toml_file" >&2
    exit 1
}

# Extract (name, description, url) entries as raw TSV lines; entries without
# a name or a url are dropped. The `plain` writer (dasel >= 3.12.0) emits each
# spread element as one unquoted line.
# shellcheck disable=SC2016 # $root is a dasel variable, not a shell one
mapfile -t entries < <(dasel -i toml -o plain \
    '($root.libraries ?? []).filter(has("url") && has("name")).map(join("\t", [name, description ?? "", url]))...' \
    <"$toml_file")

# Keep only the entries named by --only (comma-separated list)
if [[ -n "$only_names" ]]; then
    declare -A wanted=()
    IFS=',' read -ra only_list <<<"$only_names"
    for n in "${only_list[@]}"; do
        # Trim surrounding whitespace
        n="${n#"${n%%[![:space:]]*}"}"
        n="${n%"${n##*[![:space:]]}"}"
        [[ -n "$n" ]] && wanted["$n"]=1
    done
    filtered=()
    for entry in "${entries[@]}"; do
        IFS=$'\t' read -r name _rest <<<"$entry"
        [[ -n "${wanted[$name]:-}" ]] && filtered+=("$entry")
    done
    entries=("${filtered[@]}")

    # Report requested names that are absent from the TOML file
    for n in "${!wanted[@]}"; do
        found=0
        for entry in "${entries[@]}"; do
            IFS=$'\t' read -r name _rest <<<"$entry"
            [[ "$name" == "$n" ]] && found=1 && break
        done
        ((found)) || echo "Warning: library \"$n\" (--only) is not listed in $toml_file" >&2
    done
fi

if ((${#entries[@]} == 0)); then
    echo "Error: no [[libraries]] entries with a name and a url found in $toml_file" >&2
    exit 1
fi

# Get the names of the already-indexed libraries and of those with a version
# whose status is "failed" from docs-mcp-server.
libs_json=$(docs-mcp-server list --output json --quiet --no-logo 2>/dev/null || true)
indexed_names=""
failed_names=""
if [[ -n "$libs_json" ]]; then
    indexed_names=$(dasel -i json -o plain 'map(name)...' <<<"$libs_json" || true)
    # shellcheck disable=SC2016 # $this is a dasel variable, not a shell one
    failed_names=$(dasel -i json -o plain \
        'filter(versions.any($this.status == "failed")).map(name)...' <<<"$libs_json" || true)
fi

# Check whether a name is one of the newline-separated names
is_in() {
    local needle=$1
    local haystack=$2
    [[ -n "$haystack" ]] && grep -Fxq -- "$needle" <<<"$haystack"
}

total=${#entries[@]}
say "Libraries total: $total (from $toml_file)"

failed=0
index=0
for entry in "${entries[@]}"; do
    index=$((index + 1))
    IFS=$'\t' read -r name description url <<<"$entry"

    # With --only, the scrape is run unconditionally, so that docs-mcp-server
    # itself reports the state of the library (e.g. "Already scraped") rather
    # than the script skipping it.
    if [[ -z "$only_names" ]] &&
        is_in "$name" "$indexed_names" && ! is_in "$name" "$failed_names"; then
        say "[$index/$total] $name is already indexed, skipping"
        continue
    fi

    # A library whose indexed status is "failed" is rescraped with --replace,
    # and the reason for the rescrape is printed.
    rescrape_flags=()
    if is_in "$name" "$failed_names"; then
        rescrape_flags=(--replace)
        say "[$index/$total] Scraping $name ($description), the indexed status is \"failed\""
    else
        say "[$index/$total] Scraping $name ($description)"
    fi

    if ! docs-mcp-server scrape "$name" "$url" "${rescrape_flags[@]}" "${extra_flags[@]}"; then
        echo "Error: failed to scrape $name" >&2
        failed=$((failed + 1))
    fi
done

if ((failed > 0)); then
    say "Done: $((total - failed))/$total libraries indexed, $failed failed"
    exit 1
fi
say "Done: $total/$total libraries indexed"
