# snails-rugaroo

Compile a [Snails](https://snails-rb.org/) app to one Go binary with [rugaroo](https://github.com/rugaroo-ruby/rugaroo),
or run the same app on MRI to compare. Snails is built for the [Spinel](https://github.com/matz/spinel) AOT compiler;
this gem leaves the app and its `snails-core/` exactly as Spinel builds them and works on a copy in `tmp/rugaroo/`.

```sh
gem install snails-rugaroo          # or: gem "snails-rugaroo" in a Gemfile
cd my-snails-app
snails-rugaroo build                # -> build/bin/<app>-rugaroo (needs rugaroo on PATH, or RUGAROO=/path/to/rugaroo)
PORT=3000 build/bin/<app>-rugaroo

snails-rugaroo ruby -- -p 3000      # the same prepared app on MRI
```

The binary serves only when given a port (`PORT=` or `-p`); without one it prints usage and exits.

## What it changes in the copy

- **Serving.** Snails' per-request work sits behind `Tep::APP.dispatch(req, res)`. The copy serves that on WEBrick,
  which is Go's `net/http` (a goroutine per request) under rugaroo and the webrick gem under MRI. tep's own server, with
  its fd numbers, `IO.for_fd` and prefork `fork`, stays loaded but never runs. Requests still go through tep's parser,
  so query, cookie and body handling are Snails' own code. Streaming responses, WebSocket upgrades and `Set-Cookie`
  answer 501 for now.
- **`tep/net.rb`.** Its `sp_net_*` and `sp_crypto_*` functions live inside Spinel's C runtime. A stand-in provides the
  clock and `Tep::Crypto` on OpenSSL.
- **FFI: nothing changes.** rugaroo reads Spinel's `ffi_lib`/`ffi_func`/`ffi_const`/`ffi_buffer`/`ffi_read_*`/
  `ffi_callback` itself (its decision 375), so `snails-core/database/*.rb` compiles as Spinel's source. MRI has no such
  syntax; this gem's `lib/spinel/ffi.rb` provides it there over the ffi gem, and `snails-rugaroo` puts it on MRI's
  `RUBYLIB` (never rugaroo's `-I`, where it would be compiled instead of read).
- **Fixes MRI needs**, each a no-op once Snails has it upstream: `Form::FIELDS` read through a scope although it is a
  private constant (Spinel does not enforce `private_constant`:
  [matz/spinel#12343](https://github.com/matz/spinel/issues/12343)).
- **Signatures.** `sig/` corrects `.rbs` sidecars that say non-nil where the Ruby passes nil
  ([snails-rb/snails#105](https://github.com/snails-rb/snails/issues/105)).

`app/` is compiled leniently, as a gem is: Snails types its models through Spinel's inference, not its signatures
([snails-rb/snails#104](https://github.com/snails-rb/snails/issues/104)).

## Tested with

Snails main 91b921e5: the `--scaffold` app (posts with nested comments) answers 13 HTTP requests the same on MRI and
compiled, and [snails-benchmark](https://github.com/snails-rb/snails-benchmark)'s scenario app (`/up`, `/items/:id`)
the same under k6 load. See rugaroo's `overrides/snails/` for the harness and the numbers.

## Development

```sh
bundle install
ruby test/spinel_ffi_test.rb
```

`snails-rugaroo build` needs a rugaroo that reads Spinel's FFI syntax (decision 375's Snails amendment, 2026-11-21).
