# Design

This monorepo has two packages. `packages/hxn-file` does the platform I/O.
`packages/hxn-assets` handles asset metadata and loads asset bytes. hxn-file
pins hxn 0.3.18 to generate its bindings, and its haxelib installs prebuilt
artifacts. hxn-assets is Haxe only. It uses the bindings of hxn-file through
`FileSource`.

## File ownership and persistence

`Storage` wraps a shared `StorageBackend`. Each operation copies its input
strings and bytes before it returns a future. After you close the `Storage`
facade, it accepts no more calls. Operations that already started keep the
shared state. Native blocking I/O runs through `hxn_future::spawn_blocking`,
with at most 16 operations for each backend.

Assets are read-only. Saves and preferences have separate directories under
the namespace of the application. Paths are relative. They contain no traversal
components and no components that the platform reserves. Each path is checked
before use. Native directories are cap-std capabilities, so resolving a symlink
cannot grant access outside the opened root.

To replace a save, the backend writes a temporary file in the same directory
and syncs it. Then it renames that file. On Unix, it then syncs the directory.
Preferences use a separate file for each key, and each key is hex encoded.

The default native data root is Application Support on Apple platforms,
LOCALAPPDATA on Windows, and XDG_DATA_HOME or HOME/.local/share on Linux. On
Apple platforms, bundled assets are read through NSBundle. On Android, they are
read through AAssetManager. The application host on Android must initialize
ndk-context. Explicit `dataRoot` is a parent directory, and hxn-file appends
the application ID to it.

Each read or write of a whole file is limited to 64 MiB. Each preference is a
string of up to 64 KiB, and its key has up to 96 UTF-8 bytes. Missing
preferences are not the same as stored empty strings. If a file is missing, the
future of its read is rejected. All backends check application IDs and portable
relative paths with the same rules.

## Browser transport

In the browser, each segment of a bundled path is URL encoded. The file is
then fetched relative to the base URL of the assets. Saves and preferences use
separate keys in the IndexedDB database `hxn-file:<application>`, under the
origin of the web page. Results settle only after the transaction completes.
The browser sets the policy for quota, private browsing and eviction. If the
browser cannot persist the data, the future is rejected.

Rust and the service in the web page coordinate through a permanent mailbox.
Each write from the guest is copied synchronously before it is acknowledged.
Results of asynchronous fetch and IndexedDB operations stay owned by the web
page until Rust asks for a synchronous copy of a known size. Each pending entry
keeps the store until the entry completes. The browser service allows at most
16 pending jobs and 128 MiB of buffered data. Each fetch times out after 30
seconds.

Ash uses its host-agent/watch protocol. Threaded Emscripten uses a page agent
and a private waiter for completions. Unthreaded Emscripten polls, and it does
not block the thread of the web page. The Haxe application receives the
results through the event loop of hxn. These backends need a web page in a
browser. Standalone WASI or Node is not a file backend.

## Asset declarations

To declare assets, put `@:build(hxn.assets.Assets.build())` on a class of
annotated static fields without initializers. Each asset field contains its
payload. Embedded JSON becomes a Haxe literal, and that literal is checked
against its declared anonymous structure or typedef. `Dynamic` accepts the
decoded JSON value. String fields contain text, and Bytes fields contain the
raw bytes of the payload. ImageData fields contain decoded RGBA8 pixels.

The fields are read-only bindings. The objects and byte buffers in them are
still mutable values that the application owns. The generated addresses are
kept separately, under `Class.addresses`. The generated `catalog()` returns a
fresh snapshot of the descriptors.

| Metadata | Meaning |
|---|---|
| `@:asset("path")` | Asset source key. The field name is its logical address. |
| `@:asset("address", "path")` | Explicit logical address and source key. |
| `@:contentAddressed` or `@:contentAddressed("sha256")` | Computes a content ID from the source bytes. It applies to a field or to a declaration class. |
| `@:dynamicAsset` | Loads the field at runtime through the generated asynchronous `load(loader)` method. |
| `@:assetFormat("json")` | Explicitly selects json, text, binary, png, xml or haxe decoding. |
| `@:assetDecode(MyCodec.decode)` | Application `Bytes -> T` decoder for a dynamic field. |
| `@:assetDependsOn(OtherField, ...)` | Dependencies on annotated fields in the same class. |
| `@:assetGroup("name")` | Group lookup metadata. |
| `@:assetLabels("label", ...)` | Label lookup metadata. |
| `@:assetMediaType("type/subtype")` | Media type metadata. |

