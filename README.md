# cybertrain-authentication

Sign-in with an email address and a password for
[CyberTrain](https://github.com/saeki-mototsune/CyberTrain) applications, as
Rails' `generate authentication` gives it: `cybertrain generate authentication`
writes the models, the controllers, the views and their tests into the
application, and they are the application's code from then on. This is a spin
package that holds the generator and nothing else, so no program compiles any
of it.

```sh
cybertrain spin add cybertrain-authentication --git https://github.com/saeki-mototsune/cybertrain-authentication --ref v0.1.6
cybertrain generate authentication
cybertrain db migrate
cybertrain server      # then open /sign_up
```

It needs CyberTrain 0.7.0 or newer. Older releases hold this generator
themselves and need no package. It runs with the `cybertrain` command that
`gem install cybertrain` installs; the command that `spin install` builds
cannot run a package's generator.

An application that has its authentication already needs nothing: its code does
not refer to this package. Add the package to run the generator again.

## What it writes

| Option | |
| --- | --- |
| none | sign-up, sign-in, sign-out, a password reset by mail, and an account page for a new address, a new password or the end of the account |
| `--invite-only` | no sign-up page. The first user is made with `./NAME user EMAIL`, or at `/setup`, which answers only to this machine, with the one-time token that the server prints when it starts, and only while there is no user |
| `--confirmable` | a new account confirms its address by mail before it can sign in, and a new address on the account page takes effect once its own link is opened |
| `--force` | overwrites the files that you edited, see below |

`--invite-only` and `--confirmable` can be given together. Every mode also has:

- `app/controllers/concerns/authentication.rb`, included into
  `ApplicationController`: every action asks for a signed-in user unless its
  controller says `allow_unauthenticated_access`, and `require_admin` guards
  what only admins may see;
- the tasks `./NAME user EMAIL`, `./NAME user:admin EMAIL` and
  `./NAME user:unadmin EMAIL`;
- a lock after repeated wrong passwords, a limit on the attempts from one
  address, and "Keep me signed in";
- the jobs page at `/admin/jobs`, for admins;
- tests, with `sign_in_as users(:one)` for your own.

CyberTrain's
[guide](https://github.com/saeki-mototsune/CyberTrain/blob/main/docs/guide/authentication.md)
explains the generated code and its settings.

## Running it again

The generator writes each file once and makes each edit once, so a second run
changes nothing. Over an application that an older release generated, or one
generated without `--confirmable`, it writes the files that are missing and a
migration with the missing columns. A file with other content than it would
write is left alone, and its diff is printed; `patch -p1` applies the whole
output. With `--force` it overwrites those files instead, so commit your work
first.

In an application that 0.4 generated, `include Authentication` takes the place
of the authentication block in `ApplicationController`, and `config/routes.rb`
gets the line of the jobs page, which needs that include. Without `--force`,
the diffs of both are printed. With it, both files are changed, unless you
edited the block: then it is left alone also with `--force`, and both diffs are
printed, to apply by hand. The `.to_s` that CyberTrain 0.7.0's `gen` asks for
in `resume_session` is no such edit.

The tests that 0.4 generated are replaced by new ones under other names. With
`--force` the generator deletes the old files, edited or not. Without it, it
only names them, each with the file that replaces it, and you delete them.

The lines that `cybertrain generate agent_tokens`, of
[cybertrain-agent](https://github.com/saeki-mototsune/cybertrain-agent), added
to these files are kept, also with `--force`.

## What CyberTrain keeps

All that the generated code calls is CyberTrain's: `Cybertrain::Password`, the
signed links, the session and its lifetime, `rate_limit`, the mailers,
`jobs_page`, the settings, and the English and Japanese texts of the pages.

## Development

```sh
spin test                              # script/generator-test: what `spin publish` asks for
script/generator-test                  # every test; they need Ruby and no Spinel
script/generator-test upgrade check    # these ones
script/application-e2e signup          # an application, end to end
```

`script/application-e2e VARIANT...` makes an application with the generator,
builds it, runs its tests, serves it and drives it with curl, or runs the
generator over an application of 0.4 and builds that; its first lines say what
each variant does. It needs Spinel, the `sqlite3` command and `patch`, and
takes some ten minutes a variant.

Both use a checkout of CyberTrain in `../CyberTrain`, or in `CYBERTRAIN_ROOT`.
CI (`.github/workflows/ci.yml`) runs them on the CyberTrain branch or release
that `FRAMEWORK_REF` names, and once a week on CyberTrain's main. A pull
request that changes documents alone runs the generator's tests only.

## License

MIT, see [LICENSE](LICENSE).
