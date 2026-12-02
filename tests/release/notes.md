0.3.3: hxn-file is built with hxn 0.3.18. hxn-file and hxn-assets depend on hxn, hxn-file and format with no version, so haxelib takes a dev link or the installed version of each.

0.3.2: hxn-file is built with hxn 0.3.17. Its release libraries for macOS and iOS link into a program that needs Rust compiler builtins, such as a CPPIA host with hxn-graphdb.

0.3.1: hxn-file is built with hxn 0.3.14, so it links into one program with other hxn libraries that are built for release, such as hxn-window and hxn-graphdb. Its wasm libraries are built without link-time optimization.

0.3.0: The knowledge graph moved to its own library, [hxn-graphdb](https://github.com/hx-n/hxn-graphdb). hxn-assets is Haxe only, with no native library. `hxn assets build` is gone, because it only chose the graph engine. A typed dynamic payload decodes an abstract marked `@:assetValue` as its underlying type, as hxn-graphdb's `KnowledgeRef` is marked. hxn-file reads the assets of an APK that hxn builds, and takes the VM and the activity from the hxn-window host. Both packages use hxn 0.3.13, whose release libraries hold only the code that they use.

0.2.2: Both haxelibs carry bindings for x86_64-linux-android, which Android emulators on x86_64 machines run.

0.2.1: `hxn.assets.Assets.process(fields)` lets another build macro change the fields of a declaration class first and then run hxn-assets' generation on them.

Install `hxn-assets` for typed assets, catalogs, asynchronous loading and remote streams. It installs hxn-file, which holds prebuilt bindings, so Haxe programs need no Rust toolchain. `hxn assets catalog` and `hxn assets stage` catalog and stage a directory of assets. Both packages keep their own skills and dependency notices, and use core `hxn.Log`.
