Player = {}

function Player.create()
	Player.sprite = playdate.graphics.sprite.new( playdate.graphics.image.new( "images/player") )
	Player.sprite:setCollideRect( 0,0, Player.sprite:getSize() )
end

function Player.init( ldtk_entity )
	Player.sprite:setZIndex( ldtk_entity.zIndex )
	Player.sprite:moveTo( ldtk_entity.position.x, ldtk_entity.position.y)
	Player.sprite:setCenter( ldtk_entity.center.x, ldtk_entity.center.y )

	Player.isGrounded = false
	Player.justLanded = false
	Player.bangCeiling = false
	Player.groundedLast = 0
	Player.lastJumpPress = Live.jump_buffer
	Player.jumpPressDuration = 0

	Player.velocity = playdate.geometry.vector2D.new(0,0)

	Player.sprite:setImageFlip( playdate.graphics.kImageUnflipped )
end

function Player.update()
	local dt = 1 / playdate.display.getRefreshRate()

	-- Friction
	if Player.isGrounded then
		if not playdate.buttonIsPressed( playdate.kButtonLeft | playdate.kButtonRight ) then
			Player.velocity.dx = Approach(Player.velocity.dx, 0, Live.player_ground_friction)
		end
		Player.velocity.dy = 0
	else
		if not playdate.buttonIsPressed( playdate.kButtonLeft | playdate.kButtonRight ) then
			Player.velocity.dx = Approach(Player.velocity.dx, 0, Live.player_air_friction)
		end

		if Player.bangCeiling then
			Player.velocity.dy = 0
		end
	end

	-- move left/right
	if playdate.buttonIsPressed( playdate.kButtonLeft ) then
		Player.velocity.dx = Approach(Player.velocity.dx, -Live.player_speed, Live.player_acc)
		Player.sprite:setImageFlip(playdate.graphics.kImageFlippedX)
	end
	if playdate.buttonIsPressed( playdate.kButtonRight ) then
		Player.velocity.dx = Approach(Player.velocity.dx, Live.player_speed, Live.player_acc)
		Player.sprite:setImageFlip(playdate.graphics.kImageUnflipped)
	end

	-- Jump
	Player.groundedLast = Player.groundedLast + dt
	if Player.isGrounded then
		Player.groundedLast = 0
	end

	Player.lastJumpPress = Player.lastJumpPress + dt
	if playdate.buttonJustPressed( playdate.kButtonA ) then
		Player.lastJumpPress = 0
	end

	if Player.jumpPressDuration>0 then
		if playdate.buttonIsPressed( playdate.kButtonA ) then
			Player.velocity.dy = Live.jump_velocity
			Player.jumpPressDuration = Player.jumpPressDuration - dt
		else
			Player.jumpPressDuration = 0
		end
	end

	if Player.lastJumpPress < Live.jump_buffer and Player.groundedLast < Live.jump_grace then
		Player.velocity.dy = Live.jump_velocity
		Player.isGrounded = false

		Player.lastJumpPress = Live.jump_buffer
		Player.groundedLast = Live.jump_grace
		Player.jumpPressDuration = Live.jump_long_press
	end

	-- Gravity	
	if Player.velocity.dy >= 0 then
		Player.velocity.dy = math.min( Player.velocity.dy + Live.gravity_down * dt, Live.player_max_gravity)
	else
		Player.velocity.dy = Player.velocity.dy + Live.gravity_up * dt
	end

	local goalX = Player.sprite.x + Player.velocity.dx
	local goalY = Player.sprite.y + Player.velocity.dy

	local _, my = Player.sprite:moveWithCollisions( Player.sprite.x, goalY)
	Player.sprite:moveWithCollisions( goalX, Player.sprite.y)

	local isGrounded = my~=goalY and Player.velocity.dy>0
	Player.justLanded = isGrounded and not Player.isGrounded
	Player.isGrounded = isGrounded
	Player.bangCeiling = my~=goalY and Player.velocity.dy<0

	-- check exit
	local left = Player.sprite.x
	local right = Player.sprite.x + Player.sprite.width
	if left < 0 then
		Game.goto_level( LDtk.get_neighbours( Game.level_name, "west" )[1], "West")
	end
	if right > 400  then
		Game.goto_level( LDtk.get_neighbours( Game.level_name, "east" )[1], "East")
	end
end