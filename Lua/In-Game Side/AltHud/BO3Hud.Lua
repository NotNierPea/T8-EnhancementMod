--[[
      .\hksc.exe '.\Scripts\BO3Hud.Lua' -o 'c:\Program Files (x86)\Call of Duty Black Ops 4\project-bo4\mods\EnhancementModT8\Lua\BO3Hud.luac'
]]

------------------------

if CoD.isFrontend or CoD.isMultiplayer or CoD.isWarzone then
	return
end

CoD.InitEnhLuaFile()

------------------------

-- BO3's zombies HUD (The Giant's and the other aether maps'), the alternative HUD's BO3 style
-- Positions and keyframes are BO3's own (1280x720): K takes them to BO4's 1920x1080, with the size setting
-- Images and fonts: enh_ff/tools/build_bo3_hud.py

local K = 1.5
local SIZE = 1
local ADD = @"ui_add"
local BOUNCE = Enum[@"luitween"][@"luitween_bounce"]
local GLOW = @"uie_t7_core_hud_mapwidget_panelglow"
-- how strong the light over the numbers is (BO3's 0.23, in linear light)
local OVERLAY = 0.13
-- how dark the shade behind the ammo is: BO3's multiply (in linear light) darkens ~10%; BO4's took 25% off bright floors, a dark box
local SHADE = 0.1
local LIGHTNING = @"uie_t7_zm_derriese_hud_notification_anim"
local NUMBER_FONT = "enh_bo3_trippin"

-- 0 stock, 1 the mod's own, 2 BO3's, 3 BO2's (T6Hud.Lua), 4 Infinite Warfare's (IW7Hud.Lua)
CoD.EnhHudStyle = function ()
	if Engine[@"getdvarint"]( "shield_enh_AltHud" ) ~= 1 then
		return 0
	end
	local style = Engine[@"getdvarint"]( "shield_enh_AltHud_Style" )
	if style == 1 or style == 2 or style == 3 then
		return style + 1
	end
	return 1
end

local function ReadSize()
	local percent = Engine[@"getdvarint"]( "shield_enh_AltHud_Size" )
	if percent == nil or percent < 50 or percent > 120 then
		percent = 100
	end
	SIZE = percent / 100
	K = 1.5 * SIZE
end

------------------------ helpers

local function Value( model )
	if model == nil then
		return nil
	end
	return ( model:get() )
end

local function Number( model )
	local value = Value( model )
	return value ~= nil and tonumber( value ) or nil
end

-- BO3's words need its Latin fonts
local function WordFont()
	if CoD.BaseUtility.IsCurrentLanguageAsian() or IsCurrentLanguageTextEqualTo( "arabic" ) or IsCurrentLanguageTextEqualTo( "russian" ) then
		return "notosans_bold"
	end
	return "enh_bo3_refrigerator"
end

local function TitleFont()
	local font = WordFont()
	return font == "notosans_bold" and font or NUMBER_FONT
end

-- a BO3 light's tint: its UI blends in linear light, BO4's doesn't (the same numbers come out darker and bluer)
local function Tint( element, red, green, blue )
	element:setRGB( red ^ 0.4545, green ^ 0.4545, blue ^ 0.4545 )
end

local function Place( element, left, right, top, bottom )
	element:setLeftRight( 0, 0, left * K, right * K )
	element:setTopBottom( 0, 0, top * K, bottom * K )
end

local function Group( parent, left, right, top, bottom )
	local element = LUI.UIElement.new( 0, 0, left * K, right * K, 0, 0, top * K, bottom * K )
	parent:addElement( element )
	return element
end

local function Image( parent, image, left, right, top, bottom, material )
	local element = LUI.UIImage.new( 0, 0, left * K, right * K, 0, 0, top * K, bottom * K )
	if image then
		element:setImage( RegisterImage( image ) )
	end
	if material then
		element:setMaterial( LUI.UIImage.GetCachedMaterial( material ) )
	end
	parent:addElement( element )
	return element
end

local function Text( parent, font, align, left, right, top, bottom )
	local element = LUI.UIText.new( 0, 0, left * K, right * K, 0, 0, top * K, bottom * K )
	element:setTTF( font )
	element:setAlignment( Enum[@"luialignment"][align] )
	element:setText( "" )
	parent:addElement( element )
	return element
end

local function Lightning( parent, left, right, top, bottom )
	local element = Image( parent, LIGHTNING, left, right, top, bottom, @"uie_flipbook" )
	element:setShaderVector( 0, 28, 0, 0, 0 )
	element:setShaderVector( 1, 30, 0, 0, 0 )
	element:setAlpha( 0 )
	return element
end

-- keyframes: the first is the start, the others { milliseconds, what it moves to, tween }; done: called at the end
local function Play( element, frames, loop, done )
	local run = ( element.bo3Run or 0 ) + 1
	local index = 1
	element.bo3Run = run

	local function Start()
		element:registerEventHandler( "transition_complete_keyframe", nil )
		element:completeAnimation()
		if frames[1] then
			frames[1]( element )
		end
	end

	local function Step()
		if element.bo3Run ~= run then
			return
		end

		index = index + 1
		if index > #frames then
			if not loop then
				element:registerEventHandler( "transition_complete_keyframe", nil )
				if done then
					done( element )
				end
				return
			end
			index = 2
			Start()
		end

		local frame = frames[index]
		if frame[3] then
			element:beginAnimation( frame[1], frame[3] )
		else
			element:beginAnimation( frame[1] )
		end
		if frame[2] then
			frame[2]( element )
		end
		element:registerEventHandler( "transition_complete_keyframe", Step )
	end

	Start()
	Step()
end

local function Stop( element )
	element.bo3Run = ( element.bo3Run or 0 ) + 1
	element:registerEventHandler( "transition_complete_keyframe", nil )
	element:completeAnimation()
end

local function Alpha( alpha )
	return function ( element )
		element:setAlpha( alpha )
	end
end

-- a stock piece gone for good: its own clips can't show it again
local function Hide( element )
	if element == nil then
		return
	end
	element:completeAnimation()
	element:setAlpha( 0 )
	element.setAlpha = function () end
end

-- a stock piece kept where it is put (its own setters kept in enhPinned, to move it again)
local function Pin( element )
	if element == nil or element.enhPinned then
		return
	end
	element.enhPinned = { element.setLeftRight, element.setTopBottom }
	element.setLeftRight = function () end
	element.setTopBottom = function () end
end

------------------------ when it shows

local HIDING_BITS = {
	@"bit_hud_hardcore",
	@"bit_game_ended",
	@"bit_demo_camera_mode_moviecam",
	@"bit_demo_all_game_hud_hidden",
	@"bit_in_killcam",
	@"bit_is_flash_banged",
	@"bit_ui_active",
	@"bit_is_scoped",
	@"bit_in_vehicle",
	@"bit_in_guided_missile",
	@"bit_scoreboard_open",
	@"bit_in_remote_killstreak_static",
	@"bit_emp_active",
	@"bit_play_of_the_match"
}
local SHOWING_BITS = {
	@"bit_hud_visible",
	@"bit_weapon_hud_visible"
}

local function HudVisible( controller )
	if not CoD.ModelUtility.IsModelValueTrue( controller, "hudItems.playerSpawned" ) then
		return false
	end
	for index = 1, #HIDING_BITS do
		if Engine[@"isvisibilitybitset"]( controller, Enum[@"uivisibilitybit"][HIDING_BITS[index]] ) then
			return false
		end
	end
	for index = 1, #SHOWING_BITS do
		if not Engine[@"isvisibilitybitset"]( controller, Enum[@"uivisibilitybit"][SHOWING_BITS[index]] ) then
			return false
		end
	end
	return true
end

local function WatchVisibility( self, controller, update )
	local models = Engine[@"getmodelforcontroller"]( controller )
	local function Watch( name )
		local model = models[name]
		if model then
			self:subscribeToModel( model, update, false )
		end
	end

	Watch( "hudItems.playerSpawned" )
	for index = 1, #HIDING_BITS do
		Watch( "UIVisibilityBit." .. Enum[@"uivisibilitybit"][HIDING_BITS[index]] )
	end
	for index = 1, #SHOWING_BITS do
		Watch( "UIVisibilityBit." .. Enum[@"uivisibilitybit"][SHOWING_BITS[index]] )
	end
end

-- (MorePlayersHud.Lua's)
CoD.EnhHudVisible = HudVisible
CoD.EnhWatchHudVisible = WatchVisibility

-- (the other styles': T6Hud.Lua, IW7Hud.Lua)
CoD.EnhHudKit = {
	Value = Value,
	Number = Number,
	Tint = Tint,
	Play = Play,
	Stop = Stop,
	Hide = Hide,
	Pin = Pin
}

------------------------ ammo

-- the glow that climbs the tube: how far up it is (720p) and how bright
local GLOW_CLIMB = {
	{ 200, -2.2, 0.13 }, { 70, -2.97, 0.28 }, { 60, -3.63, 0.22 }, { 79, -4.51, 0.37 }, { 60, -5.17, 0.31 },
	{ 70, -5.94, 0.46 }, { 60, -6.6, 0.4 }, { 60, -7.26, 0.54 }, { 60, -7.92, 0.48 }, { 59, -8.58, 0.62 },
	{ 60, -9.24, 0.56 }, { 60, -9.9, 0.8 }, { 50, -10.45, 0.63 }, { 89, -11.44, 0.2 }, { 90, -12.43, 0.75 },
	{ 90, -13.42, 1 }, { 49, -13.97, 0.4 }, { 39, -14.41, 0.87 }, { 50, -14.96, 0.1 }, { 49, -15.51, 0.4 },
	{ 50, -16.06, 0.4 }, { 39, -16.5, 1 }, { 49, -17.05, 0.6 }, { 50, -17.6, 0.93 }, { 39, -18.04, 0.7 },
	{ 39, -18.48, 0.88 }, { 50, -19.03, 0.6 }, { 49, -19.58, 0.81 }, { 50, -20.13, 0.4 }, { 39, -20.57, 0.75 },
	{ 49, -21.12, 0.5 }, { 50, -21.67, 0.69 }, { 89, -22.66, 0.63 }, { 49, -23.21, 0.2 }, { 50, -23.76, 0.56 },
	{ 89, -24.75, 0.5 }, { 39, -25.19, 0.8 }, { 49, -25.74, 0.44 }, { 50, -26.29, 1 }, { 49, -26.84, 0.37 },
	{ 89, -27.83, 0.31 }, { 49, -28.38, 0.1 }, { 39, -28.82, 0.25 }, { 100, -29.92, 0.18 }, { 99, -31.02, 0.12 },
	{ 90, -32.01, 0.06 }, { 89, -33, 0 }, { 1000, -33, 0 }
}

local function ClimbFrames()
	local frames = {
		function ( element )
			element:setTopBottom( 0, 0, 0, 60 * K )
			element:setAlpha( 0 )
		end
	}
	for index = 1, #GLOW_CLIMB do
		local key = GLOW_CLIMB[index]
		frames[index + 1] = {
			key[1],
			function ( element )
				element:setTopBottom( 0, 0, key[2] * K, ( key[2] + 60 ) * K )
				element:setAlpha( key[3] )
			end
		}
	end
	return frames
end

local LOW_AMMO = {
	function ( element ) element:setRGB( 1, 0.99, 0.93 ) end,
	{ 39, function ( element ) element:setRGB( 1, 0.49, 0.49 ) end },
	{ 460 },
	{ 250, function ( element ) element:setRGB( 1, 0.99, 0.93 ) end },
	{ 250 }
}

-- the digits: their text with BO3's colour fringes (its uie_aberration), and the glows behind
local function NewClip( parent, left )
	local clip = Group( parent, left, left + 108, 0, 48 )

	clip.GlowTop = Image( clip, GLOW, 25.8, 108, -18.38, 64.38 )
	clip.GlowTop:setZRot( -4 )
	clip.Glow = Image( clip, GLOW, 44.01, 87.79, 1, 45.25, ADD )
	clip.Glow:setZRot( -4 )

	clip.FringeLeft = Text( clip, NUMBER_FONT, @"lui_alignment_center", -0.9, 107.1, -9, 55 )
	clip.FringeLeft:setRGB( 1, 0.25, 0.55 )
	clip.FringeLeft:setAlpha( 0.45 )
	clip.FringeRight = Text( clip, NUMBER_FONT, @"lui_alignment_center", 0.9, 108.9, -9, 55 )
	clip.FringeRight:setRGB( 0.1, 0.75, 1 )
	clip.FringeRight:setAlpha( 0.55 )
	-- (BO3's text is bolder: a second copy just beside)
	clip.Label = Text( clip, NUMBER_FONT, @"lui_alignment_center", 0, 108, -9, 55 )
	clip.Bold = Text( clip, NUMBER_FONT, @"lui_alignment_center", 0.7, 108.7, -9, 55 )
	clip.Label:setRGB( 1, 0.99, 0.93 )
	clip.Bold:setRGB( 1, 0.99, 0.93 )

	-- the red press when firing on empty
	clip.Press = Text( clip, NUMBER_FONT, @"lui_alignment_center", -4, 104, -11, 53 )
	clip.Press:setRGB( 1, 0, 0.13 )
	clip.Press:setAlpha( 0 )

	clip.SetValue = function ( value )
		local text = value ~= nil and tostring( value ) or ""
		clip.Label:setText( text )
		clip.Bold:setText( text )
		clip.FringeLeft:setText( text )
		clip.FringeRight:setText( text )
		clip.Press:setText( text )
	end

	clip.SetState = function ( state )
		if clip.state == state then
			return
		end
		clip.state = state

		Stop( clip.Label )
		Stop( clip.Bold )
		if state == "hidden" then
			clip.GlowTop:setAlpha( 0 )
			clip.Glow:setAlpha( 0 )
			return
		end

		clip.GlowTop:setAlpha( 0.85 )
		clip.Glow:setAlpha( 0.2 )
		if state == "normal" then
			Tint( clip.GlowTop, 0, 0.42, 0.58 )
			Tint( clip.Glow, 0.19, 0.99, 0.97 )
			clip.Label:setRGB( 1, 0.99, 0.93 )
			clip.Bold:setRGB( 1, 0.99, 0.93 )
		else
			Tint( clip.GlowTop, 1, 0.33, 0.36 )
			Tint( clip.Glow, 0.48, 0.06, 0.05 )
			if state == "low" then
				Play( clip.Label, LOW_AMMO, true )
				Play( clip.Bold, LOW_AMMO, true )
			else
				clip.Label:setRGB( 1, 0.49, 0.49 )
				clip.Bold:setRGB( 1, 0.49, 0.49 )
			end
		end
	end

	clip.PlayPress = function ()
		Play( clip.Press, {
			function ( element )
				element:setAlpha( 1 )
				Place( element, -4, 104, -11, 53 )
			end,
			{ 144, function ( element )
				element:setAlpha( 0.6 )
				Place( element, -25.25, 126.2, -22.73, 67.02 )
			end },
			{ 119, function ( element )
				element:setAlpha( 0.15 )
				Place( element, -46.5, 148.39, -34.45, 81.04 )
			end },
			{ 109, function ( element )
				element:setAlpha( 0 )
				Place( element, -56.5, 167.39, -43.45, 89.23 )
			end }
		} )
	end

	clip.SetState( "normal" )
	return clip
end

local function NewTotal( parent )
	local total = Group( parent, 59, 167, 4.5, 52.5 )

	total.Glow = Image( total, GLOW, -6.88, 83.9, -17, 69, ADD )
	total.Glow:setZRot( -4 )
	total.GlowTop = Image( total, GLOW, 20.8, 65.2, 4, 48.75 )
	total.GlowTop:setZRot( -4 )
	total.Label = Text( total, NUMBER_FONT, @"lui_alignment_center", 7.71, 73.9, 4, 48 )
	total.Bold = Text( total, NUMBER_FONT, @"lui_alignment_center", 8.21, 74.4, 4, 48 )

	total.SetValue = function ( text )
		total.Label:setText( text )
		total.Bold:setText( text )
	end

	total.SetEmpty = function ( empty )
		if empty then
			Tint( total.Glow, 0.79, 0.26, 0.25 )
			total.Glow:setAlpha( 0.48 )
			Tint( total.GlowTop, 1, 0.33, 0.36 )
			total.GlowTop:setAlpha( 0.4 )
			total.Label:setRGB( 1, 0.49, 0.49 )
			total.Bold:setRGB( 1, 0.49, 0.49 )
		else
			Tint( total.Glow, 0, 0.35, 0.58 )
			total.Glow:setAlpha( 0.85 )
			Tint( total.GlowTop, 0.19, 0.99, 0.96 )
			total.GlowTop:setAlpha( 0.25 )
			total.Label:setRGB( 1, 0.99, 0.93 )
			total.Bold:setRGB( 1, 0.99, 0.93 )
		end
	end

	-- ammo picked up: the number comes up from below
	local function Pickup( element, left )
		Play( element, {
			function ( text )
				Place( text, left, left + 66.19, 34, 78 )
				text:setAlpha( 0.05 )
			end,
			{ 200, function ( text )
				Place( text, left, left + 66.19, 4, 48 )
				text:setAlpha( 0.94 )
			end }
		} )
	end
	total.PlayPickup = function ()
		Pickup( total.Label, 7.71 )
		Pickup( total.Bold, 8.21 )
	end

	total.Label:setAlpha( 0.94 )
	total.Bold:setAlpha( 0.94 )
	total.SetEmpty( false )
	return total
end

-- where each of a stack's icons goes (the last is the front one)
local STACKS = {
	{ { -4, 7 } },
	{ { 1.75, 5 }, { -4, 7 } },
	{ { 7.75, 3 }, { 2, 5 }, { -4, 7 } },
	{ { 13.75, 1 }, { 8, 3 }, { 2, 5 }, { -4, 7 } }
}

local function NewEquipment( parent, left, top )
	local item = Group( parent, left, left + 37, top, top + 32 )
	item.Shades = {}
	item.Icons = {}
	item.Lights = {}
	item.Whites = {}
	for index = 1, 4 do
		item.Shades[index] = Image( item, nil, 0, 25.5, 0, 25.5 )
		item.Shades[index]:setRGB( 0, 0, 0 )
		item.Shades[index]:setAlpha( 0 )
		item.Icons[index] = Image( item, nil, 0, 25.5, 0, 25.5 )
		item.Icons[index]:setAlpha( 0 )
		item.Lights[index] = Image( item, nil, 0, 25.5, 0, 25.5, ADD )
		item.Lights[index]:setAlpha( 0 )
		item.Whites[index] = Image( item, nil, 0, 25.5, 0, 25.5, ADD )
		item.Whites[index]:setAlpha( 0 )
	end
	item.Empty = Image( item, @"enh_bo3_equip_ring", -9, 27, 1, 37, ADD )
	item.Empty:setRGB( 1, 0.01, 0 )
	item.Empty:setAlpha( 0 )

	item.SetImage = function ( image )
		item.hasImage = image ~= nil
		if image ~= nil then
			for index = 1, 4 do
				item.Shades[index]:setImage( image )
				item.Icons[index]:setImage( image )
				item.Lights[index]:setImage( image )
				item.Whites[index]:setImage( image )
			end
		end
	end

	item.SetCount = function ( count )
		count = count or 0
		local had = item.count or 0
		item.count = count

		local stack = item.hasImage and STACKS[math.min( count, 4 )] or nil
		for index = 1, 4 do
			local spot = stack and stack[index]
			if spot then
				Place( item.Shades[index], spot[1] + 1, spot[1] + 26.5, spot[2] - 1, spot[2] + 24.5 )
				Place( item.Icons[index], spot[1], spot[1] + 25.5, spot[2], spot[2] + 25.5 )
				Place( item.Lights[index], spot[1], spot[1] + 25.5, spot[2], spot[2] + 25.5 )
				Place( item.Whites[index], spot[1], spot[1] + 25.5, spot[2], spot[2] + 25.5 )
				-- (the art is brown: the light copies are blue enough to take it to white)
				if index == #stack then
					item.Icons[index]:setRGB( 0.85, 0.95, 1 )
					item.Lights[index]:setRGB( 0.8, 0.95, 1.2 )
					item.Whites[index]:setRGB( 0.8, 0.95, 1.2 )
				else
					item.Icons[index]:setRGB( 0.2, 0.85, 1 )
					item.Lights[index]:setRGB( 0.1, 0.9, 1.2 )
					item.Whites[index]:setRGB( 0.1, 0.7, 1 )
				end
				item.Icons[index]:setAlpha( 1 )
				item.Lights[index]:setAlpha( 1 )
				item.Whites[index]:setAlpha( 1 )
				item.Shades[index]:setAlpha( index > 1 and 0.8 or 0 )
			else
				item.Icons[index]:setAlpha( 0 )
				item.Lights[index]:setAlpha( 0 )
				item.Whites[index]:setAlpha( 0 )
				item.Shades[index]:setAlpha( 0 )
			end
		end

		-- thrown the last one
		if count == 0 and had > 0 then
			Play( item.Empty, {
				Alpha( 0 ),
				{ 10, Alpha( 1 ) }, { 60, Alpha( 0 ) }, { 10, Alpha( 1 ) }, { 60, Alpha( 0.59 ) }, { 10, Alpha( 1 ) },
				{ 209, Alpha( 0 ) }
			} )
		end
	end

	return item
end

local function NewDpad( parent )
	local prop = Group( parent, 164.69, 398, 62, 206 )

	-- the projector's light, its particles
	prop.Small = Image( prop, @"enh_bo3_projection_small", -10.87, 258.45, -25.27, 183.92 )
	prop.Large = Image( prop, @"enh_bo3_projection_lrg", -13.57, 261.15, -26.27, 185.05 )
	prop.Large:setAlpha( 0 )
	return prop
end

local function AddParticles( prop, hud, controller )
	if not CoD.ZmAmmo_ParticleFX then
		return
	end
	for index, top in ipairs( { 42.09, 39.7, 40.7 } ) do
		local particles = CoD.ZmAmmo_ParticleFX.new( hud, controller, 0, 0, 31.33 * K, 174.81 * K, 0, 0, top * K, ( top + 74.6 ) * K )
		particles:setZRot( -10 )
		particles:setRFTMaterial( LUI.UIImage.GetCachedMaterial( ADD ) )
		prop:addElement( particles )
		prop["Particles" .. index] = particles
	end
end

-- the power ring around the specialist's disc
local function NewRing( parent, image, left, right )
	local ring = Image( parent, image, left, right, -14.5, 71.5, @"uie_clock_normal" )
	ring:setShaderVector( 0, 0.06, 0, 0, 0 )
	ring:setShaderVector( 1, 0.5, 0, 0, 0 )
	ring:setShaderVector( 2, 0.5, 0, 0, 0 )
	ring:setShaderVector( 3, 0.05, 0, 0, 0 )
	ring:setShaderVector( 4, 0, 0, 0, 0 )
	ring:setAlpha( 0 )
	return ring
end

local function AddSpecialist( prop, hud, controller )
	local disc = Group( prop, 158.81, 190.81, 68, 100 )
	disc.Back = Image( disc, @"enh_bo3_disc", -16, 47.5, -14.5, 48 )
	disc.Back:setAlpha( 0 )
	disc.Icon = Image( disc, nil, -1, 33, 0, 34 )
	disc.Icon:setRGB( 0.42, 1, 0.82 )
	disc.Icon:setAlpha( 0 )
	disc.Flash = Image( disc, @"enh_bo3_disc_flash", -15.63, 46.72, -14.35, 48 )
	disc.Flash:setAlpha( 0 )
	if CoD.ZmFx_Spark1Img then
		local spark = CoD.ZmFx_Spark1Img.new( hud, controller, 0, 0, -33.94 * K, 46.72 * K, 0, 0, -77.44 * K, 40.56 * K )
		Tint( spark, 0, 0.89, 1 )
		spark:setAlpha( 0 )
		spark:setYRot( 180 )
		spark:setRFTMaterial( LUI.UIImage.GetCachedMaterial( ADD ) )
		disc:addElement( spark )
		disc.Spark = spark
	end
	disc.Lightning = Lightning( disc, -67.86, 99.36, -67.72, 73.72 )

	local meter = Group( prop, 154, 202, 58, 114 )
	meter:setScale( 0.95, 0.95 )
	meter.Ring = NewRing( meter, @"enh_bo3_dpadmtr", -22, 64 )
	meter.Glow = NewRing( meter, @"enh_bo3_dpadmtr_flash", -22, 64 )
	meter.Edge = NewRing( meter, @"enh_bo3_dpadmtr_edge", -22, 64 )
	meter.Red = NewRing( meter, @"enh_bo3_dpadmtr_red", -23, 63 )
	meter.Swirl = Image( meter, @"uie_t7_core_hud_ammowidget_abilityswirl", -6, 54, -2, 58, ADD )
	Tint( meter.Swirl, 0, 1, 0.96 )
	meter.Swirl:setAlpha( 0 )
	meter.Swirl:setYRot( 17 )

	-- its level, on the right screen
	local level = Group( prop, 223, 241, 82, 100 )
	level.Images = {}
	for index = 1, 3 do
		level.Images[index] = Image( level, nil, -26, 31, -20, 36 )
		level.Images[index]:setAlpha( 0 )
	end
	level.Images[1]:setImage( RegisterImage( @"enh_bo3_number1" ) )
	level.Images[2]:setImage( RegisterImage( @"enh_bo3_number2" ) )
	level.Images[3]:setImage( RegisterImage( @"enh_bo3_number3" ) )

	local abilities = DataSources.PlayerAbilities.getModel( controller )
	local states = Enum[@"weapongadgetstates"]
	local current = nil

	local function SetRings( ratio )
		local fill = 0.06 + 0.88 * math.max( 0, math.min( 1, ratio ) )
		meter.Ring:setShaderVector( 0, fill, 0, 0, 0 )
		meter.Glow:setShaderVector( 0, fill, 0, 0, 0 )
		meter.Edge:setShaderVector( 0, fill, 0, 0, 0 )
		meter.Red:setShaderVector( 0, fill, 0, 0, 0 )
	end

	local function SetState( state )
		if current == state then
			return
		end
		local before = current
		current = state

		local pieces = { disc.Back, disc.Icon, disc.Flash, disc.Lightning, meter.Ring, meter.Glow, meter.Edge, meter.Red, meter.Swirl }
		for index = 1, #pieces do
			Stop( pieces[index] )
			pieces[index]:setAlpha( 0 )
		end
		if disc.Spark then
			Stop( disc.Spark )
			disc.Spark:setAlpha( 0 )
		end
		if state == "hidden" then
			return
		end

		disc.Back:setAlpha( state == "charge" and 0.3 or 1 )
		disc.Icon:setAlpha( state == "charge" and 0.45 or 1 )
		meter.Edge:setRGB( 1, 1, 1 )

		if state == "charge" then
			Tint( meter.Ring, 0.23, 0.6, 0.87 )
			meter.Ring:setAlpha( 1 )
			Tint( meter.Edge, 0, 0.8, 1 )
			meter.Edge:setAlpha( 1 )
		elseif state == "use" then
			meter.Glow:setAlpha( 1 )
			meter.Edge:setAlpha( 1 )
		elseif state == "low" then
			meter.Red:setAlpha( 1 )
			meter.Edge:setAlpha( 1 )
		else
			meter.Ring:setRGB( 1, 1, 1 )
			meter.Ring:setAlpha( 1 )
			-- charged: the flashes, the swirl, the lightning
			if before ~= nil and before ~= "hidden" then
				Play( disc.Back, { Alpha( 0 ), { 119, Alpha( 1 ) } } )
				Play( disc.Flash, { Alpha( 0 ), { 280, Alpha( 1 ) }, { 289, Alpha( 0 ) }, { 290, Alpha( 1 ) }, { 289, Alpha( 0 ) } } )
				Play( disc.Lightning, { Alpha( 0 ), { 119, Alpha( 1 ) }, { 519 }, { 409, Alpha( 0 ) } } )
				Play( meter.Glow, { Alpha( 0 ), { 280, Alpha( 1 ) }, { 280, Alpha( 0 ) }, { 360, Alpha( 1 ) }, { 379, Alpha( 0 ) } } )
				Play( meter.Edge, { Alpha( 1 ), { 1299, Alpha( 0 ) } } )
				Play( meter.Swirl, {
					function ( element )
						element:setAlpha( 0 )
						element:setZRot( -300 )
						element:setScale( 0.5, 0.5 )
					end,
					{ 280, function ( element )
						element:setAlpha( 1 )
						element:setZRot( 0 )
						element:setScale( 1, 1 )
					end },
					{ 280, function ( element )
						element:setAlpha( 0 )
						element:setZRot( 300 )
						element:setScale( 2, 2 )
					end }
				} )
				if disc.Spark then
					Play( disc.Spark, { Alpha( 0.82 ), { 29, Alpha( 1 ) }, { 489, Alpha( 0.8 ) }, { 629, Alpha( 0 ) } } )
				end
			end
		end
	end

	local weaponLevel = nil
	local function SetLevel()
		for index = 1, 3 do
			level.Images[index]:setAlpha( weaponLevel ~= nil and current ~= nil and current ~= "hidden" and weaponLevel + 1 == index and 1 or 0 )
		end
	end

	local function Update()
		local gadget = abilities and abilities.playerGadget2
		local id = gadget and Value( gadget.id )
		if id == nil or id == "" or id == @"hash_0" then
			SetState( "hidden" )
			SetLevel()
			return
		end

		local state = Value( gadget.state )
		local ratio = Value( gadget.powerRatio )
		ratio = ratio ~= nil and tonumber( ( CoD.GetVectorComponentFromString( ratio, 1 ) ) ) or 0
		SetRings( ratio )
		if state == states[@"player_ability_state_inuse"] then
			SetState( ratio < 0.25 and "low" or "use" )
		elseif state == states[@"player_ability_state_hidden"] then
			SetState( "hidden" )
		elseif state == states[@"player_ability_state_charging"] or ratio < 1 then
			SetState( "charge" )
		else
			SetState( "ready" )
		end
		if current == "charge" then
			meter.Ring:setAlpha( ratio > 0.02 and 1 or 0 )
			meter.Edge:setAlpha( ratio > 0.02 and 1 or 0 )
		end
		SetLevel()
	end

	prop:subscribeToGlobalModel( controller, "PlayerAbilities", "playerGadget2.id", function ( model )
		local id = Value( model )
		if id ~= nil and id ~= "" then
			disc.Icon:setImage( GetWeaponGadgetIconAvailable( id ) )
		end
		Update()
	end )
	prop:subscribeToGlobalModel( controller, "PlayerAbilities", "playerGadget2.state", Update )
	prop:subscribeToGlobalModel( controller, "PlayerAbilities", "playerGadget2.powerRatio", Update )
	prop:subscribeToGlobalModel( controller, "ZMHud", "weaponLevel", function ( model )
		weaponLevel = Number( model )
		SetLevel()
	end )
	Update()
end

-- a dpad arm that pulses when it gets something new
local NEW_PULSE = {
	Alpha( 0 ),
	{ 500, Alpha( 1 ) }, { 500, Alpha( 0.3 ) }, { 500, Alpha( 1 ) }, { 500, Alpha( 0.3 ) }, { 500, Alpha( 1 ) }, { 500, Alpha( 0 ) }
}

local function AddElixirs( prop, controller )
	local arm = Group( prop, 168, 184, 41, 57 )
	arm:setScale( 0.91, 0.91 )
	arm.New = Image( arm, @"enh_bo3_dpad_top_new", 8 - 56, 8 + 59, 8 - 42, 8 + 48 )
	arm.New:setAlpha( 0 )
	arm.Off = Image( arm, @"enh_bo3_icon_gum_off", 8 - 16.5, 8 + 19.5, 8 - 18, 8 + 18 )
	arm.On = Image( arm, @"enh_bo3_icon_gum", 8 - 16.5, 8 + 19.5, 8 - 18, 8 + 18 )
	arm.On:setAlpha( 0 )

	local number = Group( prop, 174.81, 192.81, 19, 37 )
	number.Images = {}
	for index = 1, 4 do
		number.Images[index] = Image( number, nil, -26, 31, -20, 36 )
		number.Images[index]:setAlpha( 0 )
	end
	number.Images[1]:setImage( RegisterImage( @"enh_bo3_number1" ) )
	number.Images[2]:setImage( RegisterImage( @"enh_bo3_number2" ) )
	number.Images[3]:setImage( RegisterImage( @"enh_bo3_number3" ) )
	number.Images[4]:setImage( RegisterImage( @"enh_bo3_number4" ) )

	local carousel = DataSources.BGBCarousel.getModel( controller )
	local slots = {}
	local shown = nil

	-- how many elixirs can be taken now
	local function Update()
		local count = 0
		local cooldown = Value( carousel.global_cooldown )
		cooldown = cooldown ~= nil and tonumber( ( CoD.GetVectorComponentFromString( cooldown, 1 ) ) ) or 1
		if cooldown >= 1 then
			for index = 1, #slots do
				local slot = slots[index]
				local gum = Number( slot.gum )
				local left = Number( slot.count )
				if gum ~= nil and gum > 0 and Value( slot.unavailable ) ~= 1 and ( left == nil or left > 0 ) then
					local state = Value( slot.state )
					if state == nil or state == CoD.BGBUtility.BGBCarouselStates.AVAILABLE then
						count = count + 1
					end
				end
			end
		end
		if count == shown then
			return
		end

		arm.On:setAlpha( count > 0 and 1 or 0 )
		arm.Off:setAlpha( count > 0 and 0 or 1 )
		for index = 1, 4 do
			number.Images[index]:setAlpha( index == count and 1 or 0 )
		end
		if shown ~= nil and count > shown then
			Play( arm.New, NEW_PULSE )
		end
		shown = count
	end

	for index = 0, CoD.BGBUtility.ElixirCarouselMaxCount - 1 do
		local model = carousel:create( index )
		local slot = {
			gum = model:create( "gum_idx" ),
			state = model:create( "state" ),
			count = model:create( "count" ),
			unavailable = model:create( "unavailable" )
		}
		slots[#slots + 1] = slot
		prop:subscribeToModel( slot.gum, Update, false )
		prop:subscribeToModel( slot.state, Update, false )
		prop:subscribeToModel( slot.count, Update, false )
		prop:subscribeToModel( slot.unavailable, Update, false )
	end
	prop:subscribeToModel( carousel:create( "global_cooldown" ), Update, false )
	Update()
end

local function AddShield( prop, controller )
	local arm = Group( prop, 163, 178, 113, 128 )
	arm.Bad = Image( arm, @"enh_bo3_dpad_bottom_bad", 7.5 - 55, 7.5 + 64, 7.5 - 50, 7.5 + 45 )
	arm.Bad:setAlpha( 0 )
	arm.New = Image( arm, @"enh_bo3_dpad_bottom_new", 7.5 - 55, 7.5 + 64, 7.5 - 50, 7.5 + 45 )
	arm.New:setAlpha( 0 )
	arm.On = Image( arm, @"enh_bo3_icon_shield", 7.5 - 18, 7.5 + 25, 7.5 - 21.5, 7.5 + 21.5 )
	arm.On:setAlpha( 0 )

	local had = 0
	prop:subscribeToGlobalModel( controller, "ZMInventoryPersonal", "shield_health", function ( model )
		local health = Value( model )
		health = health ~= nil and tonumber( ( CoD.GetVectorComponentFromString( health, 1 ) ) ) or 0
		if health > 0 then
			-- cyan when whole, red when it's about to break
			local whole = math.max( 0, math.min( 1, ( health - 0.2 ) / 0.6 ) )
			arm.On:setRGB( 1, 0.25 + 0.75 * whole, 0.2 + 0.8 * whole )
			arm.On:setAlpha( 1 )
			if had <= 0 then
				Play( arm.New, NEW_PULSE )
			elseif health < had and health <= 0.35 then
				Play( arm.Bad, { Alpha( 1 ), { 199, Alpha( 0 ) }, { 100, Alpha( 1 ) }, { 100, Alpha( 0 ) }, { 50, Alpha( 1 ) }, { 500, Alpha( 0 ) } } )
			end
		else
			arm.On:setAlpha( 0 )
			Stop( arm.New )
			arm.New:setAlpha( 0 )
			if had > 0 then
				Play( arm.Bad, { Alpha( 1 ), { 199, Alpha( 0 ) }, { 100, Alpha( 1 ) }, { 100, Alpha( 0 ) }, { 50, Alpha( 1 ) }, { 500, Alpha( 0 ) } } )
			end
		end
		had = health
	end )
end

local NEW_NAME = {
	Alpha( 0 ),
	{ 60, Alpha( 1 ) }, { 19, Alpha( 0 ) }, { 30, Alpha( 0.8 ) }, { 19, Alpha( 0 ) }, { 29, Alpha( 0.85 ) }, { 79, Alpha( 0 ) }, { 60, Alpha( 1 ) }
}

local function AddWeaponName( ammo, controller )
	local info = Group( ammo, -40, 276, 148, 186 )
	info:setYRot( -40 )

	-- (a copy only goes sideways: another top, and the game rounds its font to another size)
	info.Shadow = Text( info, WordFont(), @"lui_alignment_right", 21.8, 317.8, 9, 29 )
	info.Shadow:setRGB( 0, 0, 0 )
	info.Name = Text( info, WordFont(), @"lui_alignment_right", 20, 316, 9, 29 )
	info.Name:setRGB( 1, 0.99, 0.93 )
	info.Bold = Text( info, WordFont(), @"lui_alignment_right", 20.7, 316.7, 9, 29 )
	info.Bold:setRGB( 1, 0.99, 0.93 )
	info.Flash = Image( info, @"uie_t7_zm_hud_notif_txtstreak", 291, 316, 7.25, 30, ADD )
	Tint( info.Flash, 0, 0.78, 1 )
	info.Flash:setAlpha( 0 )
	info.Aat = Text( info, WordFont(), @"lui_alignment_right", 116, 316, 30, 50 )
	info.Aat:setRGB( 1, 0.87, 0.54 )

	local shown = nil
	info:subscribeToGlobalModel( controller, "CurrentWeapon", "weaponName", function ( model )
		local name = Value( model )
		if name == nil then
			return
		end
		info.Name:setText( CoD.BaseUtility.AlreadyLocalized( name ) )
		info.Bold:setText( CoD.BaseUtility.AlreadyLocalized( name ) )
		info.Shadow:setText( CoD.BaseUtility.AlreadyLocalized( name ) )
		if shown == name then
			return
		end
		shown = name

		Play( info.Name, NEW_NAME )
		Play( info.Bold, NEW_NAME )
		Play( info.Shadow, NEW_NAME )
		Play( info.Flash, {
			function ( element )
				Place( element, 298, 316, 7.44, 30.19 )
				element:setAlpha( 0 )
			end,
			{ 39, function ( element )
				Place( element, 203.89, 286.61, 7.44, 30.19 )
				element:setAlpha( 1 )
			end },
			{ 30, function ( element ) Place( element, 133.3, 264.57, 7.44, 30.19 ) end },
			{ 100, function ( element ) Place( element, 49.99, 149.21, 7.44, 30.19 ) end },
			{ 60, function ( element )
				Place( element, 0, 80, 7.44, 30.19 )
				element:setAlpha( 0 )
			end }
		} )
	end )

	local icon = Image( ammo, @"blacktransparent", 277.34, 325.34, 193, 241 )
	icon:setYRot( -40 )
	icon:setScale( 0.7, 0.7 )
	icon:subscribeToGlobalModel( controller, "ZMHud", "aatIcon", function ( model )
		local image = Value( model )
		if image ~= nil then
			icon:setImage( RegisterImage( image ) )
		end
	end )
	info:subscribeToGlobalModel( controller, "ZMHud", "aat", function ( model )
		local name = Value( model )
		if name ~= nil then
			info.Aat:setText( Engine[@"hash_4F9F1239CFD921FE"]( name ) )
		end
	end )

	ammo.Info = info
	ammo.AATIcon = icon
end

local function NewAmmo( root, hud, controller )
	-- BO3's: 430 x 249 in the bottom right corner, 3 past the edge
	local ammo = LUI.UIElement.new( 1, 1, -427 * K, 3 * K, 1, 1, -249 * K, 0 )
	root:addElement( ammo )

	-- BO3's multiply shade (0.37/0.41/0.47 at 0.4) as plain black at BO3's darkening: a multiply is also wrong with HDR (the HUD is its own layer)
	ammo.Shade = Image( ammo, GLOW, 54, 515, 52.25, 215.75 )
	ammo.Shade:setRGB( 0, 0, 0 )
	ammo.Shade:setAlpha( SHADE )
	ammo.Shade:setZRot( -4 )

	local prop = NewDpad( ammo )
	ammo.Prop = prop
	AddParticles( prop, hud, controller )
	prop.Base = Image( prop, @"enh_bo3_dpadbase", 122.96, 249.66, 11, 152.7 )
	AddElixirs( prop, controller )
	AddShield( prop, controller )
	AddSpecialist( prop, hud, controller )
	prop.Reflect = Image( prop, @"enh_bo3_dpadreflect", 122.58, 249.42, 26, 152.85 )
	prop.Climb = Group( prop, 119, 179, 65.39, 125.39 )
	prop.Climb:setScale( 0.8, 0.8 )
	prop.Climb.Glow = Image( prop.Climb, @"enh_bo3_dpadglow", 0, 60, 0, 60 )

	-- the idle loops
	Play( prop.Small, { Alpha( 0.8 ), { 100, Alpha( 1 ) } }, true )
	Play( prop.Reflect, { Alpha( 0.6 ), { 100, Alpha( 0.2 ) } }, true )
	Play( prop.Climb.Glow, ClimbFrames(), true )

	ammo.Overlay = Image( ammo, GLOW, 167.43, 338.42, 69.38, 209.88 )
	Tint( ammo.Overlay, 0, 0.59, 1 )
	ammo.Overlay:setAlpha( OVERLAY )
	ammo.Overlay:setZRot( -4 )

	local clips = Group( ammo, 162.34, 297.34, 117.5, 174.5 )
	clips:setYRot( -30 )
	ammo.Clips = clips
	clips.Clip = NewClip( clips, -12 )
	clips.Total = NewTotal( clips )
	clips.Dual = NewClip( clips, -63 )
	clips.Flash = Image( clips, @"uie_t7_zm_hud_rnd_flsh1", -4.77, 123.39, -22, 69, ADD )
	Tint( clips.Flash, 0, 0.42, 1 )
	clips.Flash:setAlpha( 0 )

	local equipment = Group( ammo, 220.35, 292.5, 94.78, 146 )
	equipment:setYRot( -30 )
	ammo.Equipment = equipment
	equipment.ShadeLethal = Image( equipment, GLOW, 24.84, 72.99, 4.07, 52.22 )
	equipment.ShadeTactical = Image( equipment, GLOW, 2, 50.15, 2, 50.15 )
	equipment.ShadeLethal:setRGB( 0, 0, 0 )
	equipment.ShadeTactical:setRGB( 0, 0, 0 )
	equipment.ShadeLethal:setAlpha( 0 )
	equipment.ShadeTactical:setAlpha( 0 )
	equipment.Tactical = NewEquipment( equipment, 7.15, 4.07 )
	equipment.Lethal = NewEquipment( equipment, 37.15, 3.82 )

	AddWeaponName( ammo, controller )

	ammo.GlowNotif = Image( ammo, @"enh_bo3_glowfilm", 14.35, 465.42, -22.12, 238.12, ADD )
	Tint( ammo.GlowNotif, 0, 0.25, 1 )
	ammo.GlowNotif:setAlpha( 0 )
	ammo.Streak = Image( ammo, @"uie_t7_zm_hud_notif_txtstreak", 14.35, 423.34, 103.25, 176, ADD )
	Tint( ammo.Streak, 0.05, 0, 0.62 )
	ammo.Streak:setAlpha( 0 )

	-- equipment: the stock one is BO3's lethal, the mod's second one its tactical
	equipment:subscribeToGlobalModel( controller, "LethalOffhands", "0.id", function ( model )
		local id = Value( model )
		if id ~= nil and id ~= "" and id ~= @"hash_0" then
			equipment.Lethal.SetImage( GetWeaponGadgetIconAvailable( id ) )
		else
			equipment.Lethal.SetImage( nil )
		end
		equipment.Lethal.SetCount( equipment.Lethal.count )
	end )
	equipment:subscribeToGlobalModel( controller, "LethalOffhands", "0.ammo", function ( model )
		local count = Number( model ) or 0
		equipment.Lethal.SetCount( count )
		equipment.ShadeLethal:setAlpha( count > 0 and 0.4 or 0 )
	end )
	equipment:subscribeToGlobalModel( controller, "PerController", "scriptNotify", function ( model )
		if CoD.ModelUtility.IsParamModelEqualToHashString( model, @"shield_enh_equipment" ) then
			local data = CoD.GetScriptNotifyData( model )
			local image = nil
			if data[1] ~= 1000 and CoD.EnhSecondEquipmentImage then
				image = CoD.EnhSecondEquipmentImage( data[1] )
			end
			equipment.Tactical.SetImage( image )
			equipment.Tactical.SetCount( image ~= nil and tonumber( data[2] ) or 0 )
			equipment.ShadeTactical:setAlpha( image ~= nil and 0.4 or 0 )
		end
	end )

	-- the numbers
	local weapon = DataSources.CurrentWeapon.getModel( controller )
	local stockBefore, weaponBefore = nil, nil

	local function UpdateAmmo()
		local clip = Value( weapon.ammoInClip )
		local stock = Value( weapon.ammoStock )
		local dual = Number( weapon.ammoInDWClip )
		local uses = CoD.WeaponUtility.CurrentZMWeaponUsesAmmo( controller )
		if CoD.HUDUtility.UsingPlayerGadgetWithBar( controller ) or CoD.HUDUtility.IsCurrentViewmodelWeaponGamemodeHiddenAmmo( controller ) then
			uses = false
		end
		local clipOnly = CoD.WeaponUtility.CurrentZMWeaponIsClipOnlyAmmo( controller )
		local isDual = ( uses and not clipOnly and dual ~= nil and dual > -1 ) and true or false

		if not uses then
			clips.Clip.SetValue( nil )
			clips.Dual.SetValue( nil )
			clips.Total.SetValue( "" )
			clips.Clip.SetState( "hidden" )
			clips.Dual.SetState( "hidden" )
			clips.Total.Glow:setAlpha( 0 )
			clips.Total.GlowTop:setAlpha( 0 )
		else
			clips.Clip.SetValue( clip )
			local has = WeaponHasAmmo( controller )
			local state = "normal"
			if not has then
				state = "empty"
			elseif IsLowAmmoClip( controller ) then
				state = "low"
			end
			clips.Clip.SetState( state )

			if isDual then
				clips.Dual.SetValue( dual )
				clips.Dual.SetState( not has and "empty" or ( IsLowAmmoDWClip( controller ) and "low" or "normal" ) )
			else
				clips.Dual.SetValue( nil )
				clips.Dual.SetState( "hidden" )
			end

			local stockNumber = stock ~= nil and tonumber( stock ) or nil
			clips.Total.SetValue( clipOnly and "" or ( stock ~= nil and tostring( stock ) or "" ) )
			clips.Total.SetEmpty( stockNumber ~= nil and stockNumber <= 0 )
			if clipOnly then
				clips.Total.Glow:setAlpha( 0 )
				clips.Total.GlowTop:setAlpha( 0 )
			end
			if stockNumber ~= nil and stockBefore ~= nil and stockNumber > stockBefore and weaponBefore == Value( weapon.equippedWeaponReference ) then
				clips.Total.PlayPickup()
			end
			stockBefore = stockNumber
		end

		Place( clips.Clip, isDual and -2 or -12, isDual and 106 or 96, 0, 48 )
		if ammo.isDual ~= isDual then
			ammo.isDual = isDual
			-- two guns: the wide light, the brighter reflection
			Stop( prop.Small )
			prop.Small:setAlpha( 0 )
			prop.Large:setAlpha( isDual and 0.93 or 0 )
			if not isDual then
				Play( prop.Small, { Alpha( 0.8 ), { 100, Alpha( 1 ) } }, true )
			end
			Play( prop.Reflect, { Alpha( isDual and 1 or 0.6 ), { 100, Alpha( 0.2 ) } }, true )
		end

		local reference = Value( weapon.equippedWeaponReference )
		if weaponBefore ~= nil and reference ~= weaponBefore then
			Play( clips.Flash, {
				Alpha( 0.38 ), { 29, Alpha( 1 ) }, { 270, Alpha( 0 ), BOUNCE }
			} )
		end
		weaponBefore = reference
	end

	local WEAPON_MODELS = { "ammoInClip", "ammoStock", "ammoInDWClip", "equippedWeaponReference", "viewmodelWeaponName", "weapon", "ammoLow", "weaponHasAmmo", "isClipOnly" }
	for index = 1, #WEAPON_MODELS do
		local model = weapon[WEAPON_MODELS[index]]
		if model then
			clips:subscribeToModel( model, UpdateAmmo, false )
		end
	end
	clips:subscribeToGlobalModel( controller, "PlayerAbilities", "playerGadget2.state", UpdateAmmo )
	clips:subscribeToGlobalModel( controller, "PerController", "hudItems.pulseNoAmmo", function ()
		if clips.Clip.state == "empty" then
			clips.Clip.PlayPress()
		end
	end )
	UpdateAmmo()

	return ammo
end

-- the widget starting up (once, when the HUD first shows)
local function StartAmmo( ammo )
	ammo:completeAnimation()
	ammo:setAlpha( 1 )

	Play( ammo.Shade, { Alpha( 0 ), { 449 }, { 500, Alpha( SHADE ) } } )
	Play( ammo.Prop, {
		function ( element )
			Place( element, 196.69, 430, 45.54, 189.54 )
			element:setRGB( 0.28, 0.16, 0.05 )
			element:setAlpha( 0 )
			element:setZoom( -46 )
		end,
		{ 79 },
		{ 640, function ( element )
			Place( element, 164.69, 398, 62, 206 )
			element:setRGB( 1, 1, 1 )
			element:setAlpha( 1 )
			element:setZoom( 0 )
		end }
	} )
	Play( ammo.Overlay, { Alpha( 0 ), { 720 }, { 259, Alpha( OVERLAY ) } } )
	Play( ammo.Clips.Clip, { Alpha( 0 ), { 720 }, { 259, Alpha( 1 ), BOUNCE } } )
	Play( ammo.Clips.Total, { Alpha( 0 ), { 979 }, { 240, Alpha( 1 ), BOUNCE } } )
	Play( ammo.Clips.Dual, { Alpha( 0 ), { 1219 }, { 220, Alpha( 1 ), BOUNCE } } )
	Play( ammo.Equipment, { Alpha( 0 ), { 1210 }, { 230, Alpha( 1 ), BOUNCE } } )
	Play( ammo.Info, {
		function ( element )
			Place( element, 40, 356, 153, 191 )
			element:setAlpha( 0 )
			element:setZoom( -41 )
		end,
		{ 1360, function ( element ) Place( element, 50, 366, 138, 176 ) end },
		{ 199, function ( element )
			Place( element, -40, 276, 148, 186 )
			element:setAlpha( 1 )
			element:setZoom( 0 )
		end }
	} )
	Play( ammo.GlowNotif, { Alpha( 0 ), { 1000 }, { 70, Alpha( 1 ), BOUNCE }, { 269, Alpha( 0 ), BOUNCE } } )
	Play( ammo.Streak, {
		function ( element )
			Place( element, 223.01, 287, 108, 171.5 )
			element:setAlpha( 0 )
		end,
		{ 939 },
		{ 140, function ( element )
			Place( element, 14.35, 423.34, 103.25, 176 )
			element:setAlpha( 1 )
		end },
		{ 299, Alpha( 0 ) }
	} )
	Play( ammo.AATIcon, { Alpha( 0 ), { 1379 }, { 240, Alpha( 1 ), BOUNCE } } )
end

------------------------ perks

-- BO4's perk and BO3's icon of it (the others keep BO4's)
local PERK_ICONS = {
	{ @"perk_quick_revive", @"enh_bo3_perk_quick" },
	{ @"perk_staminup", @"enh_bo3_perk_stamin" },
	{ @"perk_dead_shot", @"enh_bo3_perk_dead" },
	{ @"perk_additional_primary_weapon", @"enh_bo3_perk_mule" },
	{ @"perk_widows_wine", @"enh_bo3_perk_widow" },
	{ @"perk_electric_cherry", @"enh_bo3_perk_cherry" }
}

local function PerkImage( item )
	local offset = Enum[@"statindexoffset"][@"hash_49AF82A21BAD026D"]
	local ref = Engine[@"converttoxhash"]( Engine[@"getitemref"]( item, offset ) )
	for index = 1, #PERK_ICONS do
		if PERK_ICONS[index][1] == ref then
			return RegisterImage( PERK_ICONS[index][2] )
		end
	end
	return RegisterImage( GetItemImageFromIndex( offset, item ) )
end

local function NewPerk( row )
	local perk = Group( row, 0, 36, 0, 36 )
	perk.GlowBlue = Image( perk, GLOW, -7.51, 43.51, -36.85, 69.85, ADD )
	Tint( perk.GlowBlue, 0, 0.61, 1 )
	perk.GlowBlue:setZRot( 90 )
	perk.GlowBlue:setAlpha( 0 )
	perk.GlowThin = Image( perk, GLOW, 11.49, 24.51, -36.85, 69.85, ADD )
	Tint( perk.GlowThin, 1, 0.48, 0 )
	perk.GlowThin:setZRot( 90 )
	perk.GlowThin:setAlpha( 0 )
	perk.Icon = Image( perk, nil, 0, 36, 0, 36 )
	perk.Icon:setAlpha( 0 )
	perk.GlowOrange = Image( perk, GLOW, -7.51, 43.51, -36.85, 69.85, ADD )
	Tint( perk.GlowOrange, 1, 0.31, 0 )
	perk.GlowOrange:setZRot( 90 )
	perk.GlowOrange:setAlpha( 0 )
	perk.Lightning = Lightning( perk, -57.5, 93.5, -81, 63 )
	return perk
end

local function PlayNewPerk( perk )
	Play( perk.Icon, { Alpha( 0 ), { 129, Alpha( 1 ) } } )
	Play( perk.GlowBlue, { Alpha( 0 ), { 129, Alpha( 1 ) }, { 30, Alpha( 0.34 ) }, { 30, Alpha( 1 ) }, { 810, Alpha( 0 ) } } )
	Play( perk.GlowThin, { Alpha( 0 ), { 129, Alpha( 0.54 ) }, { 699, Alpha( 0 ) } } )
	Play( perk.GlowOrange, { Alpha( 0 ), { 129, Alpha( 0.24 ) }, { 30, Alpha( 0 ) }, { 30, Alpha( 0.22 ) }, { 639, Alpha( 0 ) } } )
	Play( perk.Lightning, { Alpha( 0 ), { 129, Alpha( 1 ) }, { 870, Alpha( 0 ) } } )
end

local function NewPerks( root, controller )
	local row = LUI.UIElement.new( 0, 0, 130 * K, 281 * K, 1, 1, -62 * K, -26 * K )
	root:addElement( row )

	local items = DataSources.HUDItems.getModel( controller )
	local states = CoD.ZMPerkUtility.PerkVaporStates
	local perks = {}
	local bought = 0
	local super = Engine[@"getdvarint"]( "shield_enh_SuperPerkMode" ) == 1

	local function Update()
		local shown = {}
		for index = 1, #perks do
			local perk = perks[index]
			local item = Number( perk.item )
			local state = Value( perk.state )
			local owned = item ~= nil and item > CoD.CACUtility.EmptyItemIndex and ( state == states.CONSUMED or state == states.COOLING_DOWN )

			if owned then
				if perk.shownItem ~= item then
					perk.shownItem = item
					perk.Icon:setImage( PerkImage( item ) )
				end
				if not perk.order then
					bought = bought + 1
					perk.order = bought
					PlayNewPerk( perk )
				end
				-- cooling down: dark, as BO3's paused perks
				if state == states.COOLING_DOWN then
					perk.Icon:setRGB( 0.35, 0.35, 0.35 )
				elseif super then
					perk.Icon:setRGB( 5, 5, 0.7 )
				else
					perk.Icon:setRGB( 1, 1, 1 )
				end
				shown[#shown + 1] = perk
			elseif perk.order then
				perk.order = nil
				Stop( perk.Icon )
				Stop( perk.Lightning )
				perk.Icon:setAlpha( 0 )
				perk.Lightning:setAlpha( 0 )
			end
		end

		table.sort( shown, function ( left, right )
			return left.order < right.order
		end )
		for index = 1, #shown do
			Place( shown[index], ( index - 1 ) * 38, ( index - 1 ) * 38 + 36, 0, 36 )
		end
	end

	local function Add( name )
		local model = items:create( name )
		local perk = NewPerk( row )
		perk.state = model:create( "state" )
		perk.item = model:create( "itemIndex" )
		perks[#perks + 1] = perk
		row:subscribeToModel( perk.state, Update, false )
		row:subscribeToModel( perk.item, Update, false )
	end

	for index = 0, CoD.ZMPerkUtility.PerkVaporCount - 1 do
		Add( "perkVapor." .. index )
	end
	for index = 0, 13 do
		Add( "extraPerkVapor." .. index )
	end
	Update()

	return row
end

------------------------ score

-- (BO3's panels are blurred glass and overlap by 3; BO4's dark ones need a gap: how far up the other players' go)
local OTHERS_UP = { 6, 11, 16 }

-- (players: a player's own models, without them the engine's list by index)
local function NewScore( parent, controller, index, left, top, big, players )
	local scale = big and 1 or 28 / 45
	-- (the small one's panel is BO3's, 2.5 to 31.5: higher in its entry than the big one's)
	local over = big and 0 or 2.5 - 10.75 * scale
	local entry = Group( parent, left, left + 134 * scale, top, top + 58 * scale )
	entry:setAlpha( 0 )

	entry.Panel = Image( entry, @"enh_bo3_panel", 0, 45 * scale, 10.75 * scale + over, 57.75 * scale + over )
	-- (BO4's portraits are wider than BO3's and end in hard edges: cut inside the panel, fading into it as BO3's do)
	entry.Cut = Group( entry, 2.5 * scale, 42.5 * scale, 13 * scale + over, 55.5 * scale + over )
	entry.Cut:setUseStencil( true )
	entry.Back = Image( entry.Cut, GLOW, -6 * scale, 40 * scale, 2 * scale, 48 * scale )
	entry.Back:setRGB( 0.3, 0.33, 0.62 )
	entry.Back:setAlpha( 0.5 )
	entry.Portrait = LUI.UIFixedAspectRatioImage.new( 0, 0, 1 * scale * K, 39 * scale * K, 0, 0, 1 * scale * K, 42.5 * scale * K )
	entry.Cut:addElement( entry.Portrait )
	entry.Fade = Image( entry, @"enh_bo3_portrait_fade", 0, 45 * scale, 10.75 * scale + over, 57.75 * scale + over )
	if big then
		entry.Glow = Image( entry, GLOW, 14, 127, 2, 50, ADD )
		entry.Glow:setAlpha( 0.5 )
		entry.Label = Text( entry, NUMBER_FONT, @"lui_alignment_left", 46, 146, 7.5, 44.5 )
		entry.Bold = Text( entry, NUMBER_FONT, @"lui_alignment_left", 46.5, 146.5, 7.5, 44.5 )
	else
		entry.Glow = Image( entry, GLOW, 9, 80, 0, 34.5, ADD )
		entry.Glow:setAlpha( 0.34 )
		entry.Label = Text( entry, NUMBER_FONT, @"lui_alignment_left", 30, 110, 2.25, 30.25 )
		entry.Bold = Text( entry, NUMBER_FONT, @"lui_alignment_left", 30.4, 110.4, 2.25, 30.25 )
	end

	local function Watch( field, update )
		if players then
			entry:subscribeToModel( players:create( field ), update )
		else
			entry:subscribeToGlobalModel( controller, "PlayerListZM", index .. "." .. field, update )
		end
	end

	Watch( "clientNum", function ( model )
		local client = Number( model )
		if client ~= nil then
			entry.Label:setRGB( ZombieClientScoreboardColor( client ) )
			entry.Bold:setRGB( ZombieClientScoreboardColor( client ) )
			entry.Glow:setRGB( ZombieClientScoreboardGlowColor( client ) )
		end
	end )
	Watch( "playerScore", function ( model )
		local score = Value( model )
		if score ~= nil then
			entry.Label:setText( tostring( score ) )
			entry.Bold:setText( tostring( score ) )
			local digits = string.len( tostring( score ) )
			if big then
				Place( entry.Glow, 14, math.max( 78, 127 + ( digits - 4 ) * 9.7 ), 2, 50 )
			else
				Place( entry.Glow, 9, math.max( 50, 80 + ( digits - 4 ) * 7.4 ), 0, 34.5 )
			end
		end
	end )
	Watch( "zombiePlayerIcon", function ( model )
		local icon = Value( model )
		if icon ~= nil then
			entry.Portrait:setImage( RegisterImage( icon ) )
		end
	end )
	if big then
		entry:setAlpha( 1 )
	else
		Watch( "playerScoreShown", function ( model )
			local shown = Value( model )
			entry:setAlpha( shown ~= nil and shown ~= 0 and shown ~= false and 1 or 0 )
		end )
	end
	return entry
end

local function NewScores( root, controller )
	local scores = LUI.UIElement.new( 0, 0, 30 * K, 164 * K, 1, 1, -256 * K, -128 * K )
	scores:setYRot( 30 )
	root:addElement( scores )

	scores.Self = NewScore( scores, controller, 0, 0, 70, true )
	scores.Second = NewScore( scores, controller, 1, 16.28, 52.12 - OTHERS_UP[1], false )
	scores.Third = NewScore( scores, controller, 2, 16.28, 26.12 - OTHERS_UP[2], false )
	scores.Fourth = NewScore( scores, controller, 3, 16.28, 0 - OTHERS_UP[3], false )
	return scores
end

-- with more than four players (MorePlayersHud.Lua): everyone else's entries, its own
CoD.EnhBO3Score = function ( scores, controller, players )
	return NewScore( scores, controller, 0, 16.28, 0, false, players )
end

CoD.EnhBO3HideScores = function ( scores )
	Hide( scores.Second )
	Hide( scores.Third )
	Hide( scores.Fourth )
end

-- a row's place and where its points fly off from (they're in the score's container, flat)
CoD.EnhBO3PlaceScore = function ( entry, points, column, row )
	local scale = 28 / 45
	local left, top = 16.28 + column * 92, 46.12 - row * 31
	Place( entry, left, left + 134 * scale, top, top + 58 * scale )
	if points then
		local x, y = ( 75.72 + left ) * K - 8, 446 + ( top - 274.87 ) * K
		points:setLeftRight( 0, 0, x, x + 128 )
		points:setTopBottom( 0, 0, y, y + 99 )
		points:setScale( 0.75, 0.75 )
	end
end

local DIGITS = { "Zero", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine" }
local DIGIT_IMAGES = {
	@"enh_bo3_rnd_nmbr0", @"enh_bo3_rnd_nmbr1", @"enh_bo3_rnd_nmbr2", @"enh_bo3_rnd_nmbr3", @"enh_bo3_rnd_nmbr4",
	@"enh_bo3_rnd_nmbr5", @"enh_bo3_rnd_nmbr6", @"enh_bo3_rnd_nmbr7", @"enh_bo3_rnd_nmbr8", @"enh_bo3_rnd_nmbr9"
}
local MARKS = { "Mrk1Def", "Mrk2Def", "Mrk3Def", "Mrk4Def", "Mrk5Def" }
local MARK_IMAGES = { @"enh_bo3_rnd_mrk1", @"enh_bo3_rnd_mrk2", @"enh_bo3_rnd_mrk3", @"enh_bo3_rnd_mrk4", @"enh_bo3_rnd_mrk5" }
local DIGIT_WIDGETS = { "ZmRndDigitWidget", "ZmRndDigitWidget0", "ZmRndDigitWidget1" }

local function StyleRounds( Rounds )
	local round = Rounds.ZmRnd
	if round == nil then
		return
	end
	for index = 1, #MARKS do
		if round[MARKS[index]] then
			round[MARKS[index]]:setImage( RegisterImage( MARK_IMAGES[index] ) )
		end
	end
	local digits = round.RndDigits and round.RndDigits.DigitsInt
	for index = 1, #DIGIT_WIDGETS do
		local widget = digits and digits[DIGIT_WIDGETS[index]]
		for digit = 1, widget and #DIGITS or 0 do
			if widget[DIGITS[digit]] then
				widget[DIGITS[digit]]:setImage( RegisterImage( DIGIT_IMAGES[digit] ) )
			end
		end
	end
end

-- the points that fly off a score: BO3's font (each one is a new element)
local function StylePoints()
	local class = CoD.ZMScr_PlusPoints
	if class == nil or class.bo3Styled then
		return
	end
	class.bo3Styled = true
	local new = class.new
	class.new = function ( ... )
		local element = new( ... )
		if CoD.EnhHudStyle() == 2 then
			element.Label1:setTTF( NUMBER_FONT )
			element.Label2:setTTF( NUMBER_FONT )
		end
		return element
	end
end

------------------------ power-up plaque

local function NewNotification( root, hud, controller )
	local notif = LUI.UIElement.new( 0.5, 0.5, -156 * K, 156 * K, 0, 0, -6 * K, 247 * K )
	notif:setScale( 0.75, 0.75 )
	root:addElement( notif )

	notif.Back = Image( notif, @"enh_bo3_notif_back", 32, 280, 5, 253 )
	notif.Plaque = Image( notif, @"uie_t7_zm_hud_notif_factory", 33, 281, 13, 221 )
	notif.Glow = Image( notif, @"enh_bo3_glowfilm", -49, 361, 18.5, 258.5, ADD )
	Tint( notif.Glow, 0, 0.42, 1 )
	notif.TitleGlow = Image( notif, GLOW, 30, 280, 104.75, 170.5, ADD )
	Tint( notif.TitleGlow, 0, 0.39, 1 )
	notif.Flicker = Image( notif, @"enh_bo3_notif_txtbacking", 52, 243, 111, 160, @"uie_tile_scroll" )
	Tint( notif.Flicker, 0, 0.61, 1 )
	notif.Flicker:setShaderVector( 0, 1.71, 1, 0, 0 )
	notif.Flicker:setShaderVector( 1, 0, 100, 0, 0 )
	notif.TitleShade = Text( notif, TitleFont(), @"lui_alignment_center", -242.8, 557.2, 146.13, 184.13 )
	notif.TitleShade:setRGB( 0, 0.58, 1 )
	notif.Title = Text( notif, TitleFont(), @"lui_alignment_center", -244, 556, 146.13, 184.13 )
	notif.Title:setRGB( 0.62, 0.96, 0.99 )
	notif.Streak = Image( notif, @"uie_t7_zm_hud_notif_txtstreak", -63.65, 375.34, 146.25, 180.75, ADD )
	notif.Top = Lightning( notif, 110.67, 200.67, 8.5, 176.5 )
	notif.Left = Lightning( notif, 35.74, 125.74, 62.25, 230.25 )
	notif.Left:setZRot( 40 )
	notif.Left:setScale( 0.7, 0.7 )
	notif.Right = Lightning( notif, 186, 276, 60.5, 228.5 )
	notif.Right:setZRot( -40 )
	notif.Right:setScale( 0.7, 0.7 )

	notif.Sides = {}
	if CoD.ZmAmmo_ParticleFX then
		local SIDES = { { -17.74, 132.89, 0 }, { -17.74, 130.5, 0 }, { 204.52, 129, 180 }, { 204.52, 126.6, 180 } }
		for index = 1, #SIDES do
			local side = SIDES[index]
			local particles = CoD.ZmAmmo_ParticleFX.new( hud, controller, 0, 0, side[1] * K, ( side[1] + 143.48 ) * K, 0, 0, side[2] * K, ( side[2] + 74.6 ) * K )
			particles:setZRot( side[3] )
			particles:setRFTMaterial( LUI.UIImage.GetCachedMaterial( ADD ) )
			notif:addElement( particles )
			notif.Sides[index] = particles
		end
	end

	local PIECES = { "Back", "Plaque", "Glow", "TitleGlow", "Flicker", "TitleShade", "Title", "Streak" }
	for index = 1, #PIECES do
		notif[PIECES[index]]:setAlpha( 0 )
	end
	for index = 1, #notif.Sides do
		notif.Sides[index]:setAlpha( 0 )
	end

	local queue = {}
	local playing = false
	local PlayNext = nil

	local function Show( title )
		playing = true
		notif.Title:setText( title )
		notif.TitleShade:setText( title )

		Play( notif.Back, {
			function ( element )
				element:setAlpha( 0 )
				element:setZRot( -10 )
			end,
			{ 100 },
			{ 310, function ( element )
				element:setAlpha( 1 )
				element:setZRot( -7.78 )
			end },
			{ 1879, function ( element ) element:setZRot( 5.7 ) end },
			{ 600, function ( element )
				element:setAlpha( 0 )
				element:setZRot( 10 )
			end }
		} )
		Play( notif.Plaque, { Alpha( 0 ), { 140 }, { 290, Alpha( 1 ) }, { 1970 }, { 679, Alpha( 0 ) } } )
		Play( notif.Glow, { Alpha( 0 ), { 140, Alpha( 1 ), BOUNCE }, { 2359 }, { 799, Alpha( 0 ) } } )
		Play( notif.TitleGlow, { Alpha( 0 ), { 259, Alpha( 0.43 ), BOUNCE }, { 2240 }, { 869, Alpha( 0 ), BOUNCE } } )
		Play( notif.Flicker, { Alpha( 0 ), { 259, Alpha( 0.5 ), BOUNCE }, { 2240 }, { 869, Alpha( 0 ), BOUNCE } } )
		Play( notif.TitleShade, { Alpha( 0 ), { 259, Alpha( 0.5 ), BOUNCE }, { 2240 }, { 869, Alpha( 0 ), BOUNCE } } )
		Play( notif.Title, { Alpha( 0 ), { 259, Alpha( 1 ), BOUNCE }, { 2240 }, { 869, Alpha( 0 ), BOUNCE } } )
		Play( notif.Streak, {
			function ( element )
				Tint( element, 0, 0.53, 1 )
				element:setAlpha( 0.36 )
			end,
			{ 39, Alpha( 1 ) },
			{ 609, Alpha( 0 ), BOUNCE }
		} )
		Play( notif.Top, { Alpha( 0 ), { 300, Alpha( 1 ) }, { 2360 }, { 439, Alpha( 0 ) } } )
		Play( notif.Left, { Alpha( 0 ), { 300, Alpha( 1 ) }, { 2360 }, { 439, Alpha( 0 ) } } )
		Play( notif.Right, { Alpha( 0 ), { 300, Alpha( 1 ) }, { 2360 }, { 439, Alpha( 0 ) } } )
		for index = 1, #notif.Sides do
			Play( notif.Sides[index], { Alpha( 1 ), { 2930 }, { 439, Alpha( 0 ) } } )
		end
		notif:addElement( LUI.UITimer.new( 3400, "bo3_notification_over", true, notif ) )
	end

	PlayNext = function ()
		playing = false
		if #queue > 0 then
			Show( table.remove( queue, 1 ) )
		end
	end
	notif:registerEventHandler( "bo3_notification_over", function ( element, event )
		PlayNext()
	end )

	notif.Append = function ( title )
		if playing then
			if #queue < 4 then
				queue[#queue + 1] = title
			end
		else
			Show( title )
		end
	end
	return notif
end

-- the power-ups' notifications, the others (elixirs, trials, callings) stay BO4's
local function TakeNotifications( container, notif )
	if container == nil or container.bo3Taken then
		return
	end
	container.bo3Taken = true
	local append = container.appendNotification
	container.appendNotification = function ( element, notification )
		local clip = notification.clip
		if type( clip ) == "string" and string.sub( clip, 1, 18 ) == "TextandImageBasic_" and notification.title then
			notif.Append( notification.title )
			return
		end
		return append( element, notification )
	end
end

------------------------ the elixir slots

-- BO4's column, its icons above the dpad where BO3 shows the gum in use
local function PlaceElixirs( SafeArea )
	local AmmoPC = SafeArea.AmmoPC
	local ZmAmmo = AmmoPC.ZmAmmo
	local carousel = ZmAmmo.ZmAmmoProp0.ZmAmmoBGBCarouselFactory
	local buttons = carousel.PCButtons

	local right, down = 121 * ( 1 - SIZE ), 310 * ( 1 - SIZE )
	AmmoPC:setLeftRight( 1, 1, -649.5 + right, -139.5 + right )
	AmmoPC:setTopBottom( 1, 1, -567 + down, -219 + down )
	Pin( ZmAmmo )

	if buttons then
		local SLOTS = { "First", "Second", "Third", "Fourth" }
		for index = 1, #SLOTS do
			local slot = SLOTS[index]
			local FRAME = { slot .. "ElixirBG", slot .. "ElixirBGWipe", slot .. "ElixirFrame" }
			for piece = 1, #FRAME do
				if buttons[FRAME[piece]] then
					buttons[FRAME[piece]]:setScale( 0, 0 )
				end
			end
			if buttons[slot .. "BGBKeybind"] then
				buttons[slot .. "BGBKeybind"]:setLeftRight( 0.5, 0.5, 55.5, 158.5 )
			end
			local item = buttons[string.lower( slot ) .. "Elixir"]
			if item and item.RingTimer then
				item.RingTimer:setRGB( 1, 0.83, 0.2 )
			end
		end
		if buttons.ThirdBGBKeybind2 then
			buttons.ThirdBGBKeybind2:setLeftRight( 0.5, 0.5, 55.5, 158.5 )
		end
	end
end

------------------------

CoD.ApplyBO3Hud = function ( hud, controller )
	local SafeArea = hud.SafeAreaContainer
	local PlayerWidget = SafeArea.PlayerWidget
	local ScorePC = SafeArea.ScorePC
	local Rounds = SafeArea.Rounds
	local rush = CoD.HUDUtility.IsAnyGameType( controller, "zstandard" )
	ReadSize()

	local root = LUI.UIElement.new( 0, 1, 0, 0, 0, 1, 0, 0 )
	SafeArea:addElement( root )
	SafeArea.BO3Hud = root
	SafeArea.EnhStyleHud = root
	root.id = "BO3Hud"

	-- the stock pieces this replaces
	Hide( SafeArea.AmmoWidgetZMContainer )
	Hide( SafeArea.RiotShieldHealth )
	Hide( SafeArea.ZMPerkVaporsContainer )
	Hide( PlayerWidget.Backing )
	Hide( PlayerWidget.BackingBlur )
	Hide( PlayerWidget.headshotBarBacking )
	Hide( PlayerWidget.HealthValue )
	Hide( PlayerWidget.Score )
	Hide( PlayerWidget.ScoreShadow )
	Hide( PlayerWidget.ZMExtraPerkVapors )
	Hide( ScorePC.Listing2 )
	Hide( ScorePC.Listing3 )
	Hide( ScorePC.Listing4 )

	root.Ammo = NewAmmo( root, hud, controller )
	root.Perks = NewPerks( root, controller )
	if not rush then
		root.Scores = NewScores( root, controller )
		-- (MorePlayersHud.Lua's)
		root.ScoreHooks = { New = CoD.EnhBO3Score, Place = CoD.EnhBO3PlaceScore, Hide = CoD.EnhBO3HideScores }
	end
	root.Notification = NewNotification( root, hud, controller )
	TakeNotifications( SafeArea.ZmNotifBGBContainerFactory, root.Notification )
	PlaceElixirs( SafeArea )

	-- the rounds: BO3's chalk, in BO3's corner
	StyleRounds( Rounds )
	Rounds:setLeftRight( 0, 0, -32 * K, 192 * K )
	Rounds:setTopBottom( 1, 1, -174 * K, 18 * K )
	Rounds:setScale( 0.8 * SIZE, 0.8 * SIZE )
	if Rounds.DirectedText then
		Rounds.DirectedText:setTopBottom( 0, 0, 30, 70 )
		Rounds.DirectedBackground:setTopBottom( 0, 0, 20, 70 )
	end

	-- the points that fly off the scores
	StylePoints()
	local POINTS = { { "ZMScrPlusPoints0", 117, 193.75 }, { "ZMScrPlusPoints1", 92, 222.75 + OTHERS_UP[1] }, { "ZMScrPlusPoints2", 92, 248.25 + OTHERS_UP[2] }, { "ZMScrPlusPoints3", 92, 274.4 + OTHERS_UP[3] } }
	for index = 1, #POINTS do
		local points = ScorePC[POINTS[index][1]]
		local left, top = POINTS[index][2] * K - 8, 446 - POINTS[index][3] * K
		points:setLeftRight( 0, 0, left, left + 128 )
		points:setTopBottom( 0, 0, top, top + 99 )
	end

	-- the self revives, a badge under the score
	if PlayerWidget.SelfReviveCounter then
		local x, y = 88 * K - 53, 145 - 135.3 * K
		PlayerWidget.SelfReviveCounter:setLeftRight( 0, 0, x - 42.5, x + 42.5 )
		PlayerWidget.SelfReviveCounter:setTopBottom( 0, 0, y - 22.5, y + 22.5 )
		PlayerWidget.SelfReviveCounter:setScale( 0.6 * SIZE, 0.6 * SIZE )
		Pin( PlayerWidget.SelfReviveCounter )
	end

	-- classic mode's own perks: BO3's icons of them, above the row
	local ClassicPerks = ScorePC.ClassicPerks
	if ClassicPerks then
		if ClassicPerks.JuggImage then
			ClassicPerks.JuggImage:setImage( RegisterImage( @"enh_bo3_perk_jugg" ) )
		end
		if ClassicPerks.SpeedImage then
			ClassicPerks.SpeedImage:setImage( RegisterImage( @"enh_bo3_perk_speed" ) )
		end
		if ClassicPerks.DoubleImage then
			ClassicPerks.DoubleImage:setImage( RegisterImage( @"enh_bo3_perk_double" ) )
		end
	end

	local visible = nil
	local started = false
	local function UpdateVisibility()
		local now = HudVisible( controller )
		if now == visible then
			return
		end
		visible = now

		local PARTS = { root.Ammo, root.Perks, root.Scores }
		for index = 1, 3 do
			if PARTS[index] then
				PARTS[index]:completeAnimation()
				PARTS[index]:beginAnimation( 150 )
				PARTS[index]:setAlpha( now and 1 or 0 )
			end
		end
		if now and not started then
			started = true
			StartAmmo( root.Ammo )
		end
	end

	root.Ammo:setAlpha( 0 )
	root.Perks:setAlpha( 0 )
	if root.Scores then
		root.Scores:setAlpha( 0 )
	end
	WatchVisibility( root, controller, UpdateVisibility )
	UpdateVisibility()

	CoD.EnhModPrintInfo( "Loaded BO3's HUD!" )
end