Embedded source files resolve from `hxn_assets_dir` or from `assets/`.
Compilation rejects missing source files, nonportable or escaping paths,
duplicate addresses, malformed annotations, unknown dependencies and cycles.
If the compiler cannot infer or decode the data, the field needs a dynamic
declaration or an explicit payload type that is supported. Binary bytes and
decoded pixels become Haxe resources. JSON and text become literal values.

XML is checked at compilation, and its embedded text is parsed during the
initialization of the field. With `@:assetFormat("haxe")`, plain values that
Haxe serialized are decoded and emitted as literals. Class instances, and other
values that the compiler cannot express, need a runtime decoder from the
application.

PNG parsing uses HaxeFoundation format, with checked chunk lengths, bounded
decompression and checked palette indices. The decoder supports non-interlaced
PNG with 8-bit RGB or grayscale, and indexed PNG with 1, 2, 4 or 8 bits. Other
bit depths, interlaced PNG and other image encodings need a decoder from the
application. ImageData is unpremultiplied, tightly packed RGBA8, with the top
row first. It holds at most 64 MiB of decoded pixels. Creating a GPU texture is
an application operation, and it needs a graphics device.

### Dynamic fields

`@:dynamicAsset` permits source keys whose bytes are not available at
compilation. If no explicit format or decoder is selected, each field declared
`Dynamic` receives raw Bytes, and the application decodes them. Typed
anonymous structures, typedefs, arrays and scalars select JSON decoding.
String, Bytes, Xml and ImageData each select their own decoder.

Each expected JSON type generates runtime checks of required and optional
fields, nested structures, arrays, nullability and primitive values. Schemas
with class values or recursion need `@:assetDecode`, and Haxe checks the return
type of that decoder. The format annotation can override the inferred format.

The generated `load(loader):Future<Unit>` loads all dynamic fields in
declaration order. It decodes them into temporary values. After the whole load
succeeds, it publishes them together. Access to a field before the load
completes throws. If the load fails, it publishes no part of the group.

Each later load, and each `unload()`, supersedes older pending results. Source
operations that already started still finish. `unload()` releases the bindings
of the dynamic fields. Invalidation of the byte cache in the loader is
separate. If a source revision changes, use AssetLoader.unload or
AssetLoader.clear. Embedded fields stay available, independent of this
lifecycle.

### Catalog generation and staging

Content addressing is opt-in. It hashes the exact source bytes, independent of
the decoded Haxe value. If a dynamic field requests a content ID, it must
supply bytes that are known at compilation. Generated typed metadata carries
the descriptors into staging. Source files, including embedded binary
resources, are compiler dependencies, so each asset edit invalidates the cached
declaration modules.

Compiler staging copies the selected source files and writes the combined
catalog to `.hxn-assets.json`. Missing dynamic sources and remote URIs stay as
descriptors for the runtime provider. All included declaration classes share
the staged address namespace, and each address must be unique across those
classes. Staging checks the hashes against the copied bytes before it writes
the manifest. The catalog of each class contains its own entries.

Direct AssetCatalog construction and JSON imports are for provider and import
boundaries, and for low-level validation tests. Providers acquire no
dependency on a service.

## Remote values and streams

Dynamic `@:asset` declarations accept HTTP, HTTPS, WS and WSS URIs. URI metadata
never causes network access during compilation. Credentials in the user-info
part of a URI are rejected, and URI fragments are rejected too. HTTP and HTTPS
fields can resolve typed values. WS and WSS fields must be `AssetStream<T>`.

If the application supplies no framing decoder, HTTP stream fields are Bytes
chunks. Network chunks do not imply JSON or message boundaries. Local source
keys stay portable relative paths.

`RemoteSource` implements AssetSource and StreamingAssetSource. It has an
optional local fallback that it borrows, and that fallback can be a FileSource.
AssetLoader.openStream loads the byte dependencies first. Then it opens the
stream, and it does not cache the unbounded sequence of the stream. Streams
have no content digest for the whole stream. Runtime catalog snapshots can
still supply content IDs for bounded downloads, and the loader checks those
downloads before it decodes them.

