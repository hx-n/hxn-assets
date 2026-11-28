# hxn-file

```text
haxelib install hxn-file 0.3.0
```

Read bundled assets and persist application saves and string preferences through
`hxn.Future`, using the same Haxe API on native and browser runtimes.

```haxe
final files = new hxn.file.Storage("com.example.game");
files.readAsset("levels/start.json").then(bytes -> loadLevel(bytes));
files.writeSave("slots/one.bin", saveBytes).then(_ -> showSaved());
files.setPreference("language", "en");
```

Keep the storage object while you use it, and call `close()` at the end. An
operation that started keeps its state until it completes. Handle rejected
futures. A missing save rejects, but a missing preference returns
`{found: false, value: ""}`.

Put bundled files under `assets/`, or select a directory with
`-D hxn_assets_dir=<directory>`. The init macro copies them next to the compiler output.
Mobile application hosts package the program's directory, so that the files are
under `assets/` in the iOS bundle and in the APK's assets. `hxn build` writes both.
On Android, hxn-file takes the VM and the activity from `hxn_android_context`, which
the hxn-window host defines. Without it, the host must initialize `ndk-context`.

On desktop, the default is a data directory for the application. iOS uses
Application Support, and Android uses its private files directory. In a web
page, the data is in an IndexedDB database named for the application in the
origin. `StorageOptions` can
override `assetDirectory` and the parent `dataRoot` for native hosts.

Browser builds need a served page host: Ash wasm with browser agents, or hxcpp
with Emscripten, threaded or unthreaded. Use `then` on the browser page thread.
There is no standalone WASI filesystem backend.

The package also supplies the URI I/O backend used by hxn-assets RemoteSource:
HTTP(S) reads/chunks and WS(S) messages, with bounded results and explicit cancellation.
Consumers normally use the typed asset source/stream API.

See [design and limits](https://github.com/hx-n/hxn-assets/blob/main/docs/design.md)
and [dependency notices](https://github.com/hx-n/hxn-assets/blob/main/packages/hxn-file/third-party/NOTICES.md).

## Logging

Diagnostics use core `hxn.Log` with target `hxn.file`. The application owns
`Log.level` and `Log.sink`. Frame loops drain native records at
`hxn.Loop.sync()`, and idle background work uses `Log.flush()`.
