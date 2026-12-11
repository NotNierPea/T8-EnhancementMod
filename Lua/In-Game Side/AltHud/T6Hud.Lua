--[[
      .\hksc.exe '.\Scripts\T6Hud.Lua' -o 'c:\Program Files (x86)\Call of Duty Black Ops 4\project-bo4\mods\EnhancementModT8\Lua\T6Hud.luac'
]]

------------------------

if CoD.isFrontend or CoD.isMultiplayer or CoD.isWarzone then
	return
end

CoD.InitEnhLuaFile()

------------------------

-- Black Ops 2's zombies HUD (Kingslayer Kyle's BO3 mod tools port of it), the alternative HUD's BO2 style
-- Positions are the port's (1280x720, from the screen's corners): K takes them to BO4's 1920x1080, with the size setting
-- Images and fonts: enh_ff/tools/build_alt_huds.py; the shared helpers are BO3Hud.Lua's (CoD.EnhHudKit)

local STYLE = 3
local K = 1.5
local SIZE = 1
-- the HUD's gap to the screen's sides (1080p; the user's: in the corners, as the IW style's)
local MX, MY = 16, 16
local FONT = "enh_t6_bigfont"
-- BO2's dark red (the port's 0.21, a BO3 tint in linear light)
local RED = { 0.21, 0, 0 }
local CHALKS = { @"enh_t6_chalk1", @"enh_t6_chalk2", @"enh_t6_chalk3", @"enh_t6_chalk4", @"enh_t6_chalk5" }
local ELIXIR_OFFSET = @"hash_648CD0338EE0B3AE"

