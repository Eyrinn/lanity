# Lanity

An iPhone app for organizing everyday life: capture your own ideas, goals and needs, and see
them through to done. Lanity is licensed under the Mozilla Public License 2.0 (`LICENSE`).

## Build

You need the Xcode major version that `XCODE_MAJOR` sets in `.github/workflows/ci.yml`, and
[mise](https://mise.jdx.dev), which installs the XcodeGen version that `.mise.toml` pins.

1. Run `scripts/generate.sh`. It generates `Lanity.xcodeproj` from `project.yml`. The
   project is not committed, so run the script again after each change to `project.yml`.
2. Open `Lanity.xcodeproj` and run the `Lanity` scheme.

## Signing team

To run the app on a device, Xcode needs your development team. Do not set the team in
Xcode's Signing & Capabilities tab: `scripts/generate.sh` replaces the project, and the team
is lost. Set it in a local file instead:

1. Copy `Config/Local.xcconfig.example` to `Config/Local.xcconfig`.
2. Set `DEVELOPMENT_TEAM` in it to your ten-character Team ID.
3. Run `scripts/generate.sh`.

Git ignores `Config/Local.xcconfig`, so the team stays on your machine. When the file does
not exist, `scripts/generate.sh` creates it empty, and the project builds for the simulator
without a team.
