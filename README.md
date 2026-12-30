# aquaherd/homebrew-hamster

Draft Homebrew tap for [Hamster](https://github.com/projecthamster/hamster), a
GTK 4 time tracking application.

This tap is a CI-only scaffold for developing and testing a Homebrew formula
without installing Homebrew or Hamster on the maintainer machine. GitHub
Actions runs Homebrew's `brew test-bot` on a clean macOS runner.

## Status

- Targets upstream `v3.1-rc1`; update to `3.1.0` once the final release is
  tagged.
- Draft tap only; no PR to `Homebrew/homebrew-core` yet.
- `homebrew/core` currently has no `dbus-python` or `dconf` formulae, so this
  tap carries temporary `Formula/dbus-python.rb` and `Formula/dconf.rb`
  formulae alongside `Formula/hamster.rb`. This approach can be revisited
  before any core submission.

## Installing

```bash
brew install aquaherd/hamster/hamster
```

## CI

`.github/workflows/tests.yml` runs `brew test-bot` on `macos-26` for pushes to
`main`, pull requests, and manual dispatches. It runs tap syntax checks and
builds/tests the formulae from source in the runner environment.

## Notes

- Hamster requires a running D-Bus session bus; on Homebrew, start it with
  `brew services start dbus`.
- Bash completion is installed by upstream at
  `share/bash-completion/completions/hamster.bash`.
