package hxn.assets.cli;

import hxn.cli.Cli;

/** The hxn command's extension for hxn-assets: `hxn assets catalog` and `hxn assets stage`. **/
class Tool {
	static function main()
		hxn.cli.Plugin.main(new Cli("hxn assets", "Catalogs and stages the assets of a program.", [new CatalogCommand(), new StageCommand()]));
}
