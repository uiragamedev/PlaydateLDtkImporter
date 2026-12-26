-- Tests LDtk.lua with a fake Playdate API. Run from the project root: lua tests/ldtk_test.lua

local json_files = {} -- fake .ldtk files, by path
local written = {} -- files saved by the export, by path

-- the exported lua files are written to the save folder, then copied next to the .ldtk file
local function exported_source( path )
	local name = path:match("(LDtk_lua_levels/.+)%.pdz$")
	return name and written[ name..".lua" ]
end

local fake_playdate = {
	file = {
		kFileWrite = 1,
		mkdir = function() end,
		exists = function( path ) return exported_source( path )~=nil end,
		run = function( path ) return assert( load( exported_source( path ) ) )() end,
		open = function( path )
			written[ path ] = ""
			return {
				write = function( _, text ) written[ path ] = written[ path ]..text end,
				close = function() end,
			}
		end,
	},
	graphics = {
		imagetable = { new = function( path ) return { path = path } end },
		tilemap = { new = function()
			return {
				setImageTable = function() end,
				setTiles = function( self, tiles ) self.tiles = tiles end,
			}
		end },
	},
}
local fake_json = { decodeFile = function( path ) return json_files[ path ] end }

local LDtk -- reloaded for each test

-- LDtk.lua gets its own globals, so the fakes stay out of the real ones
local function load_library()
	local env = setmetatable( { playdate = fake_playdate, json = fake_json, print = function() end }, { __index = _G } )
	assert( loadfile( "LDtk.lua", "t", env ) )()
	return env.LDtk
end

local function new_layer( name, tile, flip )
	return {
		__identifier = name, __gridSize = 8, __cWid = 1, __cHei = 1,
		__pxTotalOffsetX = 0, __pxTotalOffsetY = 0,
		__tilesetRelPath = "tiles-table-8-8.png", __tilesetDefUid = 1,
		gridTiles = { { px = {0,0}, src = {0,0}, f = flip or 0, t = tile } },
		autoLayerTiles = {}, entityInstances = {},
	}
end

local function new_level( text, layers, external_path )
	return {
		iid = "iid-A", identifier = "A", worldX = 0, worldY = 0, pxWid = 8, pxHei = 8,
		__neighbours = {}, layerInstances = layers or {}, externalRelPath = external_path,
		fieldInstances = { { __identifier = "Text", __value = text } },
	}
end

local function new_world( level )
	return {
		externalLevels = level.externalRelPath~=nil,
		levels = { level },
		defs = { tilesets = { {
			uid = 1, relPath = "tiles-table-8-8.png", pxWid = 8, pxHei = 8,
			tileGridSize = 8, __cWid = 1, __cHei = 1, enumTags = {},
		} } },
	}
end

-- a world that saves its level in a separate file
local function add_external_world( folder, text )
	json_files[ folder.."/world.ldtk" ] = new_world( new_level( text, {}, "A.ldtkl" ) )
	json_files[ folder.."/A.ldtkl" ] = new_level( text )
end

local failed = 0
local function test( name, run )
	json_files, written = {}, {}
	LDtk = load_library()

	local ok, message = pcall( run )
	print( ok and "ok  " or "FAIL", name, ok and "" or message )
	if not ok then failed = failed + 1 end
end

test( "special characters survive an export", function()
	local text = 'say "hi"\nC:\\dir'
	local level = new_level( text )
	level.fieldInstances[2] = { __identifier = "Dict", __value = { [text] = true } }
	json_files["levels/world.ldtk"] = new_world( level )
	LDtk.load( "levels/world.ldtk" )
	LDtk.export_to_lua_files()
	LDtk.load( "levels/world.ldtk", true )
	assert( LDtk.get_custom_data( "A", "Text" )==text )
	assert( LDtk.get_custom_data( "A", "Dict" )[text] )
end )

test( "loading a second world replaces the first", function()
	add_external_world( "one", "first" )
	add_external_world( "two", "second" )
	LDtk.load( "one/world.ldtk" )
	LDtk.load_level( "A" )
	LDtk.load( "two/world.ldtk" )
	LDtk.load_level( "A" )
	assert( LDtk.get_custom_data( "A", "Text" )=="second" )
end )

test( "the default layer is the top one", function()
	-- many layers, so that a random pick is very unlikely to pass
	local layers = {}
	for i = 1, 50 do layers[i] = new_layer( "Layer"..i, i ) end
	json_files["levels/world.ldtk"] = new_world( new_level( "", layers ) )
	LDtk.load( "levels/world.ldtk" )
	assert( LDtk.create_tilemap( "A" ).tiles[1]==2 ) -- LDtk lists the top layer first, tile ids start at 0
end )

test( "flipped tileset paths", function()
	for folder, expected in pairs{ [""] = "flipped-tiles-table-8-8.png", ["levels/"] = "levels/flipped-tiles-table-8-8.png" } do
		json_files[ folder.."world.ldtk" ] = new_world( new_level( "", { new_layer( "Tiles", 0, 1 ) } ) )
		LDtk.load( folder.."world.ldtk" )
		assert( LDtk.get_layers( "A" ).Tiles.tileset_image.path==expected )
	end
end )

test( "a world file name can contain dots", function()
	json_files["levels/world.v2.ldtk"] = new_world( new_level( "", { new_layer( "Tiles", 0 ) } ) )
	LDtk.load( "levels/world.v2.ldtk" )
	assert( LDtk.get_layers( "A" ).Tiles.tileset_file=="levels/tiles-table-8-8.png" )
	LDtk.export_to_lua_files()
	assert( written["LDtk_lua_levels/world.v2.lua"] )
end )

test( "exporting keeps loaded levels", function()
	add_external_world( "levels", "text" )
	LDtk.load( "levels/world.ldtk" )
	LDtk.load_level( "A" )
	LDtk.export_to_lua_files()
	assert( LDtk.get_layers( "A" ) )
end )

if failed>0 then error( failed.." test(s) failed", 0 ) end
