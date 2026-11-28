# Conventions

[Design](design.md) describes the implementation. Each repository owns its
issues. Before you change an area, run `git bug bug` in this repository. Keep
plans, alternatives, measurements and unfinished work in those issues.

## Code and APIs

- Keep platform operations asynchronous through hxn.Future. Copy guest inputs
  before you acknowledge them. Keep the store state for pending work.
- Keep the Rust core independent of the HashLink, Ash and hxcpp adapters. Do
  not select runtimes with Cargo features. Generate bindings and the API
  manifest with hxn.
- Resolve portable relative paths inside scoped roots. Keep bundled files
  read-only. Keep saves and preferences separate for each application.
  Complete browser writes only after IndexedDB commits.
- Bound the size of whole files, the pending operations and the buffers that
  the browser owns.
- Teach assets authored with metadata through
  `@:build(hxn.assets.Assets.build())` and `@:asset` declarations. Fields
  contain decoded payload values of the declared type. Generate addresses
  separately, under `addresses`. Embed data that is known at compilation. Mark
  data that exists only at runtime with `@:dynamicAsset`. Expected types select
  and check the runtime decoding. The application decodes untyped dynamic data.
  Reserve hand-built catalogs for provider and import boundaries, and for
  low-level tests.
- Canonical filesystem containment uses normalized host separators and
  directory boundaries. Logical asset keys keep their portable forward-slash
  syntax.
- Abstracts marked `@:assetValue` decode as their underlying types. hxn-assets
  knows the types of no other library by name.
- Keep asset identity separate from logical addresses. Check optional digests
  before caching. Keep providers independent of service implementations.
- Keep remote values explicitly dynamic. Preserve WS message boundaries and
  the semantics of HTTP chunks. Bound queues and results. On unload or failure,
  close the streams that you own. Never fetch remote metadata URIs during
  compilation. Authentication belongs to the application. Native and browser
  TLS verification stays enabled.
- Public workflows use installed hxn CLI plugins and compiler init macros.
  Test runners, app hosts and fixtures that only this repository uses live
  under tests/.
- If APIs or workflows change, update these guides and the package skill.
  Links in the skill documentation are absolute HTTPS URLs.

## Verification

Run `cargo fmt --all`, `cargo clippy --workspace --all-targets` and
`cargo test --workspace`. Format hand-written Haxe with the Haxe formatter.
Run runtime programs under timeouts. Repeat concurrent tests. The installed
consumer checks run the asset and file programs against the released ZIPs,
without Rust.

The file fixture is tests/check/Main.hx, and the Cargo metadata of hxn-file
selects it. From packages/hxn-file, run `hxn run hl`, `hxn run hl --vm ash`,
the JIT and interpreter options of Ash, `hxn run cpp` and `hxn run cppia`. The
browser checks use `hxn run hl --wasm --threads --browser --vm <ash>`. They
also use `hxn run cpp --wasm --browser`, with and without `--threads`. Use a
version of Ash that supports wasm native libraries and page agents.

From the workspace root, run `python3 tests/assets/run.py --hxn <hxn>`. It
runs these tests:

- The catalog and cache suite.
- Typed embedded and dynamic values.
- Annotation compile errors.
- Exact staged and runtime catalogs.
- Inlining and dead-code elimination.
- Reuse of the compiler server.
- Invalidation after an asset edit.

The runner uses an Ash executable, and `--ash` overrides it. It writes isolated
temporary output under target/. Emscripten fixtures enable
HXCPP_LINK_MEMORY_GROWTH for the stress cases with bounded payloads. The heap
policy of the application stays configurable.

`tests/assets/runtimes.py` runs the real FileSource and save fixture with
generated catalogs. Its modes are `hl`, `ash`, `ash-jit`, `ash-interp`, `cpp`,
`cppia`, `wasm`, `emcc` and `emcc-threads`. It builds the adapters with hxn,
then compiles the consumer fixture. For local tool locations, set `--hxn`,
`--cli`, `--ash` or `--chrome`. The Emscripten modes need the environment of
the Emscripten SDK.

`tests/assets/remote.py` runs real HTTP, HTTPS, WS and WSS fixtures with a
temporary CA and server certificate. Native code trusts that CA explicitly.
Browser tests use a test-only Chrome flag for the temporary certificate.
Include TLS rejection, fragmented and empty messages, backpressure, errors and
the cancellation of pending reads. Do not copy that test browser flag into
application tooling. Test installed haxelib discovery and direct Haxe
compilation, as well as hxn.

On macOS, mobile verification runs this command from the workspace root:

```
python3 tests/mobile/run.py ios-sim|android hl|cpp --device <simulator-UDID-or-adb-serial>
```

The selected simulator or emulator must already be booted. `--hxn`, `--cli`
and `--ash` select matching local tools. Ash uses its native AOT target. The
host for the hxcpp iOS simulator uses x86_64. It needs a simulator runtime that
supports Intel apps (iOS 17 with Rosetta on Apple Silicon). Install the target
standard libraries for the Rust toolchain that the repository pins.

