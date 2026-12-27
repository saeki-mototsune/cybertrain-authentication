# Changelog

## 0.1.1

- The generated `resume_session` reads the session's id with `to_s`. CyberTrain
  is about to keep the type of a session value, and the id then reads back as
  an Integer, which has no `empty?`. An application generated before needs the
  same two lines by then: a second `generate authentication` prints them as a
  diff.

## 0.1.0 (2026-12-27)

- `cybertrain generate authentication`, with the options `--invite-only`,
  `--confirmable` and `--force`: the generator of CyberTrain's main before
  0.7.0, moved here unchanged. CyberTrain held it itself up to 0.6.1, whose
  generated files differ in a few lines.
