# hxn-assets

```text
haxelib install hxn-assets 0.3.2
```

Declare assets in Haxe metadata and read them as their actual data types.
JSON can be `Dynamic` or a typed structure, text is `String`, binary is `Bytes`,
and PNG images are portable `ImageData` pixels.

```haxe
typedef LevelData = {name:String, lives:Int};

@:build(hxn.assets.Assets.build())
class GameAssets {
    @:asset("levels/start.json")
    @:contentAddressed
    public static var Start:LevelData;

    @:asset("live/level.json")
    @:dynamicAsset
    public static var Live:LevelData;

    @:asset("wss://assets.example/world")
    @:dynamicAsset
    public static var Events:hxn.assets.AssetStream<{entity:String, x:Float, y:Float}>;
}

trace(GameAssets.Start.name); // decoded data embedded at compilation
```

Mark runtime data with `@:dynamicAsset`. `GameAssets.load(loader)` loads and
decodes those fields through an `AssetLoader`, and returns a future. Read the
fields after the future completes. A declared payload type selects the decoder and validates the value.
An untyped dynamic field receives raw bytes for application decoding.
`@:assetDecode(MyCodec.decode)` supplies a custom `Bytes -> T` decoder.

RemoteSource supports HTTP(S) values and byte-chunk streams, and WS(S) message
streams. `AssetStream<T>.next()` returns a future of `{done, value, text}`.
`listen` reads messages, and `close` cancels the connection. If a catalog has
local and remote keys, use a `RemoteSource` with a borrowed FileSource as its
fallback. The payload type of the stream selects the decoder of each message.

The macro generates the catalog and optional SHA-256 IDs. Provider-based loading
uses `GameAssets.catalog()` and `GameAssets.addresses.Start`. `FileSource` borrows
an hxn-file Storage, and custom sources return `hxn.Future<Bytes>`.

Another build macro can extend the declarations: it changes the fields of
`Context.getBuildFields()`, then returns `hxn.assets.Assets.process(fields)`,
which does what `build()` does with those fields.

The installed haxelib also supplies whole-directory imports:

```text
hxn assets catalog --source assets --out catalog.json --content-addressed
hxn assets stage --source assets --out build/assets --content-addressed
```

Read the [design](https://github.com/hx-n/hxn-assets/blob/main/docs/design.md#asset-declarations)
for types, metadata and lifecycle. The
[conventions](https://github.com/hx-n/hxn-assets/blob/main/docs/conventions.md)
cover the rules for changes.
The [codec notices](https://github.com/hx-n/hxn-assets/blob/main/packages/hxn-assets/third-party/NOTICES.md)
cover the PNG decoder.

A typed payload can hold an abstract marked `@:assetValue`, which decodes from
JSON as its underlying type. [hxn-graphdb](https://github.com/hx-n/hxn-graphdb)
marks its `KnowledgeRef` that way, so its annotated typedefs can be asset types.

## Logging

Diagnostics use core `hxn.Log` with target `hxn.assets`. The application owns
`Log.level` and `Log.sink`. Frame loops drain native records at
`hxn.Loop.sync()`, and idle background work uses `Log.flush()`.
