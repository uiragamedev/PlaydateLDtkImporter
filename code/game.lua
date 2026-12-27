Game = {}

function Game.init( level_name )
	Game.goto_level( level_name )
end

function Game.goto_level( level_name, direction )
	if not level_name then return end

	local previous_level = Game.level_name

	Game.level_name = level_name
	LDtk.load_level( level_name )

	-- we release the previous level after loading the new one so that it doesn't unload the tileset if we reuse it
	LDtk.release_level( previous_level )
	playdate.graphics.sprite.removeAll()

	for layer_name, layer in pairs(assert(LDtk.get_layers(level_name))) do
		if not layer.tiles then
			goto continue
		end

		local tilemap = assert(LDtk.create_tilemap(level_name, layer_name))

		local layerSprite = playdate.graphics.sprite.new()
		layerSprite:setTilemap(tilemap)
		layerSprite:moveTo(0, 0)
		layerSprite:setCenter(0, 0)
		layerSprite:setZIndex(layer.zIndex)
		layerSprite:add()

		local emptyTiles = LDtk.get_empty_tileIDs(level_name, "Solid", layer_name)

		if emptyTiles then
			playdate.graphics.sprite.addWallSprites(tilemap, emptyTiles)
		end

		::continue::
	end

	for index, entity in ipairs( assert( LDtk.get_entities( level_name ) ) ) do
		if entity.name=="Player" then
			if entity.fields.EntranceDirection == direction then
				Player.sprite:add()
				Player.init( entity )
			end
		else
			local entity_image = LDtk.generate_image_from_entity(entity)
			if entity_image then
				local new_deco_sprite = playdate.graphics.sprite.new( entity_image )
				new_deco_sprite:moveTo( entity.position.x, entity.position.y )
				new_deco_sprite:setCenter(0,0)
				new_deco_sprite:add()
			end
		end
	end

	
	playdate.graphics.sprite.setAlwaysRedraw(true)
end

function Game.shutdown()
	local sprites = playdate.graphics.sprite.getAllSprites()
	for sprite_index, sprite in pairs(sprites) do
		if sprite~=Player.sprite then
			sprite:remove()
		end
	end

	LDtk.release_level( Game.level_name )
end


function Game.update()
	Player.update()
	playdate.graphics.sprite.update()
end

function Game.drawBackground(x,y,w,h)
	-- Game.tilemap:draw(0,0, playdate.geometry.rect.new(x,y,w,h))
	Game.tilemap:draw(0,0)
end

