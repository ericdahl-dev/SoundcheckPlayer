# Releasing

The steps live in the header comments of `.github/workflows/release.yml`. This file records the branch and versioning decision.

## Release branches and versions

- Releases are cut by pushing a `vX.Y.Z` tag. The marketing version comes from the tag, and the build number is `run_number.run_attempt`.
- On 2026-12-23, `release/1.0` was cut from `v1.0.1` for a Mac-only bug-fix build (1.0.3) to replace Mac 1.0.1 at App Review. It carries only cherry-picked Mac fixes (PR #235).
- `release/1.0`'s own `release.yml` builds macOS only, and its tag check requires the commit to be on `release/1.0`. A tag on `release/1.0` does not upload an iPhone build, so TestFlight's iPhone 1.0.2 stays.
- Main's `release.yml` is unchanged and builds iOS and macOS.
- Main's next tag must be above 1.0.3 (for example `v1.0.4` or `v1.1.0`), because 1.0.3 is taken by `release/1.0`.
- A fix for `release/1.0` lands on main first, then is cherry-picked onto `release/1.0` with `git cherry-pick -x`. Never merge main into `release/1.0`.
