# Funnel-run

Two self-contained HTML games publish to GitHub Pages from this repo via [`.github/workflows/build.yml`](.github/workflows/build.yml):

- **Marblewick** — the marble-run game, staged from [`game/Marblewick.html`](game/Marblewick.html) to the site root → https://toesnotfoes.github.io/Funnel-run/
- **Trick Lab** — the air-control trick game, staged from [`tricklab/index.html`](tricklab/index.html) to `/tricklab/` → https://toesnotfoes.github.io/Funnel-run/tricklab/

Each game lives in its own folder with its own checks; neither shares files with the other.
