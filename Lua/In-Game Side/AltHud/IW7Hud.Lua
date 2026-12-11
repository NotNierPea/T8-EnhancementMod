--[[
      .\hksc.exe '.\Scripts\IW7Hud.Lua' -o 'c:\Program Files (x86)\Call of Duty Black Ops 4\project-bo4\mods\EnhancementModT8\Lua\IW7Hud.luac'
]]

------------------------

if CoD.isFrontend or CoD.isMultiplayer or CoD.isWarzone then
	return
end

CoD.InitEnhLuaFile()

------------------------

-- Infinite Warfare's zombies HUD (Kingslayer Kyle's BO3 mod tools port of it), the alternative HUD's IW style
-- Positions are the port's (1280x720, from the screen's corners): K takes them to BO4's 1920x1080, with the size setting
-- Images and fonts: enh_ff/tools/build_alt_huds.py; the shared helpers are BO3Hud.Lua's (CoD.EnhHudKit)

local STYLE = 4
local K = 1.5
local SIZE = 1
-- the frame the port was made in: BO3 fits its HUD to the 90% safe area, BO4's is the whole screen (1080p)
local MX, MY = 96, 54
-- (the user's: the player widget and the ammo widget in the screen's corners, as far in as each other, the rest in the frame)
-- their gap to the screen's sides (port units: 16 at 1080p)
local GAP = 10.67
-- the score bar's and the ammo bar's bottom above the screen's (port units: 24 at 1080p; the card's art ends ~15 above it)
local BOTTOM = 16
-- how far the port's player widget moves (its units): the big card GAP from the left, its score bar's bottom BOTTOM up
local SCORE_DX, SCORE_DY = 8.56 + GAP, 100 - BOTTOM
-- and its ammo widget: the devil's ring GAP from the right, its ammo bar's bottom level with the score bar's
local AMMO_DX, AMMO_DY = -20.5 - GAP, 79.5 - BOTTOM
-- its numbers, bar and equipment further left of the devil's ring (IW's own HUD: the clip 65 px left of it, the bar
-- ending at it; the port's crowd it, the bar under it)
local AMMO_TEXT = -16

-- a full-screen container moved by x, y (1080p)
local function Shifted( parent, x, y )
	local element = LUI.UIElement.new( 0, 1, x, x, 0, 1, y, y )
	parent:addElement( element )
	return element
end
local BOLD = "enh_iw_blender_bold"
local MEDIUM = "enh_iw_blender_medium"
local CLEAN = "enh_iw_clean"
local ADD = @"ui_add"
local GLOW = @"uie_t7_core_hud_mapwidget_panelglow"
local LOW = { 1, 0.22, 0.22 }

-- BO4's power-up icons and IW's (PowerUpsTimer.Lua draws them)
CoD.EnhStylePowerUps = CoD.EnhStylePowerUps or {}
CoD.EnhStylePowerUps[STYLE] = {
	ui_icon_hud_zb_power_up_insta_kill = @"enh_iw_pu_insta",
	ui_icon_hud_zb_power_up_double_points = @"enh_iw_pu_double",
	ui_icon_hud_zb_power_up_firesale = @"enh_iw_pu_firesale",
	ui_icon_hud_zb_bonfiresale = @"enh_iw_pu_firesale",
	ui_icon_shield_power_up_minigun = @"enh_iw_pu_infinite"
}

------------------------ helpers

local Value, Number, Tint, Play, Stop, Hide, Pin

local function TakeKit()
	local kit = CoD.EnhHudKit
	Value, Number, Tint, Play, Stop, Hide, Pin = kit.Value, kit.Number, kit.Tint, kit.Play, kit.Stop, kit.Hide, kit.Pin
end

local function Alpha( alpha )
	return function ( element )
		element:setAlpha( alpha )
	end
end

local function ReadSize()
	local percent = Engine[@"getdvarint"]( "shield_enh_AltHud_Size" )
	if percent == nil or percent < 50 or percent > 120 then
		percent = 100
	end
	SIZE = percent / 100
	K = 1.5 * SIZE
end

-- IW's words need Latin fonts
local function WordFont( font )
	if CoD.BaseUtility.IsCurrentLanguageAsian() or IsCurrentLanguageTextEqualTo( "arabic" ) or IsCurrentLanguageTextEqualTo( "russian" ) then
		return "notosans_bold"
	end
	return font
end

-- ax, ay: what the numbers are measured from (0 the left / top, 0.5 the middle, 1 the right / bottom)
local function Place( element, ax, ay, left, right, top, bottom )
	element:setLeftRight( ax, ax, left * K, right * K )
	element:setTopBottom( ay, ay, top * K, bottom * K )
end

local function Group( parent, ax, ay, left, right, top, bottom )
	local element = LUI.UIElement.new( ax, ax, left * K, right * K, ay, ay, top * K, bottom * K )
	parent:addElement( element )
	return element
end

local function Image( parent, image, ax, ay, left, right, top, bottom, material )
	local element = LUI.UIImage.new( ax, ax, left * K, right * K, ay, ay, top * K, bottom * K )
	if image then
		element:setImage( RegisterImage( image ) )
	end
	if material then
		element:setMaterial( LUI.UIImage.GetCachedMaterial( material ) )
	end
	parent:addElement( element )
	return element
end

local function Text( parent, font, align, ax, ay, left, right, top, bottom )
	local element = LUI.UIText.new( ax, ax, left * K, right * K, ay, ay, top * K, bottom * K )
	element:setTTF( font )
	element:setAlignment( Enum[@"luialignment"][align] )
	element:setText( "" )
	parent:addElement( element )
	return element
end

