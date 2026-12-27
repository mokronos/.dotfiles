# AGENTS.md

## General Rules

- If you need a paragraph-long comment to justify why a workaround is OK, the code is wrong — fix the code.
- Do not preserve backward compatibility.
- Choose the simplest implementation that fully meets the current requirements.
- Prefer established, well-maintained libraries over custom implementations.
- Make architectural decisions for the long term. Do not accept a stopgap that only works for now and is meant to be replaced later.
- Not everything needs a test. Don't write any tautological tests.
- Don't write any unnecessary comments describing what the code does or why you did it that way. Code should be self explanatory.

## Dev Server

- Never stop a dev server you did not start.
- If you are on a worktree, always start a new dev server on an available port and give me the link so i can verify changes on worktrees as well

## Waiting

- Don't wait with a fixed sleep. Wait on the job itself: its exit, a log line or an open port.
- Run anything likely to take over two minutes in the background, with a time limit that fits it.
- Before a render, Cargo build or full test suite, check `uptime`. If the load is above the number of CPU cores, wait for it to drop.
