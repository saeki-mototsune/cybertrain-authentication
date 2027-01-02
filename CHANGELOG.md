# Changelog

## 0.1.6

- The generated tests name the mail job as Rails' assertions do,
  `assert_enqueued_jobs 1, only: "cybertrain mail"`. It needs CyberTrain's main
  from f4e78deb. In tests an earlier version wrote, put `only:` before
  `"cybertrain mail"`: that main still takes the word as a second argument, and
  CyberTrain 0.7.0 will not.

## 0.1.5

- `--confirmable` over an application on MySQL that has its users already: the
  migration that adds the columns is written in MySQL's SQL. It called SQLite's
  `strftime`, which MySQL refuses, so `db migrate` failed. A migration an earlier
  version wrote is not changed: in it, replace `strftime('%Y-%m-%d %H:%M:%S', 'now')`
  with `UTC_TIMESTAMP(6)`. Where it has failed already, drop the columns it
  added first: MySQL does not roll back `ALTER TABLE`, and the next run would stop
  at the first of them.

## 0.1.4

- The generator takes a `config/routes.rb` that opens with Rails' line,
  `Rails.application.routes.draw do`, as well as with `Cybertrain::Routes.draw do`.
  It needs CyberTrain's main from 078cae5.

## 0.1.3

- The generated models are written in Rails' forms, which needs CyberTrain
  0.7.0's models (main from bfe8fbf): `class User < ApplicationRecord`,
  `class Session < ApplicationRecord`, and the `before_validation` callbacks by
  name. A model an earlier version wrote keeps working; run again, the generator
  prints the difference.

## 0.1.2

- The generated controllers read their parameters as Rails 8 does, which needs
  CyberTrain 0.7.0's parameters (main from 58752bb): `params.expect(user: [...])`
  at sign-up and at `/setup`, so a body of another shape answers 400, and
  `request.remote_ip` and `request.user_agent` for the session's row.
- A list or an uploaded file in the place of a password or an address counts as
  blank: at sign-up, at `/setup`, in a password reset and on the account page
  (`text_param`, a new private method of the generated `Authentication`
  concern). Without this, on that CyberTrain, the text of the list or of the
  file (its name and size, which others can guess) becomes the password. Only
  the person who sets the password can send one, not somebody else. In an
  application generated before, apply the concern's diff together with the
  controllers': they call the new method.
- `--force` replaces the authentication block of a 0.4 application also when its
  session id has the `.to_s` that CyberTrain 0.7.0's `gen` asks for.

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
