# Release Checklist

This is the ordered gate a JustChill iOS release passes, from the last commit on `trunk` to a build
on the owner's phone. Nothing on this page is optional.

## Before the tag

- **Gate.** `/release` runs `scripts/gate` before tagging. The script is the gate's only
  definition; don't hand-write a substitute here.
- **Version.** `MARKETING_VERSION` in `project.yml` equals the tag without its `v`, landed on
  `trunk` in its own commit before `/release` runs.
- **QA passes**, on a real device:
  - clean install
  - a week of daily use
  - a real upgrade over the previous build — never delete the app first; only an upgrade runs the
    migrations against real data
- **Restore drill.** Losing the phone is survived only by a copy that comes back, and this line is
  what asks for the proof:
  - save a file from the installed build, and write down the counts and the month's figures first;
  - bring it back on a clean install, and confirm all of them;
  - read the figures from the app's screens, not from the message after the Restore;
  - a release with a schema change also runs the drill in `.claude/rules/grdb.md`.
- **The declarations agree.** The App Store privacy label, the tracking answer and the privacy policy
  describe one app. Today that app sends nothing anywhere. If a release changes that, a cloud copy for
  instance, all three change in the same release, never after.

## The tag

[`/release`](../.claude/commands/release.md) does the tagging, the pre-flight and the GitHub
release. Nothing else here.

## After the tag

A tag and a GitHub release reach no one. Until the TestFlight ticket lands, the owner installs the
tagged build on their phone from Xcode, as an upgrade over the previous one.