Android uses an arm64 device or emulator, SDK 35, build-tools 36.1.0, NDK
27.0.12077973 and JDK 17 or newer. `ANDROID_HOME`, `ANDROID_NDK_ROOT` and
`JAVA_HOME` override the local SDK locations.

These test-only hosts install a signed simulator app or APK that contains the
staged assets. Three fresh process launches check these things:

- Default reads through NSBundle and AAssetManager.
- Typed JSON and PNG decoding, and content IDs.
- Persistence of saves and of Unicode preferences.
- One log sink that Rust and Haxe share.
- The real remote fixture.

Each build has a unique success nonce. On Android, ndk-context is initialized
in the Cargo graph of the test adapter. The Android run forwards only the
fixture ports, and it finishes its Activity after the Haxe event loop drains.
Afterward, the apps and the owned port mappings are removed. Build output and
captured logs stay under target/mobile. Timeouts bound all runtime
invocations.

The final app hosts link the platform libraries after hxcpp builds the static
archive. The fixture defers those libraries in the link XML of its private
archive. The Ash Android host supplies the API suffix in its final clang
target. This wiring belongs to tests/, not to the published hxn CLI tooling.

Simulator and emulator passes do not check physical devices, suspend and
resume, or network transitions. Report the runtimes that you did not run.
Until its CI passes, Windows is not verified.

The Checks workflow runs the Rust, formatting, dependency-notice and annotation
checks on Linux. The Native workflow runs the file, asset and remote fixtures
under stock HashLink on Linux and Windows. It also runs them under all three
Ash modes, hxcpp and CPPIA on Linux, macOS and Windows. The Browser workflow
runs real Chrome pages with Ash wasm and with both Emscripten threading modes.

The pinned hxn checkout is under tests/.tools, outside the restored Cargo
target caches. All of these workflows use the pinned hxn source and CLI, and
bounded runtime invocations. CI keeps the logs of failed runtimes as
artifacts. `tests/ci/run.py` runs the file, asset and remote checks of each
runtime together. Its asset fixtures use a file binding that is built with the
same profile and toolchain.

Release gates separately install the assembled prebuilt ZIPs, with Rust
disabled. Native fixture runners put the binding directory on the search path
of the VM loader, and on Windows that includes `PATH`. This matches
`hxn check`. Browser profile cleanup is best-effort. The process exit status
and the expected success marker of the fixture still decide the test result.

The mobile runner is a separate local verification. These CI workflows do not
exercise mobile apps or device lifecycle transitions.

## Packaging and commits

hxn-file contains prebuilt native bindings, and hxn-assets is Haxe only. Keep
the LICENSE of each package. Generate the file notices with
`python3 scripts/third_party_notices.py --package hxn-file --output packages/hxn-file/third-party --extra-manifest <hxn>/Cargo.toml --extra-package hxn-hl`.
Check them with `--check`. Keep the BSD terms of the Haxe format codec in
`packages/hxn-assets/third-party`.

Do not commit or push unless someone asks. Commit messages are short, and they
contain no assistant attribution. They cite the full issue ID in a `git-bug:`
trailer. Close an issue in git-bug only after its acceptance criteria are met.
Git-bug synchronization is separate from source pushes, and it requires a
request.

## Releases

Both haxelibs share the workspace version and a `v<version>` tag. The release
workflow builds the native bindings of hxn-file for desktop, iOS, Android,
threaded Ash wasm and both Emscripten modes. For Android, it builds arm64, and x86_64 for
emulators in CI. It merges the platform binaries of hxn-file and assembles
hxn-assets from its sources. It checks that each ZIP is smaller than the
haxelib limit of 2^28 bytes.

The workflow checks the archives before it installs both ZIPs for the native
and real browser consumer checks. Tests use installed classes and binaries.
Test fixtures and Rust source stay outside the packages. Installed checks
disable Rust tooling. Package skills and notices ship with the package that
owns them.

Configure the HAXELIB_PASSWORD secret of the repository for the darmie
publisher. Each manual workflow run checks and keeps the archives, and it does
not publish them. After main CI passes, tag the same commit. Each tag run
publishes both archives and checksums to one GitHub release. Then it submits
hxn-file before hxn-assets.

If submission fails after the GitHub release exists, run Publish existing
release with that immutable tag. It verifies the tag, the archive metadata,
SHA256SUMS and the GitHub asset digests. Then it submits only the missing
Haxelib versions. It does not rebuild archives or move a release tag. Each
rejected password stops the retries. Transient upload failures are retried
after a check for server acceptance.

After Haxelib accepts both packages, refresh the released API references and
skills on hxn.dev.

## Logging

Use the core `hxn::log` in hxn-file, with the target `hxn.file`. Use `hxn.Log`
in asset runtime code, with the target `hxn.assets`. Applications own the levels and the
sink. Do not log payloads, credentials or remote query strings. Idle native
records need a flush that the application drives. Frame loops drain with
`hxn.Loop.sync()`.