-- an image shown up to a fraction of its height from the bottom (the port's wipe)
local function NewFill( parent, image, ax, ay, left, right, top, bottom )
	local fill = Group( parent, ax, ay, left, right, top, bottom )
	fill:setUseStencil( true )
	fill.Image = LUI.UIImage.new( 0, 0, 0, ( right - left ) * K, 1, 1, ( top - bottom ) * K, 0 )
	fill.Image:setImage( RegisterImage( image ) )
	fill:addElement( fill.Image )
	fill.SetFraction = function ( fraction )
		fraction = math.max( 0, math.min( 1, fraction or 0 ) )
		fill:setTopBottom( ay, ay, ( bottom - ( bottom - top ) * fraction ) * K, bottom * K )
	end
	return fill
end

local function Ring( element, material )
	element:setMaterial( LUI.UIImage.GetCachedMaterial( material ) )
	element:setShaderVector( 0, 1, 0, 0, 0 )
	element:setShaderVector( 1, 0.5, 0, 0, 0 )
	element:setShaderVector( 2, 0.5, 0, 0, 0 )
	element:setShaderVector( 3, 0, 0, 0, 0 )
	return element
end

local function Ratio( model )
	local value = Value( model )
	return value ~= nil and tonumber( ( CoD.GetVectorComponentFromString( value, 1 ) ) ) or 0
end

local function IsEmpty( id )
	return id == nil or id == "" or id == @"hash_0"
end

------------------------ ammo

local function SetLow( element, low )
	if low then
		element:setRGB( LOW[1], LOW[2], LOW[3] )
	else
		element:setRGB( 1, 1, 1 )
	end
end

-- an equipment icon and its count left of it
local function NewEquipment( parent, left, countRight )
	local item = Group( parent, 1, 1, 0, 0, 0, 0 )
	item.Icon = Image( item, nil, 1, 1, left, left + 20, -135, -115 )
	item.Icon:setAlpha( 0 )
	item.Count = Text( item, BOLD, @"lui_alignment_right", 1, 1, countRight - 100, countRight, -128, -113 )
	item.Set = function ( image, count )
		if image ~= nil then
			item.Icon:setImage( image )
		end
		item.Icon:setAlpha( image ~= nil and 1 or 0 )
		item.Icon:setRGB( 1, 1, 1 )
		item.Count:setText( image ~= nil and tostring( count or 0 ) or "" )
		if image ~= nil and ( count or 0 ) <= 0 then
			item.Icon:setRGB( 0.4, 0.4, 0.4 )
		end
	end
	return item
end

local function NewAmmo( root, controller )
	local ammo = Shifted( root, ( AMMO_DX + AMMO_TEXT ) * K, AMMO_DY * K )

	ammo.Back = Image( ammo, @"enh_iw_score_bg", 1, 1, -218.5, -90.5, -111.5, -79.5 )
	ammo.Back:setAlpha( 0.5 )
	ammo.Back:setZRot( 180 )

	ammo.Name = Text( ammo, WordFont( BOLD ), @"lui_alignment_right", 1, 1, -900, -122, -208, -193 )
	ammo.Name:subscribeToGlobalModel( controller, "CurrentWeapon", "weaponName", function ( model )
		local name = Value( model )
		if name ~= nil then
			ammo.Name:setText( CoD.BaseUtility.AlreadyLocalized( name ) )
		end
	end )

	ammo.AAT = Image( ammo, @"blacktransparent", 1, 1, -254, -222, -111.5, -79.5 )
	ammo.AAT:setScale( 0.66, 0.66 )
	ammo.AAT:subscribeToGlobalModel( controller, "ZMHud", "aatIcon", function ( model )
		local image = Value( model )
		if image ~= nil then
			ammo.AAT:setImage( RegisterImage( image ) )
		end
	end )

	ammo.Clip = Text( ammo, BOLD, @"lui_alignment_right", 1, 1, -600, -144.5, -111.5, -79.5 )
	ammo.Dual = Text( ammo, BOLD, @"lui_alignment_right", 1, 1, -600, -192, -111.5, -79.5 )
	ammo.Stock = Text( ammo, BOLD, @"lui_alignment_right", 1, 1, -600, -121, -94, -79 )

	-- equipment: BO4's is the lethal, the mod's second one the tactical
	ammo.Lethal = NewEquipment( ammo, -158.5, -122 )
	ammo.Tactical = NewEquipment( ammo, -203.5, -167 )

	local lethal = { image = nil, count = 0 }
	ammo:subscribeToGlobalModel( controller, "LethalOffhands", "0.id", function ( model )
		local id = Value( model )
		lethal.image = not IsEmpty( id ) and GetWeaponGadgetIconAvailable( id ) or nil
		ammo.Lethal.Set( lethal.image, lethal.count )
	end )
	ammo:subscribeToGlobalModel( controller, "LethalOffhands", "0.ammo", function ( model )
		lethal.count = Number( model ) or 0
		ammo.Lethal.Set( lethal.image, lethal.count )
	end )
	ammo:subscribeToGlobalModel( controller, "PerController", "scriptNotify", function ( model )
		if CoD.ModelUtility.IsParamModelEqualToHashString( model, @"shield_enh_equipment" ) then
			local data = CoD.GetScriptNotifyData( model )
			local image = nil
			if data[1] ~= 1000 and CoD.EnhSecondEquipmentImage then
				image = CoD.EnhSecondEquipmentImage( data[1] )
			end
			ammo.Tactical.Set( image, image ~= nil and tonumber( data[2] ) or 0 )
		end
	end )

	-- the numbers (hidden for weapons without ammo)
	local weapon = DataSources.CurrentWeapon.getModel( controller )
	local function UpdateAmmo()
		local uses = CoD.WeaponUtility.CurrentZMWeaponUsesAmmo( controller )
		if CoD.HUDUtility.UsingPlayerGadgetWithBar( controller ) or CoD.HUDUtility.IsCurrentViewmodelWeaponGamemodeHiddenAmmo( controller ) then
			uses = false
		end
		local clip = Value( weapon.ammoInClip )
		if not uses or clip == nil then
			ammo.Clip:setText( "" )
			ammo.Dual:setText( "" )
			ammo.Stock:setText( "" )
			ammo.Back:setAlpha( 0 )
			return
		end
		ammo.Back:setAlpha( 0.5 )
		local clipOnly = CoD.WeaponUtility.CurrentZMWeaponIsClipOnlyAmmo( controller )
		ammo.Clip:setText( tostring( clip ) )
		SetLow( ammo.Clip, IsLowAmmoClip( controller ) or not WeaponHasAmmo( controller ) )
		local dual = Number( weapon.ammoInDWClip )
		if not clipOnly and dual ~= nil and dual >= 0 then
			ammo.Dual:setText( tostring( dual ) )
			SetLow( ammo.Dual, IsLowAmmoDWClip( controller ) )
		else
			ammo.Dual:setText( "" )
		end
		local stock = Value( weapon.ammoStock )
		ammo.Stock:setText( ( not clipOnly and stock ~= nil ) and tostring( stock ) or "" )
	end
	local WEAPON_MODELS = { "ammoInClip", "ammoStock", "ammoInDWClip", "equippedWeaponReference", "viewmodelWeaponName", "weapon", "ammoLow", "weaponHasAmmo", "isClipOnly" }
	for index = 1, #WEAPON_MODELS do
		local model = weapon[WEAPON_MODELS[index]]
		if model then
			ammo.Clip:subscribeToModel( model, UpdateAmmo, false )
		end
	end
	ammo.Clip:subscribeToGlobalModel( controller, "PlayerAbilities", "playerGadget2.state", UpdateAmmo )
	-- firing on empty: the clip swells red (the port's 100 ms) and back
	ammo.Clip:subscribeToGlobalModel( controller, "PerController", "hudItems.pulseNoAmmo", function ()
		Play( ammo.Clip, {
			function ( element )
				Place( element, 1, 1, -600, -144.5, -111.5, -79.5 )
			end,
			{ 100, function ( element )
				Place( element, 1, 1, -600, -144.5, -114.5, -76.5 )
				element:setRGB( LOW[1], LOW[2], LOW[3] )
			end },
			{ 100, function ( element )
				Place( element, 1, 1, -600, -144.5, -111.5, -79.5 )
				UpdateAmmo()
			end }
		} )
	end )
	UpdateAmmo()

	return ammo
end

------------------------ the fate card: the specialist weapon

-- the fire over a raised card: IW's 4 frames, stepped through
local FIRE = { @"enh_iw_wc_fire0", @"enh_iw_wc_fire1", @"enh_iw_wc_fire2", @"enh_iw_wc_fire3" }

local function NewFire( parent )
	local fire = Group( parent, 1, 1, -127, 23, -363, -223 )
	fire:setZRot( 3 )
	fire.Frames = {}
	for index = 1, #FIRE do
		fire.Frames[index] = Image( fire, FIRE[index], 0, 0, 0, 150, 0, 140 )
		fire.Frames[index]:setRGB( 1, 0.75, 0.55 )
		fire.Frames[index]:setAlpha( index == 1 and 1 or 0 )
	end
	local frame = 1
	fire:registerEventHandler( "iw7_fire_step", function ( element, event )
		fire.Frames[frame]:setAlpha( 0 )
		frame = frame % 4 + 1
		fire.Frames[frame]:setAlpha( 1 )
	end )
	fire:addElement( LUI.UITimer.new( 90, "iw7_fire_step", false, fire ) )
	fire:setAlpha( 0 )
	return fire
end

local function NewCard( root, controller )
	local card = Shifted( root, AMMO_DX * K, AMMO_DY * K )

	-- the deck fanned out behind
	local FAN = { -30, -22.5, -15, -7.5 }
	for index = 1, #FAN do
		local back = Image( card, @"enh_iw_wc_fan", 1, 1, -110, 11, -216, -36 )
		back:setRGB( 0.66, 0.66, 0.66 )
		back:setScale( 0.92, 0.92 )
		back:setZRot( FAN[index] )
	end

	card.Fire = NewFire( card )
	card.Front = Group( card, 1, 1, 0, 0, 0, 0 )
	card.Base = Image( card.Front, @"enh_iw_wc_card", 1, 1, -110, 11, -223, -23 )
	card.Base:setZRot( 3 )
	card.Picture = Image( card.Front, nil, 1, 1, -83, -18, -193, -128, @"uie_saturation_normal" )
	card.Picture:setShaderVector( 0, 0.5, 0, 0, 0 )
	card.Picture:setZRot( 3 )
	card.Picture:setScale( 1.3, 1.3 )
	card.Picture:setAlpha( 0 )

	local triangle = Image( card, @"enh_iw_wc_triangle", 1, 1, -147.5, 56, -198, -38 )
	triangle:setRGB( 0.1, 0.1, 0.1 )
	triangle:setZRot( 180 )
	local circle = Image( card, @"enh_iw_wc_circle", 1, 1, -118.5, 20.5, -196, -78.5 )
	circle:setRGB( 0.1, 0.1, 0.1 )
	card.Meter = Ring( Image( card, @"enh_iw_wc_glow_ring", 1, 1, -118.5, 20.5, -196, -78.5 ), @"uie_clock_add" )
	Image( card, @"enh_iw_wc_hoop", 1, 1, -118.5, 20.5, -196, -78.5 )
	Image( card, @"enh_iw_wc_hoop", 1, 1, -118.5, 20.5, -196, -78.5 ):setScale( 0.8, 0.8 )

	card.Jaw = Image( card, @"enh_iw_wc_devil_bottom", 1, 1, -106.5, 7.5, -153.5, -55 )
	card.Head = Image( card, @"enh_iw_wc_devil_top", 1, 1, -108.5, 5.5, -194, -95.5 )
	card.Sad = Image( card, @"enh_iw_wc_devil_sad", 1, 1, -120, 20, -195, -66 )
	card.Sad:setAlpha( 0 )

	-- (the user's: the card is the specialist weapon's, not the elixirs') its icon on the card, its charge round the
	-- devil; up in its fire while it's ready or in use, down in the corner while it charges (the devil sad)
	local abilities = DataSources.PlayerAbilities.getModel( controller )
	local states = Enum[@"weapongadgetstates"]
	local raised, wasReady = nil, nil
	local function Update()
		local gadget = abilities and abilities.playerGadget2
		local id = gadget and Value( gadget.id )
		local state = gadget and Value( gadget.state )
		local hidden = IsEmpty( id ) or state == states[@"player_ability_state_hidden"]
		local ratio = hidden and 0 or math.max( 0, math.min( 1, Ratio( gadget.powerRatio ) ) )
		local inUse = not hidden and state == states[@"player_ability_state_inuse"]
		local ready = not hidden and not inUse and ratio >= 1 and state ~= states[@"player_ability_state_charging"]
		local lit = ready or inUse

		-- (the port's half-saturated picture, grey while it charges)
		card.Picture:setAlpha( hidden and 0 or 1 )
		card.Picture:setShaderVector( 0, lit and 0.5 or 0, 0, 0, 0 )
		local light = lit and 1 or 0.6
		card.Picture:setRGB( light, light, light )

		card.Meter:beginAnimation( 400 )
		card.Meter:setShaderVector( 0, ratio, 0, 0, 0 )
		if ready then
			card.Meter:setRGB( 1, 1, 1 )
			card.Meter:setScale( 1, 1 )
		else
			card.Meter:setRGB( 0.94, 0.61, 0.18 )
			card.Meter:setScale( 0.88, 0.88 )
		end

		card.Sad:setAlpha( lit and 0 or 1 )
		card.Head:setAlpha( lit and 1 or 0 )
		card.Jaw:setAlpha( lit and 1 or 0 )
		if ready and wasReady == false then
			-- the devil talks
			Play( card.Jaw, {
				function ( element ) Place( element, 1, 1, -106.5, 7.5, -153.5, -55 ) end,
				{ 200, function ( element ) Place( element, 1, 1, -106.5, 7.5, -146.5, -44 ) end },
				{ 200, function ( element ) Place( element, 1, 1, -106.5, 7.5, -153.5, -55 ) end }
			} )
		end
		wasReady = ready

		local up = lit
		if up ~= raised then
			local first = raised == nil
			raised = up
			card.raised = up
			if not first and card.OnRaise then
				card.OnRaise( up )
			end
			local function rise( element )
				Place( element, 1, 1, -5, -5, -60, -60 )
			end
			local function rest( element )
				Place( element, 1, 1, 0, 0, 0, 0 )
			end
			if first then
				if up then
					rise( card.Front )
				else
					rest( card.Front )
				end
				card.Fire:setAlpha( up and 1 or 0 )
			elseif up then
				Play( card.Front, { rest, { 500, rise } } )
				Play( card.Fire, { Alpha( 0 ), { 500, Alpha( 0.01 ) }, { 500, Alpha( 1 ) } } )
			else
				Play( card.Front, { rise, { 500, rest } } )
				Play( card.Fire, { Alpha( 1 ), { 500, Alpha( 0 ) } } )
			end
		end
	end
	card:subscribeToGlobalModel( controller, "PlayerAbilities", "playerGadget2.id", function ( model )
		local id = Value( model )
		if not IsEmpty( id ) then
			card.Picture:setImage( GetWeaponGadgetIconAvailable( id ) )
		end
		Update()
	end )
	card:subscribeToGlobalModel( controller, "PlayerAbilities", "playerGadget2.state", Update )
	card:subscribeToGlobalModel( controller, "PlayerAbilities", "playerGadget2.powerRatio", Update )
	Update()
	return card
end

-- BO4's column of elixirs (its keys), placed by its icons: their right side and the last one's bottom (1080p)
-- (measured in game: in its 510 x 348 box the icons' middles are 24.5 right of it, the first 45 down, 77 apart, 32 round)
-- (time: moved there over that many ms)
local function PlaceElixirs( SafeArea, iconRight, bottom, scale, time )
	local AmmoPC = SafeArea.AmmoPC
	if AmmoPC == nil or AmmoPC.ZmAmmo == nil then
		return
	end
	local x, y = iconRight - ( 279.5 + 32 ) * scale, bottom - ( 102 + 32 ) * scale
	local pinned = AmmoPC.enhPinned
	local setLeftRight = pinned and pinned[1] or AmmoPC.setLeftRight
	local setTopBottom = pinned and pinned[2] or AmmoPC.setTopBottom
	if time then
		AmmoPC:beginAnimation( time )
	end
	setLeftRight( AmmoPC, 1, 1, x - 255 - 1920, x + 255 - 1920 )
	setTopBottom( AmmoPC, 1, 1, y - 174 - 1080, y + 174 - 1080 )
	AmmoPC:setScale( scale, scale )
	Pin( AmmoPC )
	Pin( AmmoPC.ZmAmmo )

	local carousel = AmmoPC.ZmAmmo.ZmAmmoProp0 and AmmoPC.ZmAmmo.ZmAmmoProp0.ZmAmmoBGBCarouselFactory
	local buttons = carousel and carousel.PCButtons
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
			local item = buttons[string.lower( slot ) .. "Elixir"]
			if item and item.RingTimer then
				item.RingTimer:setRGB( 0.94, 0.61, 0.18 )
			end
		end
	end
end

------------------------ score

-- the heroes IW has portraits of: its main ones BO4's Primis, "_old" the Ultimis (Classified's, c_t8_zmb_ofc_hero)
local HEROES = { "dempsey", "nikolai", "richtofen", "takeo" }
local PORTRAITS = {
	dempsey = { @"enh_iw_main_dempsey", @"enh_iw_team_dempsey" }, dempsey_old = { @"enh_iw_main_dempsey_old", @"enh_iw_team_dempsey_old" },
	nikolai = { @"enh_iw_main_nikolai", @"enh_iw_team_nikolai" }, nikolai_old = { @"enh_iw_main_nikolai_old", @"enh_iw_team_nikolai_old" },
	richtofen = { @"enh_iw_main_richtofen", @"enh_iw_team_richtofen" }, richtofen_old = { @"enh_iw_main_richtofen_old", @"enh_iw_team_richtofen_old" },
	takeo = { @"enh_iw_main_takeo", @"enh_iw_team_takeo" }, takeo_old = { @"enh_iw_main_takeo_old", @"enh_iw_team_takeo_old" }
}

local function UltimisMap()
	local map = Engine[@"getcurrentmap"]()
	return map == "zm_office" or map == @"zm_office"
end

-- IW's portrait of a character, nil for the others (by its shown name: the roles' asset names are only hashes)
local function IWPortrait( character, big )
	if character == nil or character < 0 then
		return nil
	end
	local ok, info = pcall( CoD.PlayerRoleUtility.GetCachedHeroInfo, Enum[@"emodes"][@"mode_zombies"], character )
	local name = ok and info and info.displayName
	if name == nil then
		return nil
	end
	name = Engine[@"hash_4F9F1239CFD921FE"]( name )
	if type( name ) ~= "string" then
		return nil
	end
	name = string.lower( name )
	for index = 1, #HEROES do
		local hero = HEROES[index]
		if string.find( name, hero, 1, true ) then
			local images = PORTRAITS[UltimisMap() and hero .. "_old" or hero]
			return images[big and 1 or 2]
		end
	end
	return nil
end

-- where the portrait goes on IW's cards (build_alt_huds.py MAIN_INSIDE; the small card's inside its slant)
local CARD_INSIDE = { 14 / 256, 17 / 371, 242 / 256, 357 / 371 }
local TEAM_INSIDE = { 30 / 128, 17 / 128, 94 / 128, 112 / 128 }

-- a player's portrait: IW's for the four heroes, the game's own on an IW card (its back and frame) for the others
local function NewPortrait( entry, big, middle, top, bottom )
	local height = bottom - top
	local width = height * ( big and 256 / 371 or 1 )
	local left, right = middle - width / 2, middle + width / 2
	entry.IW = Image( entry, nil, 0, 1, left, right, top, bottom )
	entry.IW:setAlpha( 0 )
	entry.Card = Group( entry, 0, 1, 0, 0, 0, 0 )
	Image( entry.Card, big and @"enh_iw_card_back" or @"enh_iw_team_back", 0, 1, left, right, top, bottom )
	local inside = big and CARD_INSIDE or TEAM_INSIDE
	entry.Game = LUI.UIFixedAspectRatioImage.new( 0, 0, ( left + width * inside[1] ) * K, ( left + width * inside[3] ) * K, 1, 1, ( top + height * inside[2] ) * K, ( top + height * inside[4] ) * K )
	entry.Card:addElement( entry.Game )
	Image( entry.Card, big and @"enh_iw_card_frame" or @"enh_iw_team_frame", 0, 1, left, right, top, bottom )
	entry.Card:setAlpha( 0 )

	local icon, character = nil, nil
	return function ( newIcon, newCharacter )
		if newIcon ~= nil then
			icon = newIcon
		end
		if newCharacter ~= nil then
			character = newCharacter
		end
		local image = IWPortrait( character, big )
		if image ~= nil then
			entry.IW:setImage( RegisterImage( image ) )
			entry.IW:setAlpha( 1 )
			entry.Card:setAlpha( 0 )
		else
			entry.IW:setAlpha( 0 )
			if icon ~= nil then
				entry.Game:setImage( RegisterImage( icon ) )
			end
			entry.Card:setAlpha( 1 )
		end
	end
end

-- (the port's other players start 20 into the big portrait: these clear it)
local OTHERS_UP = 22

-- (players: a player's own models, without them the engine's list by index)
local function NewScore( parent, controller, index, players )
	local own = index == 0 and players == nil
	local up = own and 0 or OTHERS_UP + 32 * ( index - 1 )
	local entry = Group( parent, 0, 1, 0, 0, -up, -up )
	entry:setAlpha( own and 1 or 0 )

	local Portrait = nil
	if own then
		Portrait = NewPortrait( entry, true, 40, -240.5, -99.75 )
		entry.Back = Image( entry, @"enh_iw_score_bg", 0, 1, 92.5, 188.5, -123.5, -100 )
		entry.Label = Text( entry, BOLD, @"lui_alignment_left", 0, 1, 95.5, 600, -123.5, -100 )
	else
		Portrait = NewPortrait( entry, false, 20, -260, -220 )
		entry.Back = Image( entry, @"enh_iw_score_bg", 0, 1, 40, 95, -240, -225 )
		entry.Label = Text( entry, BOLD, @"lui_alignment_left", 0, 1, 40, 600, -240, -225 )
	end
	entry.Back:setAlpha( 0.5 )

	local function Watch( field, update )
		if players then
			entry:subscribeToModel( players:create( field ), update )
		else
			entry:subscribeToGlobalModel( controller, "PlayerListZM", index .. "." .. field, update )
		end
	end

	local characterModel = nil
	Watch( "clientNum", function ( model )
		local client = Number( model )
		if client == nil or client < 0 then
			return
		end
		-- the client's character: its role
		local root = Engine[@"getmodelforclient"]( client )
		local character = root and root:create( "scoreboard" ):create( "characterIndex" )
		if character ~= nil and character ~= characterModel then
			-- (a client's earlier model may still call: only the latest counts)
			characterModel = character
			entry:subscribeToModel( character, function ( changed )
				if characterModel == character then
					Portrait( nil, Number( changed ) )
				end
			end )
		end
	end )
	Watch( "playerScore", function ( model )
		local score = Value( model )
		if score ~= nil then
			entry.Label:setText( "$ " .. tostring( score ) )
		end
	end )
	Watch( "zombiePlayerIcon", function ( model )
		local icon = Value( model )
		if icon ~= nil then
			Portrait( icon, nil )
		end
	end )
	if not own then
		Watch( "playerScoreShown", function ( model )
			local shown = Value( model )
			entry:setAlpha( shown ~= nil and shown ~= 0 and shown ~= false and 1 or 0 )
		end )
	end
	return entry
end

-- the shield over the portrait's corner, filled to its health
local function AddShield( entry, controller )
	local shield = Group( entry, 0, 1, 0, 0, 0, 0 )
	shield.Outline = Image( shield, @"enh_t6_emblem", 0, 1, -9.5, 15.5, -129.75, -104.75 )
	shield.Outline:setRGB( 0, 0, 0 )
	shield.Outline:setScale( 1.1, 1.1 )
	shield.Fill = NewFill( shield, @"enh_t6_emblem", 0, 1, -9.5, 15.5, -129.75, -104.75 )
	shield:setAlpha( 0 )
	shield:subscribeToGlobalModel( controller, "ZMInventoryPersonal", "shield_health", function ( model )
		local health = Ratio( model )
		shield.Fill.SetFraction( health )
		shield:setAlpha( health > 0 and 1 or 0 )
	end )
	entry.Shield = shield
end

local function NewScores( root, controller )
	local scores = Shifted( root, SCORE_DX * K, SCORE_DY * K )
	scores.Entries = {}
	-- (the others first: the first of them overlaps the top of the big portrait, drawn under it)
	for index = 3, 0, -1 do
		scores.Entries[index + 1] = NewScore( scores, controller, index )
	end
	AddShield( scores.Entries[1], controller )
	return scores
end

-- the port's points (Kyle's IW7PlusPoints): a dark box with the number, falling 100 onto the score bar a little to a side
local POINTS_X, POINTS_FROM, POINTS_TO = 145.8, -213.1, -113.1

local function PopPoints( entry, score )
	if score == 0 or score < -10000 or score > 10000 then
		return
	end
	-- (each closed at its animation's end; at most 8 at once, the oldest goes)
	entry.iw7Pops = entry.iw7Pops or {}
	if #entry.iw7Pops >= 8 then
		table.remove( entry.iw7Pops, 1 ):close()
	end
	local text = score > 0 and "+" .. score or tostring( score )
	local half = math.max( 18.75, #text * 4.7 + 3 )
	local function At( x, middle )
		return function ( element )
			Place( element, 0, 1, x - half, x + half, middle - 9.375, middle + 9.375 )
		end
	end
	local pop = Group( entry, 0, 1, 0, 0, 0, 0 )
	table.insert( entry.iw7Pops, pop )
	local back = LUI.UIImage.new( 0, 1, 0, 0, 0, 1, 0, 0 )
	back:setImage( RegisterImage( @"enh_iw_square" ) )
	if score > 0 then
		back:setRGB( 0, 0, 0 )
	else
		back:setRGB( LOW[1], LOW[2], LOW[3] )
	end
	back:setAlpha( 0.5 )
	pop:addElement( back )
	local label = LUI.UIText.new( 0, 1, 0, 0, 0, 1, 0, 0 )
	label:setTTF( MEDIUM )
	label:setAlignment( Enum[@"luialignment"][@"lui_alignment_center"] )
	label:setText( text )
	pop:addElement( label )

	local side = math.random( 1, 40 ) * ( math.random( 1, 2 ) == 1 and -1 or 1 )
	Play( pop, {
		function ( element )
			At( POINTS_X, POINTS_FROM )( element )
			element:setAlpha( 0 )
		end,
		{ 100, Alpha( 1 ) },
		{ 250, At( POINTS_X + side, POINTS_TO ) },
		{ 100, Alpha( 0 ) }
	}, false, function ( element )
		for index = #entry.iw7Pops, 1, -1 do
			if entry.iw7Pops[index] == element then
				table.remove( entry.iw7Pops, index )
			end
		end
		element:close()
	end )
end

-- BO4's points, the IW style's instead: the player's own drawn by PopPoints, none for the others (the port's)
local function TakePoints()
	local util = CoD.HUDUtility
	if util == nil or util.iw7Points then
		return
	end
	util.iw7Points = true
	local emit = util.ZMScrEmitPoints
	util.ZMScrEmitPoints = function ( element, score, ... )
		if CoD.EnhHudStyle() == STYLE then
			if element and element.IW7Emit then
				element.IW7Emit( score )
			end
			return
		end
		return emit( element, score, ... )
	end
end

-- with more than four players (MorePlayersHud.Lua): everyone else's rows up from the big portrait, then a column right
local SCORE_HOOKS = {
	New = function ( scores, controller, players )
		return NewScore( scores, controller, 1, players )
	end,
	-- (no points for the others: TakePoints)
	Place = function ( entry, points, column, row )
		local up, left = OTHERS_UP + 32 * row, 130 * column
		Place( entry, 0, 1, left, left, -up, -up )
	end,
	Hide = function ( scores )
		for index = 2, 4 do
			Hide( scores.Entries[index] )
		end
	end
}

------------------------ rounds: the clapboard

local function MapName()
	local ok, name = pcall( CoD.MapUtility.GetInGameLocalizedMapName )
	if not ok or name == nil then
		return ""
	end
	if type( name ) ~= "string" then
		name = Engine[@"hash_4F9F1239CFD921FE"]( name )
	end
	return type( name ) == "string" and string.upper( name ) or ""
end

local function NewRounds( root, controller )
	local rounds = Shifted( root, 0, MY )

	-- in the corner
	local corner = LUI.UIElement.new( 1, 1, -MX, -MX, 0, 0, 0, 0 )
	rounds:addElement( corner )
	corner.Board = Image( corner, @"enh_iw_clap_small", 1, 0, -133, 22, 11, 137 )
	corner.Scene = Text( corner, WordFont( BOLD ), @"lui_alignment_right", 1, 0, -132.5, -62.5, 79, 91 )
	corner.Scene:setText( "SCENE" )
	corner.Number = Text( corner, BOLD, @"lui_alignment_center", 1, 0, -60, -15, 70, 100 )
	rounds.Corner = corner

	-- the clap in the middle when the round changes
	local middle = Group( rounds, 0.5, 0, 0, 0, 0, 0 )
	middle.Arm = Image( middle, @"enh_iw_clap_arm", 0.5, 0, -222, 93, 111, 127 )
	middle.Base = Image( middle, @"enh_iw_clap_base", 0.5, 0, -80, 80, 80, 240 )
	middle.Map = Text( middle, WordFont( CLEAN ), @"lui_alignment_center", 0.5, 0, -80, 80, 180, 195 )
	middle.Map:setRGB( 0.85, 0.16, 0.47 )
	middle.Map:setText( MapName() )
	middle.Scene = Text( middle, WordFont( MEDIUM ), @"lui_alignment_right", 0.5, 0, -80, -6, 140, 164 )
	middle.Scene:setText( "Scene" )
	middle.Number = Text( middle, MEDIUM, @"lui_alignment_left", 0.5, 0, 0, 120, 125, 175 )
	local PIECES = { middle.Arm, middle.Base, middle.Map, middle.Scene, middle.Number }
	for index = 1, #PIECES do
		PIECES[index]:setAlpha( 0 )
	end
	rounds.Middle = middle

	local shown = nil
	rounds:subscribeToGlobalModel( controller, "GameScore", "roundsPlayed", function ( model )
		local played = Number( model )
		if played == nil then
			return
		end
		if CoD.adjustedRoundGlobal ~= nil and CoD.adjustedRoundGlobal > played then
			played = CoD.adjustedRoundGlobal
		end
		local round = played - 1
		if round == shown or round < 1 then
			return
		end
		shown = round
		corner.Number:setText( tostring( round ) )
		middle.Number:setText( tostring( round ) )
		middle.Map:setText( MapName() )

		-- the corner's board goes, the big one claps, the corner's comes back (the port's)
		Play( corner, { Alpha( 1 ), { 1000, Alpha( 0 ) }, { 3000 }, { 1000, Alpha( 1 ) } } )
		Play( middle.Arm, {
			function ( element )
				element:setAlpha( 0 )
				element:setZRot( 0 )
			end,
			{ 2000, Alpha( 1 ) },
			{ 500, function ( element ) element:setZRot( 45 ) end },
			{ 500, function ( element ) element:setZRot( 0 ) end },
			{ 2000, Alpha( 0 ) }
		} )
		for index = 2, #PIECES do
			Play( PIECES[index], { Alpha( 0 ), { 2000, Alpha( 1 ) }, { 1000 }, { 2000, Alpha( 0 ) } } )
		end
	end )
	return rounds
end

------------------------ perks

-- BO4's perk and IW's icon of it (the others keep BO4's)
local PERK_ICONS = {
	{ @"perk_quick_revive", @"enh_iw_perk_revive" },
	{ @"perk_staminup", @"enh_iw_perk_run" },
	{ @"perk_dead_shot", @"enh_iw_perk_deadeye" },
	{ @"perk_additional_primary_weapon", @"enh_iw_perk_more" },
	{ @"perk_widows_wine", @"enh_iw_perk_widow" },
	{ @"perk_electric_cherry", @"enh_iw_perk_zap" },
	{ @"perk_slider", @"enh_iw_perk_boom" }
}

-- (and whether it's IW's: those are slanted and overlap their neighbours)
local function PerkImage( item )
	local offset = Enum[@"statindexoffset"][@"hash_49AF82A21BAD026D"]
	local ref = Engine[@"converttoxhash"]( Engine[@"getitemref"]( item, offset ) )
	for index = 1, #PERK_ICONS do
		if PERK_ICONS[index][1] == ref then
			return RegisterImage( PERK_ICONS[index][2] ), true
		end
	end
	return RegisterImage( GetItemImageFromIndex( offset, item ) ), false
end

local function NewPerk( row )
	local perk = Group( row, 0.5, 1, 0, 42, -54, -12 )
	perk.GlowBlue = Image( perk, GLOW, 0, 0, -10.51, 46.51, -39.85, 72.85, ADD )
	Tint( perk.GlowBlue, 0, 0.61, 1 )
	perk.GlowBlue:setZRot( 90 )
	perk.GlowThin = Image( perk, GLOW, 0, 0, 8.49, 27.51, -39.85, 72.85, ADD )
	Tint( perk.GlowThin, 1, 0.48, 0 )
	perk.GlowThin:setZRot( 90 )
	perk.Icon = Image( perk, nil, 0, 0, 0, 42, 0, 42 )
	perk.GlowOrange = Image( perk, GLOW, 0, 0, -10.51, 46.51, -39.85, 72.85, ADD )
	Tint( perk.GlowOrange, 1, 0.31, 0 )
	perk.GlowOrange:setZRot( 90 )
	perk.Lightning = Image( perk, @"uie_t7_zm_derriese_hud_notification_anim", 0, 0, -60.5, 96.5, -84, 66, @"uie_flipbook" )
	perk.Lightning:setShaderVector( 0, 28, 0, 0, 0 )
	perk.Lightning:setShaderVector( 1, 30, 0, 0, 0 )
	local PIECES = { perk.GlowBlue, perk.GlowThin, perk.Icon, perk.GlowOrange, perk.Lightning }
	for index = 1, #PIECES do
		PIECES[index]:setAlpha( 0 )
	end
	return perk
end

-- the port's intro (BO3's): the icon, blue and orange flashes, lightning
local function PlayNewPerk( perk )
	Play( perk.Icon, { Alpha( 0 ), { 129, Alpha( 1 ) } } )
	Play( perk.GlowBlue, { Alpha( 0 ), { 129, Alpha( 1 ) }, { 30, Alpha( 0.34 ) }, { 30, Alpha( 1 ) }, { 810, Alpha( 0 ) } } )
	Play( perk.GlowThin, { Alpha( 0 ), { 129, Alpha( 0.54 ) }, { 699, Alpha( 0 ) } } )
	Play( perk.GlowOrange, { Alpha( 0 ), { 129, Alpha( 0.24 ) }, { 30, Alpha( 0 ) }, { 30, Alpha( 0.22 ) }, { 639, Alpha( 0 ) } } )
	Play( perk.Lightning, { Alpha( 0 ), { 129, Alpha( 1 ) }, { 870, Alpha( 0 ) } } )
end

-- in the bottom's middle, a row (the port's 26 apart and 8 between: the slanted icons overlap)
local function NewPerks( root, controller )
	local row = Shifted( root, 0, -MY )

	local items = DataSources.HUDItems.getModel( controller )
	local states = CoD.ZMPerkUtility.PerkVaporStates
	local perks = {}
	local bought = 0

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
					local image, iw = PerkImage( item )
					perk.Icon:setImage( image )
					perk.iw = iw
				end
				if not perk.order then
					bought = bought + 1
					perk.order = bought
					PlayNewPerk( perk )
				end
				-- paused: blinks out (the port's), stays dark
				local dark = state == states.COOLING_DOWN and 0.35 or 1
				perk.Icon:setRGB( dark, dark, dark )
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
		-- (the port's 34 between IW's icons, BO4's round ones their own width apart)
		local width = 0
		for index = 1, #shown do
			shown[index].step = ( shown[index].iw and ( index == #shown or shown[index + 1].iw ) ) and 34 or 44
			width = width + ( index < #shown and shown[index].step or 42 )
		end
		local left = -width / 2
		for index = 1, #shown do
			Place( shown[index], 0.5, 1, left, left + 42, -54, -12 )
			left = left + shown[index].step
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

------------------------ power-up notices

-- a power-up's IW picture, by its name (BO4's notice has only its title)
local NOTICE_IMAGES = {
	{ "insta", @"enh_iw_pu_insta" }, { "double", @"enh_iw_pu_double" }, { "fire sale", @"enh_iw_pu_firesale" },
	{ "max ammo", @"enh_iw_pu_maxammo" }, { "nuke", @"enh_iw_pu_nuke" }, { "kaboom", @"enh_iw_pu_nuke" },
	{ "carpenter", @"enh_iw_pu_carpenter" }, { "death machine", @"enh_iw_pu_infinite" }, { "perk", @"enh_iw_pu_upgrade" }
}

local function NoticeImage( title )
	if type( title ) ~= "string" then
		return nil
	end
	local lower = string.lower( title )
	for index = 1, #NOTICE_IMAGES do
		if string.find( lower, NOTICE_IMAGES[index][1], 1, true ) then
			return NOTICE_IMAGES[index][2]
		end
	end
	return nil
end

local function NewNotification( root )
	local notif = Shifted( root, 0, MY )

	notif.Circle = Image( notif, @"enh_iw_spinner", 0.5, 0, -200, 200, 35, 435 )
	notif.Circle:setScale( 0.4, 0.4 )
	notif.Glow1 = Image( notif, @"enh_iw_pu_glow", 0.5, 0, -200, 200, 35, 435 )
	notif.Glow2 = Image( notif, @"enh_iw_pu_glow", 0.5, 0, -200, 200, 35, 435 )
	notif.Image = Image( notif, nil, 0.5, 0, -200, 200, 35, 435 )
	notif.Title = Text( notif, WordFont( BOLD ), @"lui_alignment_center", 0.5, 0, -400, 400, 350, 380 )
	local PIECES = { notif.Circle, notif.Glow1, notif.Glow2, notif.Image, notif.Title }
	for index = 1, #PIECES do
		PIECES[index]:setAlpha( 0 )
	end

	local queue = {}
	local playing = false

	local function Show( title )
		playing = true
		notif.Title:setText( string.upper( title ) )
		local image = NoticeImage( title )
		if image then
			notif.Image:setImage( RegisterImage( image ) )
		end

		-- the picture shrinks and flies to the round's corner
		Play( notif.Image, {
			function ( element )
				element:setAlpha( 0 )
				element:setScale( 0.6, 0.6 )
				Place( element, 0.5, 0, -200, 200, 35, 435 )
			end,
			{ 500, Alpha( image and 1 or 0 ) },
			{ 500, function ( element ) element:setScale( 0.17, 0.17 ) end },
			{ 500, function ( element ) Place( element, 0.5, 0, 420, 820, -167.5, 232.5 ) end },
			{ 1000, Alpha( 0 ) }
		} )
		Play( notif.Glow2, {
			function ( element )
				element:setAlpha( 0 )
				element:setScale( 1, 1 )
			end,
			{ 500, Alpha( 1 ) },
			{ 500, function ( element ) element:setScale( 0.5, 0.5 ) end },
			{ 1000, Alpha( 0 ) }
		} )
		for index = 1, 3 do
			Play( ( { notif.Title, notif.Glow1, notif.Circle } )[index], { Alpha( 0 ), { 1000, Alpha( 1 ) }, { 1000, Alpha( 0 ) } } )
		end
		notif:addElement( LUI.UITimer.new( 2500, "iw7_notification_over", true, notif ) )
	end

	notif:registerEventHandler( "iw7_notification_over", function ( element, event )
		playing = false
		if #queue > 0 then
			Show( table.remove( queue, 1 ) )
		end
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

-- the power-ups' notices (the others, elixirs, trials, callings, stay BO4's)
local function TakeNotifications( container, notif )
	if container == nil or container.iw7Taken then
		return
	end
	container.iw7Taken = true
	local append = container.appendNotification
	container.appendNotification = function ( element, notification )
		local clip = notification.clip
		if type( clip ) == "string" and string.sub( clip, 1, 18 ) == "TextandImageBasic_" and type( notification.title ) == "string" then
			notif.Append( notification.title )
			return
		end
		return append( element, notification )
	end
end

------------------------

CoD.ApplyIW7Hud = function ( hud, controller )
	TakeKit()
	ReadSize()

	local SafeArea = hud.SafeAreaContainer
	local PlayerWidget = SafeArea.PlayerWidget
	local ScorePC = SafeArea.ScorePC
	local Rounds = SafeArea.Rounds
	local rush = CoD.HUDUtility.IsAnyGameType( controller, "zstandard" )

	local root = LUI.UIElement.new( 0, 1, 0, 0, 0, 1, 0, 0 )
	SafeArea:addElement( root )
	SafeArea.IW7Hud = root
	SafeArea.EnhStyleHud = root
	root.id = "IW7Hud"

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
	if Rounds then
		Hide( Rounds.ZmRnd )
	end

	root.Perks = NewPerks( root, controller )
	root.Card = NewCard( root, controller )
	root.Ammo = NewAmmo( root, controller )
	if not rush then
		root.Scores = NewScores( root, controller )
		root.ScoreHooks = SCORE_HOOKS
	end
	root.Rounds = NewRounds( root, controller )
	root.Notification = NewNotification( root )
	TakeNotifications( SafeArea.ZmNotifBGBContainerFactory, root.Notification )
	-- over the card (the user's): right above it while it rests, above its fire while it's up (the specialist ready),
	-- moving with it (always above the fire, they were far out from the resting card)
	local elixirs = 0.8 * SIZE
	local function PlaceColumn( up, time )
		local above = up and 363 or 223
		PlaceElixirs( SafeArea, 1920 + ( AMMO_DX - 49.5 ) * K + 32 * elixirs, 1080 + ( AMMO_DY - above ) * K - 8 * SIZE, elixirs, time )
	end
	root.Card.OnRaise = function ( up )
		PlaceColumn( up, 500 )
	end
	PlaceColumn( root.Card.raised )

	-- the directed mode's text and the rampage's flames (Rounds' 135, 180): on the corner's clapboard
	if Rounds then
		local left, top = -MX - 55.5 * K - 135, MY + 74 * K - 180
		Rounds:setLeftRight( 1, 1, left, left + 336 )
		Rounds:setTopBottom( 0, 0, top, top + 300 )
		Pin( Rounds )
		if Rounds.DirectedText then
			local below = 63 * K + 180
			Rounds.DirectedText:setLeftRight( 0, 0, 40, 240 )
			Rounds.DirectedText:setTopBottom( 0, 0, below + 10, below + 50 )
			Rounds.DirectedBackground:setLeftRight( 0, 0, 20, 260 )
			Rounds.DirectedBackground:setTopBottom( 0, 0, below, below + 50 )
		end
	end

	-- the points off the player's own score
	TakePoints()
	local own = root.Scores and root.Scores.Entries[1]
	if own and ScorePC.ZMScrPlusPoints0 then
		ScorePC.ZMScrPlusPoints0.IW7Emit = function ( score )
			PopPoints( own, score )
		end
	end

	-- the self revives, a badge right of the score
	if PlayerWidget.SelfReviveCounter then
		local x, y = ( SCORE_DX + 205 ) * K - 53, 145 - ( 112 - SCORE_DY ) * K
		PlayerWidget.SelfReviveCounter:setLeftRight( 0, 0, x - 42.5, x + 42.5 )
		PlayerWidget.SelfReviveCounter:setTopBottom( 0, 0, y - 22.5, y + 22.5 )
		PlayerWidget.SelfReviveCounter:setScale( 0.6 * SIZE, 0.6 * SIZE )
		Pin( PlayerWidget.SelfReviveCounter )
	end

	-- classic mode's own perks: IW's icons of them
	local ClassicPerks = ScorePC.ClassicPerks
	if ClassicPerks then
		local CLASSIC = { JuggImage = @"enh_iw_perk_tough", SpeedImage = @"enh_iw_perk_flash", DoubleImage = @"enh_iw_perk_ratatat" }
		for key, image in pairs( CLASSIC ) do
			if ClassicPerks[key] then
				ClassicPerks[key]:setImage( RegisterImage( image ) )
			end
		end
	end

	-- shown with the HUD (the port's 300 ms fade)
	local PARTS = { root.Ammo, root.Card, root.Perks, root.Rounds, root.Scores }
	local visible = nil
	local function UpdateVisibility()
		local now = CoD.EnhHudVisible( controller )
		if now == visible then
			return
		end
		visible = now
		for index = 1, #PARTS do
			if PARTS[index] then
				PARTS[index]:completeAnimation()
				PARTS[index]:beginAnimation( 300 )
				PARTS[index]:setAlpha( now and 1 or 0 )
			end
		end
	end
	for index = 1, #PARTS do
		if PARTS[index] then
			PARTS[index]:setAlpha( 0 )
		end
	end
	CoD.EnhWatchHudVisible( root, controller, UpdateVisibility )
	UpdateVisibility()

	CoD.EnhModPrintInfo( "Loaded Infinite Warfare's HUD!" )
end