-- BO4's power-up icons and BO2's (PowerUpsTimer.Lua draws them)
CoD.EnhStylePowerUps = CoD.EnhStylePowerUps or {}
CoD.EnhStylePowerUps[STYLE] = {
	ui_icon_hud_zb_power_up_insta_kill = @"enh_t6_pu_insta",
	ui_icon_hud_zb_power_up_double_points = @"enh_t6_pu_double",
	ui_icon_hud_zb_power_up_firesale = @"enh_t6_pu_firesale",
	ui_icon_hud_zb_bonfiresale = @"enh_t6_pu_firesale",
	ui_icon_hud_zb_escape_blood_power_up = @"enh_t6_pu_blood",
	ui_icon_shield_power_up_minigun = @"enh_t6_pu_minigun"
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

local function Red( element )
	Tint( element, RED[1], RED[2], RED[3] )
end

local function ReadSize()
	local percent = Engine[@"getdvarint"]( "shield_enh_AltHud_Size" )
	if percent == nil or percent < 50 or percent > 120 then
		percent = 100
	end
	SIZE = percent / 100
	K = 1.5 * SIZE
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

local function Image( parent, image, ax, ay, left, right, top, bottom )
	local element = LUI.UIImage.new( ax, ax, left * K, right * K, ay, ay, top * K, bottom * K )
	if image then
		element:setImage( RegisterImage( image ) )
	end
	parent:addElement( element )
	return element
end

local function Text( parent, align, ax, ay, left, right, top, bottom )
	local element = LUI.UIText.new( ax, ax, left * K, right * K, ay, ay, top * K, bottom * K )
	element:setTTF( FONT )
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

local function Ring( parent, image, ax, ay, left, right, top, bottom )
	local ring = Image( parent, image, ax, ay, left, right, top, bottom )
	ring:setMaterial( LUI.UIImage.GetCachedMaterial( @"uie_clock_normal" ) )
	ring:setShaderVector( 0, 0, 0, 0, 0 )
	ring:setShaderVector( 1, 0.5, 0, 0, 0 )
	ring:setShaderVector( 2, 0.5, 0, 0, 0 )
	ring:setShaderVector( 3, 0.08, 0, 0, 0 )
	return ring
end

local function Ratio( model )
	local value = Value( model )
	return value ~= nil and tonumber( ( CoD.GetVectorComponentFromString( value, 1 ) ) ) or 0
end

local function IsEmpty( id )
	return id == nil or id == "" or id == @"hash_0"
end

------------------------ elixirs

-- BO4's elixir slots: how many can be taken now, the one taken next, how far the cooldown is (1 ready)
local function WatchElixirs( owner, controller, update )
	local carousel = DataSources.BGBCarousel.getModel( controller )
	local slots = {}
	for index = 0, CoD.BGBUtility.ElixirCarouselMaxCount - 1 do
		local model = carousel:create( index )
		local slot = {
			gum = model:create( "gum_idx" ),
			state = model:create( "state" ),
			count = model:create( "count" ),
			unavailable = model:create( "unavailable" )
		}
		slots[#slots + 1] = slot
		owner:subscribeToModel( slot.gum, update, false )
		owner:subscribeToModel( slot.state, update, false )
		owner:subscribeToModel( slot.count, update, false )
		owner:subscribeToModel( slot.unavailable, update, false )
	end
	local cooldown = carousel:create( "global_cooldown" )
	owner:subscribeToModel( cooldown, update, false )

	return function ()
		local ratio = Value( cooldown )
		ratio = ratio ~= nil and tonumber( ( CoD.GetVectorComponentFromString( ratio, 1 ) ) ) or 1
		local count, ready, held = 0, nil, nil
		for index = 1, #slots do
			local slot = slots[index]
			local gum = Number( slot.gum )
			local left = Number( slot.count )
			if gum ~= nil and gum > 0 and Value( slot.unavailable ) ~= 1 and ( left == nil or left > 0 ) then
				held = held or gum
				local state = Value( slot.state )
				if state == nil or state == CoD.BGBUtility.BGBCarouselStates.AVAILABLE then
					count = count + 1
					ready = ready or gum
				end
			end
		end
		if ratio < 1 then
			count = 0
		end
		return count, ready or held, ratio
	end
end

local function ElixirImage( gum )
	return RegisterImage( GetItemImageFromIndex( Enum[@"statindexoffset"][ELIXIR_OFFSET], gum ) )
end

-- BO4's column of elixirs (its keys), placed by its icons: their right side and the last one's bottom (1080p)
-- (measured in game: in its 510 x 348 box the icons' middles are 24.5 right of it, the first 45 down, 77 apart, 32 round)
local function PlaceElixirs( SafeArea, iconRight, bottom, scale )
	local AmmoPC = SafeArea.AmmoPC
	if AmmoPC == nil or AmmoPC.ZmAmmo == nil then
		return
	end
	local ZmAmmo = AmmoPC.ZmAmmo
	local x, y = iconRight - ( 279.5 + 32 ) * scale, bottom - ( 102 + 32 ) * scale
	local pinned = AmmoPC.enhPinned
	local setLeftRight = pinned and pinned[1] or AmmoPC.setLeftRight
	local setTopBottom = pinned and pinned[2] or AmmoPC.setTopBottom
	setLeftRight( AmmoPC, 1, 1, x - 255 - 1920, x + 255 - 1920 )
	setTopBottom( AmmoPC, 1, 1, y - 174 - 1080, y + 174 - 1080 )
	AmmoPC:setScale( scale, scale )
	Pin( AmmoPC )
	Pin( ZmAmmo )

	local carousel = ZmAmmo.ZmAmmoProp0 and ZmAmmo.ZmAmmoProp0.ZmAmmoBGBCarouselFactory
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
				item.RingTimer:setRGB( 1, 1, 0 )
			end
		end
	end
end

------------------------ ammo

-- the port's clip text: "dual | clip/stock", the low ones red
local function AmmoText( clip, stock, dual, lowClip, lowDual, clipOnly )
	local text = ( lowClip and "^1" or "" ) .. tostring( clip ) .. ( lowClip and "^7" or "" )
	if not clipOnly and stock ~= nil then
		text = text .. "/" .. tostring( stock )
	end
	if dual ~= nil then
		text = ( lowDual and "^1" or "" ) .. tostring( dual ) .. ( lowDual and "^7" or "" ) .. " | " .. text
	end
	return text
end

-- an ammo mod's name, in its colour (the port's)
local AAT_COLOURS = {
	{ "furnace", "^1" }, { "wire", "^5" }, { "work", "^3" }, { "thunder", "^4" }, { "brain", "^2" }, { "turned", "^2" },
	{ "cryo", "^5" }, { "watt", "^6" }
}

local function AatText( aat )
	if IsEmpty( aat ) then
		return nil
	end
	local name = Engine[@"hash_4F9F1239CFD921FE"]( aat )
	if type( name ) ~= "string" or name == "" then
		return nil
	end
	local lower = string.lower( name )
	for index = 1, #AAT_COLOURS do
		if string.find( lower, AAT_COLOURS[index][1], 1, true ) then
			return AAT_COLOURS[index][2] .. name .. "^7"
		end
	end
	return "^3" .. name .. "^7"
end

-- a row of equipment icons (the first bright, the others dim), right to left from its right edge
local function NewEquipment( parent, right, top )
	local row = Group( parent, 1, 1, 0, 0, 0, 0 )
	row.Icons = {}
	for index = 1, 4 do
		local x = right - index * 25
		row.Icons[index] = Image( row, nil, 1, 1, x, x + 25, top, top + 25 )
		row.Icons[index]:setAlpha( 0 )
	end
	row.Set = function ( image, count )
		count = image ~= nil and math.min( count or 0, 4 ) or 0
		for index = 1, 4 do
			if index <= count then
				row.Icons[index]:setImage( image )
				row.Icons[index]:setAlpha( index == 1 and 1 or 0.5 )
			else
				row.Icons[index]:setAlpha( 0 )
			end
		end
	end
	return row
end

local function AddDpad( ammo, controller )
	ammo.Dpad = Image( ammo, @"enh_t6_dpad", 1, 1, -128, 0, -128, 0 )
	local ARROWS = { { -68, -60, -76, -68, 0 }, { -68, -60, -60, -52, 180 }, { -76, -68, -68, -60, 90 }, { -60, -52, -68, -60, -90 } }
	for index = 1, #ARROWS do
		local arrow = ARROWS[index]
		Image( ammo, @"enh_t6_arrow", 1, 1, arrow[1], arrow[2], arrow[3], arrow[4] ):setZRot( arrow[5] )
	end

	-- up: the elixir taken next, its cooldown's ring, how many are ready
	local up = Group( ammo, 1, 1, 0, 0, 0, 0 )
	up.Ring = Ring( up, @"enh_t6_ring", 1, 1, -73, -55, -96, -78 )
	up.Ring:setScale( 1.3, 1.3 )
	up.Ring:setRGB( 1, 1, 0 )
	up.Ring:setAlpha( 0 )
	up.Icon = Image( up, nil, 1, 1, -73, -55, -96, -78 )
	up.Icon:setAlpha( 0 )
	up.Count = Text( up, @"lui_alignment_center", 1, 1, -73, -55, -113, -95 )
	up.Count:setScale( 0.75, 0.75 )
	ammo.Up = up

	local Read = nil
	local function UpdateElixirs()
		if Read == nil then
			return
		end
		local count, gum, ratio = Read()
		if gum ~= nil then
			up.Icon:setImage( ElixirImage( gum ) )
			up.Icon:setAlpha( count > 0 and 1 or 0.4 )
		else
			up.Icon:setAlpha( 0 )
		end
		up.Ring:setShaderVector( 0, ratio, 0, 0, 0 )
		up.Ring:setAlpha( gum ~= nil and ratio < 1 and 1 or 0 )
		up.Count:setText( count > 0 and tostring( count ) or "" )
	end
	Read = WatchElixirs( up, controller, UpdateElixirs )
	UpdateElixirs()

	-- right: the self revives, BO4's icon and how many (its own badge would be under the blood)
	local right = Group( ammo, 1, 1, 0, 0, 0, 0 )
	right.Icon = Image( right, @"hash_677AEC1394EC7604", 1, 1, -50, -32, -73, -55 )
	right.Count = Text( right, @"lui_alignment_center", 1, 1, -34, -14, -73, -55 )
	right.Count:setScale( 0.75, 0.75 )
	right:setAlpha( 0 )
	right:subscribeToGlobalModel( controller, "ZMInventoryPersonal", "self_revive_count", function ( model )
		local count = Number( model ) or 0
		right.Count:setText( count > 1 and tostring( count ) or "" )
		right:setAlpha( count > 0 and 1 or 0 )
	end )
	ammo.Right = right

	-- down: the shield, filled to its health
	local down = Group( ammo, 1, 1, 0, 0, 0, 0 )
	down.Fill = NewFill( down, @"enh_t6_emblem", 1, 1, -73, -55, -50, -32 )
	down.Fill:setScale( 0.9, 0.9 )
	down.Fill:setAlpha( 0 )
	down:subscribeToGlobalModel( controller, "ZMInventoryPersonal", "shield_health", function ( model )
		local health = Ratio( model )
		down.Fill.SetFraction( health )
		down.Fill:setAlpha( health > 0 and 1 or 0 )
	end )
	ammo.Down = down
end

-- the dpad's left: the specialist weapon in a disc, its charge a ring (as the port's elixir on the up one)
local function AddSpecialist( ammo, controller )
	local special = Group( ammo, 1, 1, 0, 0, 0, 0 )
	special.Back = Image( special, @"enh_t6_panelcircle", 1, 1, -96, -78, -73, -55 )
	special.Back:setScale( 1.2, 1.2 )
	Red( special.Back )
	special.Icon = Image( special, nil, 1, 1, -96, -78, -73, -55 )
	special.Meter = Ring( special, @"enh_t6_ring", 1, 1, -96, -78, -73, -55 )
	special.Meter:setScale( 1.3, 1.3 )
	special.Meter:setRGB( 1, 1, 0 )
	special:setAlpha( 0 )
	ammo.Special = special

	local abilities = DataSources.PlayerAbilities.getModel( controller )
	local states = Enum[@"weapongadgetstates"]
	local function Update()
		local gadget = abilities and abilities.playerGadget2
		local id = gadget and Value( gadget.id )
		if IsEmpty( id ) or Value( gadget.state ) == states[@"player_ability_state_hidden"] then
			special:setAlpha( 0 )
			return
		end
		local ratio = Ratio( gadget.powerRatio )
		special.Meter:setShaderVector( 0, math.max( 0, math.min( 1, ratio ) ), 0, 0, 0 )
		special.Meter:setRGB( 1, 1, ratio >= 1 and 0.6 or 0 )
		special.Icon:setAlpha( ratio >= 1 and 1 or 0.5 )
		special:setAlpha( 1 )
	end
	special:subscribeToGlobalModel( controller, "PlayerAbilities", "playerGadget2.id", function ( model )
		local id = Value( model )
		if not IsEmpty( id ) then
			special.Icon:setImage( GetWeaponGadgetIconAvailable( id ) )
		end
		Update()
	end )
	special:subscribeToGlobalModel( controller, "PlayerAbilities", "playerGadget2.state", Update )
	special:subscribeToGlobalModel( controller, "PlayerAbilities", "playerGadget2.powerRatio", Update )
	Update()
end

local function NewAmmo( root, controller )
	local ammo = LUI.UIElement.new( 0, 1, 0, 0, 0, 1, 0, 0 )
	root:addElement( ammo )

	ammo.Blood = Image( ammo, @"enh_t6_blood", 1, 1, -300, 0, -140, 10 )
	Red( ammo.Blood )
	AddDpad( ammo, controller )
	AddSpecialist( ammo, controller )

	ammo.Name = Text( ammo, @"lui_alignment_right", 1, 1, -900, -131, -118, -88 )
	ammo.Clip = Text( ammo, @"lui_alignment_right", 1, 1, -900, -119, -94, -48.5 )

	-- equipment under the ammo: BO4's is the lethal, the mod's second one the tactical
	ammo.Lethal = NewEquipment( ammo, -128, -27 )
	ammo.Tactical = NewEquipment( ammo, -236.5, -27 )

	local lethal = { image = nil, count = 0 }
	ammo:subscribeToGlobalModel( controller, "LethalOffhands", "0.id", function ( model )
		local id = Value( model )
		if IsEmpty( id ) then
			lethal.image = nil
		elseif id == @"eq_frag_grenade" then
			lethal.image = RegisterImage( @"enh_t6_grenade" )
		else
			lethal.image = GetWeaponGadgetIconAvailable( id )
		end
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

	-- the weapon's name, its ammo mod after it
	local name, aat = nil, nil
	local function UpdateName()
		if name == nil then
			return
		end
		local mod = AatText( aat )
		if mod ~= nil and type( name ) == "string" then
			ammo.Name:setText( name .. " (" .. mod .. ")" )
		else
			ammo.Name:setText( CoD.BaseUtility.AlreadyLocalized( name ) )
		end
	end
	ammo.Name:subscribeToGlobalModel( controller, "CurrentWeapon", "weaponName", function ( model )
		name = Value( model )
		UpdateName()
	end )
	ammo.Name:subscribeToGlobalModel( controller, "ZMHud", "aat", function ( model )
		aat = Value( model )
		UpdateName()
	end )

	-- the numbers (hidden for weapons without ammo), a blink when firing on empty
	local weapon = DataSources.CurrentWeapon.getModel( controller )
	local function UpdateAmmo()
		local uses = CoD.WeaponUtility.CurrentZMWeaponUsesAmmo( controller )
		if CoD.HUDUtility.UsingPlayerGadgetWithBar( controller ) or CoD.HUDUtility.IsCurrentViewmodelWeaponGamemodeHiddenAmmo( controller ) then
			uses = false
		end
		local clip = Value( weapon.ammoInClip )
		if not uses or clip == nil then
			ammo.Clip:setText( "" )
			return
		end
		local clipOnly = CoD.WeaponUtility.CurrentZMWeaponIsClipOnlyAmmo( controller )
		local dual = Number( weapon.ammoInDWClip )
		if clipOnly or dual == nil or dual < 0 then
			dual = nil
		end
		ammo.Clip:setText( AmmoText( clip, Value( weapon.ammoStock ), dual, IsLowAmmoClip( controller ), dual ~= nil and IsLowAmmoDWClip( controller ), clipOnly ) )
	end
	local WEAPON_MODELS = { "ammoInClip", "ammoStock", "ammoInDWClip", "equippedWeaponReference", "viewmodelWeaponName", "weapon", "ammoLow", "weaponHasAmmo", "isClipOnly" }
	for index = 1, #WEAPON_MODELS do
		local model = weapon[WEAPON_MODELS[index]]
		if model then
			ammo.Clip:subscribeToModel( model, UpdateAmmo, false )
		end
	end
	ammo.Clip:subscribeToGlobalModel( controller, "PlayerAbilities", "playerGadget2.state", UpdateAmmo )
	ammo.Clip:subscribeToGlobalModel( controller, "PerController", "hudItems.pulseNoAmmo", function ()
		Play( ammo.Clip, { Alpha( 1 ), { 100, Alpha( 0 ) }, { 100, Alpha( 1 ) } } )
	end )
	UpdateAmmo()

	return ammo
end

------------------------ score

-- each player's score above the one before (the port's 30), the others smaller
local STEP = 30

local function NewScore( parent, controller, index, players )
	local own = index == 0 and players == nil
	local entry = Group( parent, 1, 1, 0, 0, -STEP * index, -STEP * index )
	entry:setAlpha( own and 1 or 0 )
	if own then
		entry.Bar = Image( entry, @"enh_t6_scorebar", 1, 1, -158, 0, -155, -115 )
		Red( entry.Bar )
		entry.Label = Text( entry, @"lui_alignment_left", 1, 1, -145, 0, -152.5, -115 )
	else
		entry.Label = Text( entry, @"lui_alignment_left", 1, 1, -137.5, 0, -145, -122.5 )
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
		end
	end )
	Watch( "playerScore", function ( model )
		local score = Value( model )
		if score ~= nil then
			entry.Label:setText( tostring( score ) )
		end
	end )
	if not own then
		Watch( "playerScoreShown", function ( model )
			local shown = Value( model )
			entry.shown = shown ~= nil and shown ~= 0 and shown ~= false
			entry:setAlpha( entry.shown and 1 or 0 )
			if parent.Changed then
				parent.Changed()
			end
		end )
	end
	return entry
