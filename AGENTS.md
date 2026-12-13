Guidance for AI agents working in this repository.

Instructions from @CONTRIBUTING.md SHALL be followed very strictly.

## Relevant Documentation

Relevant documentation must be obtained before doing any work.

@stow-home/maintenance/.local/bin/scrape-docs lists available libraries. The documentation is
up-to-date at the moment and does **NOT** require re-scraping.

## Writing Style

Applies to agent instructions, just this document for now.

Prose must describe the correct state of the artifact rather than commanding the reader.
Reader-addressed imperatives ("you must", "do not", bare imperatives) must be avoided in favor of
deontic "must be" with a gerund or verbal-noun subject (e.g. "modifying the backup must be
avoided" rather than "do not modify the backup").

## Memory

Notes that accumulate across sessions and must be available to future work. Each subsection
records one piece of operational knowledge about this repository, so that an agent starting
cold can act correctly without rediscovering it. Memory must be kept up-to-date with the real
state of things, and staleness must be avoided.

### Testing scrape-docs

Applies to tasks that require editing the script itself.

Running `stow-home/maintenance/.local/bin/scrape-docs` actually invokes `docs-mcp-server scrape`
for every selected library, which takes a very long time. Running it to completion while testing
must be avoided. Instead, a mock `docs-mcp-server` that only echoes its arguments must be placed
on the `PATH` (for example in a temporary directory), and the script's logic must be verified
against that. A few seconds of work is enough to test the script unless it really needs to be run
to completion.
