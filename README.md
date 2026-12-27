# PlaydateLDtkImporter

[![Lua Version](https://img.shields.io/badge/Lua-5.4-yellowgreen)](https://lua.org) [![Toybox Compatible](https://img.shields.io/badge/toybox.py-compatible-brightgreen)](https://toyboxpy.io) [![Latest Version](https://img.shields.io/github/v/tag/NicMagnier/PlaydateLDtkImporter)](https://github.com/NicMagnier/PlaydateLDtkImporter/tags)

 Load tilemaps created with LDtk in playdate games

## How to use LDtk levels on Playdate

#### Using toybox.py

You can add it to your **Playdate** project by installing [**toybox.py**](https://toyboxpy.io), going to your project folder in a Terminal window and typing:

```console
toybox add LDtkImporter
toybox update
```

Then, if your code is in the `source` folder, just import the following:

```lua
import '../toyboxes/toyboxes.lua'
```

#### Manually

You first need to copy the file `LDtk.lua` in your playdate project and to import it

```lua
import 'LDtk'
```

Next you need to load your main .ldtk file, typically during the game loading
```lua
LDtk.load( "MyWorld.ldtk" )
```

If your LDtk world is saved in multiple files (in this case you see a .ldtkl file for each level in your structure) you need to manually load the levels.
```lua
LDtk.load_level( "TheFirstLevel" )
```

And you can also release the level and the assets used by it.
```lua
LDtk.release_level( "TheFirstLevel" )
```

It is usually better to load a new level before releasing the previous one because if they share the same asset, these assets will not need to be loaded.


### Using a level

#### Tilemap
When you want to finally use a level in your game, you need to create the playdate tilemap object
```lua
LDtk.create_tilemap( "TheFirstLevel" ) 
```
If the level has several tile layers, this uses the top one. To use another layer, pass its name as the second argument.

#### Flipped tiles
Tilesets must be named like a Playdate image table: `mytileset-table-8-8.png`.

If your level uses flipped tiles, you also need a second image next to it, named `flipped-mytileset-table-8-8.png`. It is twice as wide and twice as high: the right half is the tileset flipped horizontally, and the bottom half is flipped vertically. See `levels/tilesets/` for an example.

#### Collisions
You can also query the tiles using enum values you have setup in your LDtk world using `LDtk.get_tileIDs()` but to generate collision the Playdate SDK requires the tiles that should be empty, so `LDtk.get_empty_tileIDs()` should be used instead.
```lua
local tilemap = LDtk.create_tilemap( "TheFirstLevel", "gameplay_layer" ) 
playdate.graphics.sprite.addWallSprites( tilemap, LDtk.get_empty_tileIDs( "TheFirstLevel", "Solid", "gameplay_layer") )
```

#### Entities
`LDtk.get_entities()` will give you all the entities setup in a level including all their custom fields.

```lua
for index, entity in ipairs( LDtk.get_entities( "TheFirstLevel" ) ) do
	if entity.name=="Player" then
		Player.sprite:add()
		Player.init( entity )
	end
end
```

### Fast loading
Parsing the .ldtk file can be slow on the device. To speed it up, export your levels as lua files and load those instead:

1. In the simulator, load your world and export it. The files are saved in `LDtk_lua_levels`, in the save folder of your game (`PlaydateSDK/Disk/Data`).
```lua
LDtk.load( "MyWorld.ldtk" )
LDtk.export_to_lua_files()
```
2. Copy the `LDtk_lua_levels` folder next to your .ldtk file in your project.
3. On the device, pass `true` to load the exported files. If they are missing, the .ldtk file is loaded instead.
```lua
LDtk.load( "MyWorld.ldtk", true )
```

Export and copy the files again each time you change your levels. See `main.lua` for a full example.

### Contributing
Run the tests from the project root before sending a change:
```console
lua tests/ldtk_test.lua
```

### License
MIT, see [LICENSE.txt](LICENSE.txt).

### Changelog

#### version 1.08
- `create_tilemap()` uses the top tile layer when no layer name is given (it was random before, so your game may look different)
- Loading a second world no longer mixes its levels with the first
- Fix exported lua levels when text contains quotes, line breaks or backslashes
- Exporting no longer unloads levels that were already loaded
- Support dots in .ldtk file names
- Fix flipped tilesets in the project root

#### version 1.07
- Fix bug introduced in 1.06 where tileset would not load + code cleanup (Thank SquidGoDev)

#### version 1.06
- add property world_position to entities (LDtk version 1.5.0)
- add new neighbours option (back, front, northwest, northeast, southwest, southeast) (Thx jojomo96)

#### version 1.05
- Improve error reporting
- Added MIT License to the project
- Add new function to get the level name from IID (Thx GammaGames)
- Fix path bug when exporting level (Thx zukas3)
- Fix loading of custom data (Thx GammaGames)

#### version 1.04
- Fix issue with fast loading that was not using the correct path
- Add error message when the level lua file is not found when using fast loading

#### version 1.03
- Fix crash when the LDtk internal icons are used in a level

#### version 1.02
- Make it possible to have the ldtk file at the root of the project

#### version 1.01
- Make it possible to use tileset that are in any folder of the project, not just under the ldtk file
- Added function to generate image from a tileset rect