end

local function NewScores( root, controller )
	local scores = LUI.UIElement.new( 0, 1, 0, 0, 0, 1, 0, 0 )
	root:addElement( scores )
	scores.Entries = {}
	for index = 0, 3 do
		scores.Entries[index + 1] = NewScore( scores, controller, index )
	end
	return scores
end

-- how many rows of scores show above the player's own (its column's, the more-players list's included)
local function ShownRows( scores )
	local rows = 0
	for index = 2, #scores.Entries do
		local entry = scores.Entries[index]
		if entry.shown and not entry.hidden then
			rows = math.max( rows, index - 1 )
		end
	end
	for entry in pairs( scores.Extra or {} ) do
		if entry.row and entry.shown and entry:getParent() == scores then
			rows = math.max( rows, entry.row )
		end
	end
	return rows
end

-- the port's points (Kyle's T6PlusPoints): yellow, right-aligned left of the score, drifting off left
local function PopPoints( entry, score )
	if score == 0 or score < -10000 or score > 10000 then
		return
	end
	-- (each closed at its animation's end; at most 8 at once, the oldest goes)
	entry.t6Pops = entry.t6Pops or {}
	if #entry.t6Pops >= 8 then
		table.remove( entry.t6Pops, 1 ):close()
	end
	local pop = Group( entry, 1, 1, 0, 0, 0, 0 )
	table.insert( entry.t6Pops, pop )
	local label = Text( pop, @"lui_alignment_right", 1, 1, -472.5, -172.5, -147.5, -120 )
	if score > 0 then
		label:setText( "+" .. score )
		label:setRGB( 0.9, 0.9, 0 )
	else
		label:setText( tostring( score ) )
		label:setRGB( 0.73, 0.25, 0.25 )
	end

	local left, up = math.random( 10, 75 ), math.random( 5, 15 )
	if math.random( 1, 2 ) == 1 then
		up = -up
	end
	Play( pop, {
		function ( element )
			Place( element, 1, 1, 0, 0, 0, 0 )
			element:setAlpha( 0 )
		end,
		{ 150, Alpha( 1 ) },
		{ 300, function ( element )
			Place( element, 1, 1, -left, -left, -up, -up )
		end },
		{ 150, Alpha( 0 ) }
	}, false, function ( element )
		for index = #entry.t6Pops, 1, -1 do
			if entry.t6Pops[index] == element then
				table.remove( entry.t6Pops, index )
			end
		end
		element:close()
	end )
end

-- BO4's points, the BO2 style's instead: each score's own (a points holder's T6Emit, its row's)
local function TakePoints()
	local util = CoD.HUDUtility
	if util == nil or util.t6Points then
		return
	end
	util.t6Points = true
	local emit = util.ZMScrEmitPoints
	util.ZMScrEmitPoints = function ( element, score, ... )
		if CoD.EnhHudStyle() == STYLE then
			if element and element.T6Emit then
				element.T6Emit( score )
			end
			return
		end
		return emit( element, score, ... )
	end
end

local function EmitTo( points, entry )
	if points then
		points.T6Emit = function ( score )
			PopPoints( entry, score )
		end
	end
end

-- with more than four players (MorePlayersHud.Lua): everyone else's rows, a column of 8 then another on its left
local SCORE_HOOKS = {
	New = function ( scores, controller, players )
		return NewScore( scores, controller, 1, players )
	end,
	Place = function ( entry, points, column, row )
		local up, left = STEP * ( row + 1 ), 110 * column
		Place( entry, 1, 1, -left, -left, -up, -up )
		EmitTo( points, entry )
		local scores = entry:getParent()
		if scores and scores.Entries then
			scores.Extra = scores.Extra or {}
			scores.Extra[entry] = true
			entry.row = column == 0 and row + 1 or nil
			if scores.Changed then
				scores.Changed()
			end
		end
	end,
	Hide = function ( scores )
		for index = 2, 4 do
			Hide( scores.Entries[index] )
			scores.Entries[index].hidden = true
		end
	end
}

------------------------ rounds

-- BO2's flash when the round changes (the port's: white, blinking, the new count drawn while it's out, red again)
local function White( element )
	element:setRGB( 1, 1, 1 )
end

-- BO2's round change: at the round's end the number goes white and blinks through the break, until the next round's
-- zombies come (the Enhancement GSC's shield_enh_round_start: level's start_of_round), then the new one fades in red
local function Blink( element )
	Play( element, {
		function ( item )
			item:setAlpha( 1 )
			Red( item )
		end,
		{ 1000, White }
	}, false, function ( item )
		Play( item, { function ( again ) again:setAlpha( 1 ) White( again ) end, { 1000, Alpha( 0 ) }, { 1000, Alpha( 1 ) } }, true )
	end )
end

-- (in the break: blinking; at the round's start the new number, or out)
local function Settle( element, change, out )
	if out then
		Play( element, { function () end, { 1000, Alpha( 0 ) } } )
		return
	end
	Play( element, {
		function ( item )
			if change then
				change()
			end
			item:setAlpha( 0 )
			White( item )
		end,
		{ 1000, Alpha( 1 ) },
		{ 1000, Red }
	} )
end

local function NewRounds( root, controller )
	local rounds = LUI.UIElement.new( 0, 1, 0, 0, 0, 1, 0, 0 )
	root:addElement( rounds )

	rounds.Chalk1 = Image( rounds, nil, 0, 1, 0, 95, -95, 0 )
	rounds.Chalk2 = Image( rounds, nil, 0, 1, 95, 190, -95, 0 )
	rounds.Digits = Text( rounds, @"lui_alignment_left", 0, 1, -2.5, 600, -92.5, 0 )
	rounds.Title = Text( rounds, @"lui_alignment_center", 0.5, 0.5, -640, 640, -140, -65 )
	rounds.Title:setText( "Round" )
	local PIECES = { rounds.Chalk1, rounds.Chalk2, rounds.Digits, rounds.Title }
	for index = 1, #PIECES do
		Red( PIECES[index] )
		PIECES[index]:setAlpha( 0 )
	end

	-- what a round looks like: tallies to 10, then its number
	local function Draw( round )
		if round <= 10 then
			rounds.Chalk1:setImage( RegisterImage( CHALKS[math.max( 1, math.min( round, 5 ) )] ) )
			if round > 5 then
				rounds.Chalk2:setImage( RegisterImage( CHALKS[round - 5] ) )
			end
		else
			rounds.Digits:setText( tostring( round ) )
		end
	end

	local function Show( round )
		Stop( rounds.Chalk1 )
		Stop( rounds.Chalk2 )
		Stop( rounds.Digits )
		Place( rounds.Chalk1, 0, 1, 0, 95, -95, 0 )
		Red( rounds.Chalk1 )
		Red( rounds.Chalk2 )
		Red( rounds.Digits )
		Draw( round )
		rounds.Chalk1:setAlpha( round <= 10 and 1 or 0 )
		rounds.Chalk2:setAlpha( round > 5 and round <= 10 and 1 or 0 )
		rounds.Digits:setAlpha( round > 10 and 1 or 0 )
	end

	-- the first round: "Round" and its tally in the middle, then the tally to its corner
	local function Intro()
		Play( rounds.Title, { Alpha( 0 ), { 2000, Alpha( 1 ) }, { 2000, Alpha( 0 ) } } )
		rounds.Chalk1:setImage( RegisterImage( CHALKS[1] ) )
		Play( rounds.Chalk1, {
			function ( item )
				item:setLeftRight( 0.5, 0.5, -15 * K, 80 * K )
				item:setTopBottom( 0.5, 0.5, -47.5 * K, 47.5 * K )
				item:setAlpha( 0 )
			end,
			{ 2000, Alpha( 1 ) },
			{ 2000, function ( item ) Place( item, 0, 1, 0, 95, -95, 0 ) end }
		} )
	end

	-- the change waiting for its round to start: the notify, or at most 60 s (an old GSC sends none)
	-- (on a game timer: an animation that changes nothing may end at once, and this one did: no blinking in game)
	local pending, clock = nil, nil
	local function Finish()
		local finish = pending
		pending = nil
		if clock then
			clock:close()
			clock = nil
		end
		if finish then
			finish()
		end
	end
	rounds:registerEventHandler( "t6_round_wait", function ( element, event )
		if event.timer == clock then
			Finish()
		end
	end )
	local function Wait( finish )
		Finish()
		pending = finish
		clock = LUI.UITimer.new( 60000, "t6_round_wait", true, rounds )
		rounds:addElement( clock )
	end
	rounds:subscribeToGlobalModel( controller, "PerController", "scriptNotify", function ( model )
		if CoD.ModelUtility.IsParamModelEqualToHashString( model, @"shield_enh_round_start" ) then
			Finish()
		end
	end )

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
		local before = shown
		shown = round
		local function Change()
			Draw( round )
		end

		if before == nil or round ~= before + 1 then
			-- the first one seen, or a jump: as it is
			Finish()
			Show( round )
			if before == nil and round == 1 then
				Intro()
			end
		elseif round <= 5 then
			Blink( rounds.Chalk1 )
			Wait( function () Settle( rounds.Chalk1, Change ) end )
		elseif round == 6 then
			-- the full tally blinks; the second one comes in with the round
			Blink( rounds.Chalk1 )
			Wait( function ()
				Settle( rounds.Chalk1 )
				rounds.Chalk2:setImage( RegisterImage( CHALKS[1] ) )
				Settle( rounds.Chalk2 )
			end )
		elseif round <= 10 then
			Blink( rounds.Chalk2 )
			Wait( function () Settle( rounds.Chalk2, Change ) end )
		elseif round == 11 then
			-- the tallies blink; with the round they go and the number comes in
			Blink( rounds.Chalk1 )
			Blink( rounds.Chalk2 )
			Wait( function ()
				Settle( rounds.Chalk1, nil, true )
				Settle( rounds.Chalk2, nil, true )
				Settle( rounds.Digits, Change )
			end )
		else
			Blink( rounds.Digits )
			Wait( function () Settle( rounds.Digits, Change ) end )
		end
	end )
	return rounds
end

------------------------ perks

-- BO4's perk and BO2's icon of it (the others keep BO4's)
local PERK_ICONS = {
	{ @"perk_quick_revive", @"enh_t6_perk_quick" },
	{ @"perk_staminup", @"enh_t6_perk_stamin" },
	{ @"perk_dead_shot", @"enh_t6_perk_dead" },
	{ @"perk_additional_primary_weapon", @"enh_t6_perk_mule" },
	{ @"perk_widows_wine", @"enh_t6_perk_widow" },
	{ @"perk_electric_cherry", @"enh_t6_perk_cherry" }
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

-- above the rounds, left to right, rows of 10 upwards
local function NewPerks( root, controller )
	local row = LUI.UIElement.new( 0, 1, 0, 0, 0, 1, 0, 0 )
	root:addElement( row )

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
					perk:setImage( PerkImage( item ) )
				end
				if not perk.order then
					bought = bought + 1
					perk.order = bought
					Play( perk, { Alpha( 0 ), { 200, Alpha( 1 ) } } )
				end
				local dark = state == states.COOLING_DOWN and 0.35 or 1
				perk:setRGB( dark, dark, dark )
				shown[#shown + 1] = perk
			elseif perk.order then
				perk.order = nil
				Stop( perk )
				perk:setAlpha( 0 )
			end
		end
		table.sort( shown, function ( left, right )
			return left.order < right.order
		end )
		for index = 1, #shown do
			local column, line = ( index - 1 ) % 10, math.floor( ( index - 1 ) / 10 )
			local left, bottom = 10 + column * 38, -100 - line * 38
			Place( shown[index], 0, 1, left, left + 36, bottom - 36, bottom )
		end
	end

	local function Add( name )
		local model = items:create( name )
		local perk = Image( row, nil, 0, 1, 0, 36, -36, 0 )
		perk:setAlpha( 0 )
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

------------------------

CoD.ApplyT6Hud = function ( hud, controller )
	TakeKit()
	ReadSize()

	local SafeArea = hud.SafeAreaContainer
	local PlayerWidget = SafeArea.PlayerWidget
	local ScorePC = SafeArea.ScorePC
	local Rounds = SafeArea.Rounds
	local rush = CoD.HUDUtility.IsAnyGameType( controller, "zstandard" )

	local root = LUI.UIElement.new( 0, 1, MX, -MX, 0, 1, MY, -MY )
	SafeArea:addElement( root )
	SafeArea.T6Hud = root
	SafeArea.EnhStyleHud = root
	root.id = "T6Hud"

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
	root.Rounds = NewRounds( root, controller )
	root.Ammo = NewAmmo( root, controller )
	if not rush then
		root.Scores = NewScores( root, controller )
		root.ScoreHooks = SCORE_HOOKS
	end
	-- right above the scores shown, over their middle (the user's: lower, and in the HUD, not out at the edge)
	local elixirs = 0.75 * SIZE
	local function PlaceColumn()
		local rows = root.Scores and ShownRows( root.Scores ) or 0
		PlaceElixirs( SafeArea, 1920 - MX - 79 * K + 32 * elixirs, 1080 - MY - ( 155 + rows * STEP ) * K - 12, elixirs )
	end
	if root.Scores then
		root.Scores.Changed = PlaceColumn
	end
	PlaceColumn()

	-- the directed mode's text and the rampage's flames (Rounds' 135, 180): by the tallies
	if Rounds then
		local left, top = MX + 47.5 * K - 135, -MY - 47.5 * K - 180
		Rounds:setLeftRight( 0, 0, left, left + 336 )
		Rounds:setTopBottom( 1, 1, top, top + 300 )
		Pin( Rounds )
		if Rounds.DirectedText then
			local x = 152.5 * K + 135
			Rounds.DirectedText:setLeftRight( 0, 0, x + 30, x + 230 )
			Rounds.DirectedText:setTopBottom( 0, 0, 160, 200 )
			Rounds.DirectedBackground:setLeftRight( 0, 0, x, x + 240 )
			Rounds.DirectedBackground:setTopBottom( 0, 0, 150, 200 )
		end
	end

	-- the points off the scores, each by its own (the list's indexes: the player's own first)
	TakePoints()
	if root.Scores then
		for index = 0, 3 do
			EmitTo( ScorePC["ZMScrPlusPoints" .. index], root.Scores.Entries[index + 1] )
		end
	end

	-- the power-ups: lower, as BO2's
	local PowerUpsList = SafeArea.PowerUpsArea and SafeArea.PowerUpsArea.PowerUpsList
	if PowerUpsList then
		PowerUpsList:setTopBottom( 1, 1, -MY - 72, -MY )
		Pin( PowerUpsList )
	end

	-- the self revives: on the dpad's right (AddDpad), BO4's badge hidden
	Hide( PlayerWidget.SelfReviveCounter )

	-- classic mode's own perks: BO2's icons of them
	local ClassicPerks = ScorePC.ClassicPerks
	if ClassicPerks then
		local CLASSIC = { JuggImage = @"enh_t6_perk_jugg", SpeedImage = @"enh_t6_perk_speed", DoubleImage = @"enh_t6_perk_double" }
		for key, image in pairs( CLASSIC ) do
			if ClassicPerks[key] then
				ClassicPerks[key]:setImage( RegisterImage( image ) )
			end
		end
	end

	-- shown with the HUD (the port's 300 ms fade)
	local PARTS = { root.Ammo, root.Perks, root.Rounds, root.Scores }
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

	CoD.EnhModPrintInfo( "Loaded BO2's HUD!" )
end
