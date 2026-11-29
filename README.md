# hxn-assets

[![Checks](https://github.com/hx-n/hxn-assets/actions/workflows/checks.yml/badge.svg)](https://github.com/hx-n/hxn-assets/actions/workflows/checks.yml)
[![Native](https://github.com/hx-n/hxn-assets/actions/workflows/native.yml/badge.svg)](https://github.com/hx-n/hxn-assets/actions/workflows/native.yml)
[![Browser](https://github.com/hx-n/hxn-assets/actions/workflows/browser.yml/badge.svg)](https://github.com/hx-n/hxn-assets/actions/workflows/browser.yml)

Two Haxe packages share this workspace. hxn-file gives asynchronous file
access and application persistence. hxn-assets builds on it with typed,
annotated assets, dependency loading and optional content addressing. Both run
on native and browser runtimes through hxn. An application can use hxn-file
alone.

```text
haxelib install hxn-assets 0.3.1
```

This installs hxn-file too. Use `haxelib install hxn-file 0.3.1` for file I/O alone.

## hxn-file: files, saves and preferences

Read bundled bytes, write saves for the application, and store string
preferences. Operations return `hxn.Future`. In a web page, the data is in
IndexedDB.

```haxe
final files = new hxn.file.Storage("com.example.game");
files.readAsset("levels/start.json").then(bytes -> trace(bytes.toString()));
files.writeSave("slots/one.bin", haxe.io.Bytes.ofString("checkpoint"))
    .then(_ -> trace("Saved"));
files.setPreference("language", "en");
```

Bundled files are in `assets/` by default. Keep `files` while you use it, and
call `close()` at the end. A failed operation rejects its future.
See the [hxn-file API](https://github.com/hx-n/hxn-assets/blob/main/packages/hxn-file/README.md)
for roots, limits and mobile packaging.

## hxn-assets: annotated, typed payloads

Declare assets with metadata instead of catalog entries or hashes. Data that
is known at compile time is decoded and embedded. JSON becomes typed Haxe
values, text becomes `String`, binary data becomes `Bytes`, and PNG becomes
`ImageData`.

```haxe
typedef LevelData = {name:String, lives:Int};

@:build(hxn.assets.Assets.build())
class GameAssets {
    @:asset("levels/start.json")
    @:contentAddressed
    public static var Start:LevelData;
}
```

With `assets/levels/start.json` containing `{"name":"start","lives":3}`,
`GameAssets.Start.name` is immediately available as `"start"`.
`GameAssets.catalog()` and `GameAssets.addresses.Start` provide the generated
catalog and logical address for provider-based loading.

Mark data that exists only at runtime with `@:dynamicAsset`. Its declared type
selects the decoder that `GameAssets.load(loader)` uses. `RemoteSource` supports HTTP(S) values
and byte streams, and typed WS(S) message streams. `AssetLoader` loads
dependencies, verifies content IDs and caches bounded byte payloads.
See the [hxn-assets API](https://github.com/hx-n/hxn-assets/blob/main/packages/hxn-assets/README.md)
for dynamic fields, remote streams and the `hxn assets` CLI commands.

[hxn-graphdb](https://github.com/hx-n/hxn-graphdb) captures typed knowledge
from assets and live state into an embedded graph database.

The [design](https://github.com/hx-n/hxn-assets/blob/main/docs/design.md) and
[conventions](https://github.com/hx-n/hxn-assets/blob/main/docs/conventions.md)
cover ownership, platform behavior and verification. Each package keeps its
own license and third-party notices, for [hxn-file](https://github.com/hx-n/hxn-assets/blob/main/packages/hxn-file/third-party/NOTICES.md)
and [hxn-assets](https://github.com/hx-n/hxn-assets/blob/main/packages/hxn-assets/third-party/NOTICES.md).
