# Changelog

## 0.1.2

- The generated controllers read their parameters as Rails 8 does, which needs
  CyberTrain 0.7.0's parameters (main from 58752bb): `params.expect(user: [...])`
  at sign-up and at `/setup`, so a body of another shape answers 400, and
  `request.remote_ip` and `request.user_agent` for the session's row.
- A list in the place of the new password (`password[]=...`) sets no password.
  Without this, a reset on that CyberTrain takes the list's text as the
  password. It takes the user's own reset link, so nobody else can do it.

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