`AssetStream<T>` wraps a pull driver. Each `next()` returns a future that
contains `done`, the nullable `value` and the WebSocket `text` flag. Null
values and empty messages are not the same as the end of the stream. Each
connection has only one pending reader, and this includes mapped views. Closing
any view closes the driver that the views share. Each explicit close rejects a
pending `next()`, and it finishes active `listen` consumers normally.

`listen` pulls after each synchronous handler returns. The function that
`listen` returns cancels consumption. If application work must finish before
the next pull, use explicit `next()` calls.

The generated load of an asset group opens the stream objects without waiting
for a first message. Stream errors arrive on reads. Failure, unload or reload
of the group closes the streams that it owns. This includes streams that
opened before a later field failed. The transport has no hidden reconnect.

hxn-file provides the native URI backend, together with platform I/O. It uses
ureq for HTTP and HTTPS, and tungstenite for WS and WSS. Certificate
verification goes through rustls. Browser operations reuse the mailbox that the
web page owns and the native Future queues. They do not keep transient guest
pointers.

The web page fetches HTTP bodies and owns the WebSockets. Streaming sockets
keep the event loop of the web page live, even without a pending read. Native
HTTP reads pull chunks. WebSocket reads keep complete message boundaries,
including fragmented protocol frames and empty messages.

RemoteOptions has these defaults: 30-second timeouts for connection and read,
a limit of 16 MiB for each snapshot or message, and 64 KiB HTTP chunks.
Configuration is bounded below 64 MiB for each result, at most 1 MiB for each
HTTP chunk, 32 headers and 16 subprotocols. Native code allows at most 64
connections, and one pending operation for each connection.

The browser shares the budgets of the file bridge, which are 16 jobs and 128
MiB of owned buffers. It allows at most 16 queued WebSocket messages. If a
message is too large, or the browser queue is full, the stream fails and
closes. The stream never grows a message cache without a bound. Cancellation
settles pending reads, and it closes or aborts the transport work. Returned
values that the application owns are outside the budget of the stream queue.

Applications supply headers and subprotocols at runtime. Browser fetch uses
CORS and omits credentials. Browser WebSockets use cookies that the browser
controls, and they can use subprotocols or signed URIs. Browser WebSockets
cannot set arbitrary request headers.

On native targets, caCertificates explicitly replaces the default trust roots
with PEM roots that the application supplies, for private or self-hosted
services. In the browser, trust stays browser policy. The SDK has no production
bypass for certificate verification. Mobile application hosts supply the
network permissions of their platform, and they decide the policy for suspend
and reconnect. Embedded assets need no live network and no transport
initialization.

## Catalogs and loading

`AssetCatalog` owns defensive copies of the descriptors. Each address is
unique, and the catalog rejects unknown dependencies and cycles. It supports
lookups by address, group and label, and it supports dependency order. JSON
catalogs use schema version 1. Content IDs are optional. Each one is `sha256:`
followed by a lowercase hexadecimal digest.

Applications use `AssetLoader` on the Haxe event thread. It loads the
dependencies before the requested payload. It deduplicates pending reads and
cache entries by content ID. If an entry has no content ID, the loader uses its
address instead. The loader checks content IDs before it caches bytes, and it
returns copies of the cached bytes.

The defaults are 64 MiB of cached bytes and 16 pending source reads. The cache
evicts the least recently used entries. Generations for each key, and a global
clear epoch, keep stale completions from repopulating invalidated entries.
Callers that already hold a future still receive the result of that operation.

`AssetSource` provides byte reads. `CatalogSource` provides catalogs.
`FileSource` borrows a Storage. `StaticCatalog` returns an existing catalog.
Providers do not imply authentication or a dependency on a service.

## Compiler and CLI integration

The init macro of hxn-file copies the selected assets and the browser module
next to the compiler output. hxn-assets installs its catalog and staging macro
and marks staging as managed, so the lower-level macro does not also copy the
assets.

To import a directory without declarations, hxn-assets uses a source walker.
The walker rejects escaping symlinks, cycles and case-insensitive name
collisions. Staging copies the selected entries and writes `.hxn-assets.json`.
It does not remove unrelated or old files in the destination. CLI staging
requires an output directory outside the source tree.

The hxn-assets haxelib declares the `assets` namespace in `hxn.cli` metadata.
Its Haxe tool accepts version 1 of the command request, and it implements
`catalog` and `stage`. Consumers run the tool through hxn, from an installed
haxelib. Test hosts and fixtures are separate from this public tool.
