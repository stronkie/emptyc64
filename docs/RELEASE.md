# Releasing a C64 game

## Where things go
- **GitHub**: the C64 version of an existing game goes into **that game's own repo**, folder `C64/` (like Ghost Zappers: `stronkie/ghostzappers`, folder `C64`). Newest .d64 files in `C64/`, older ones in `C64/previous versions/`, a `C64/README.md` with a changelog. A brand-new C64-only game gets its own repo (Mark creates it; then `add_repo` with access "push"). The list of repos is in Claude's memory `/topics/github-repos.md`.
- **Mark's PC**: `C:\Users\mstro\Downloads\Stronkie Soft\C64\<game>` - the latest .d64 (full + demo) at the top, older builds into its `previous versions` folder, manual / box / labels into `docs`, screenshots into `screenshots`. Files that fit nowhere go loose into `C:\Users\mstro\Downloads`.
- **itch.io**: https://stronkie.itch.io/ - **every C64 version always gets its own C64 page** (Mark's rule, 11 Dec 2026), named `<Game> (Commodore 64)`, e.g. "Stronkie's Battleships (Commodore 64)". Never put C64 files on the Amiga game's page, and leave the Amiga page as it is. The C64 page has: the latest full .d64 (paid, 1 euro like the other C64 pages), exactly one free C64 demo, and the free C64 manual / box / labels.

## When
- A new C64 port gets its own page when the port is ready (like the existing C64 pages). After that:
- New builds are not published right away: the one weekly scheduled task **"Stronkie Soft Update Sunday"** publishes everything newer than what itch shows. Exception: Mark asks to publish now.
- Every version in between gets a changelog entry, so the Sunday devlog can list them all.
- When a build is done: send Mark the .d64 files (full + demo) to download.

## itch page rules (Mark's)
- Every game page is paid; never touch a price. A new paid file copies the price settings of the file it replaces.
- Visible: latest versions + exactly one free demo per machine + free manual / box / labels. Older files hidden, not deleted.
- A release = files + "New in Vx.y" in the description + screenshots + a devlog + a short announcement for his followers.
- Use the new Stronkie Soft banner (`Downloads\Stronkie Soft\Graphics\Stronkie_Soft_Banner_2026.jpg`) in posts.
- Never mention GitHub on itch.
- The upload recipe (Claude in Chrome) is the same as for the Amiga games: see `docs/RELEASE.md` in the Amiga toolkit (`stronkie/empty-amiga-game`).
