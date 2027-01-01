--[[
      acts.exe hksc 'Lua\Frontend Side\Settings Menu\PerkaMenu.lua' 'ShieldConfig\project-bo4\mods\EnhancementModT8\Lua\Frontend\PerkaMenu.luac'
]]

------------------------

if not CoD.isFrontend then
	return
end

CoD.InitEnhLuaFile()

------------------------

local JSON_PATH = "project-bo4/saved/server/EnhancementMain.json"
local ALL_MASK  = 131071

-- Bit order MUST match GetPerkaSelectablePerks() in Scripts/Perks/PerkPatch.gsc
local PERKS = {
	{
		bit = 0, ref = "perk_quick_revive",
		fallbackName = "Quick Revive",
		fallbackDesc = "Shorter delay before regenerating health and faster health regeneration. Revive allies faster.",
		fallbackModDesc = "Receive a burst of movement speed when health regeneration starts or after reviving an ally."
	},
	{
		bit = 1, ref = "perk_staminup",
		fallbackName = "Stamin-Up",
		fallbackDesc = "Increased sprint speed and sprint duration.",
		fallbackModDesc = "Unlimited sprint and ability to fire weapons while sprinting."
	},
	{
		bit = 2, ref = "perk_dead_shot",
		fallbackName = "Deadshot Dealer",
		fallbackDesc = "Snap aim to enemy heads and reduce weapon sway and recoil.",
		fallbackModDesc = "Consecutive headshot streak increases headshot damage."
	},
	{
		bit = 3, ref = "perk_additional_primary_weapon",
		fallbackName = "Mule Kick",
		fallbackDesc = "Carry an additional primary weapon.",
		fallbackModDesc = "Recover your 3rd primary weapon if you re-acquire Mule Kick after losing it."
	},
	{
		bit = 4, ref = "perk_electric_cherry",
		fallbackName = "Electric Burst",
		fallbackDesc = "Reloading emits an electric discharge that damages and stuns nearby enemies.",
		fallbackModDesc = "Discharging stores electricity on your melee weapon, dealing heavy shock damage on your next melee strike."
	},
	{
		bit = 5, ref = "perk_dying_wish",
		fallbackName = "Dying Wish",
		fallbackDesc = "Instead of entering Last Stand, go Berserk and become invulnerable for 9 seconds.",
		fallbackModDesc = "Recover with full health instead of 1 HP when Berserk mode ends."
	},
	{
		bit = 6, ref = "perk_tortoise",
		fallbackName = "Victorious Tortoise",
		fallbackDesc = "Shields block damage from all directions when held and explode defensively when destroyed.",
		fallbackModDesc = "Shield bash attacks knock down normal zombies and deal increased damage."
	},
	{
		bit = 7, ref = "perk_cooldown",
		fallbackName = "Timeslip",
		fallbackDesc = "Increase the speed of Equipment, Elixirs, Mystery Box, Pack-a-Punch, and Fast Travel cooldowns.",
		fallbackModDesc = "Special Weapon recharges faster and Elixirs cool down faster."
	},
	{
		bit = 8, ref = "perk_bandolier",
		fallbackName = "Bandolier Bandit",
		fallbackDesc = "Carry additional reserve ammunition for equipped weapons.",
		fallbackModDesc = "Stowed weapons slowly reload from reserve ammo over time."
	},
	{
		bit = 9, ref = "perk_slider",
		fallbackName = "PhD Slider",
		fallbackDesc = "Slide into enemies to create an explosion, and gain high resistance to self-inflicted explosive damage.",
		fallbackModDesc = "Increased slide distance, explosion radius, and damage, plus reduced cooldown."
	},
	{
		bit = 10, ref = "perk_stronghold",
		fallbackName = "Stone Cold Stronghold",
		fallbackDesc = "Standing your ground creates a defensive circle that boosts damage and grants armor over time.",
		fallbackModDesc = "Killing enemies inside your defensive circle boosts armor and damage further."
	},
	{
		bit = 11, ref = "perk_death_perception",
		fallbackName = "Death Perception",
		fallbackDesc = "See nearby enemies through walls and receive indicators when enemies approach from off-screen.",
		fallbackModDesc = "Deal increased damage against Special and Heavy enemy weak points."
	},
	{
		bit = 12, ref = "perk_widows_wine",
		fallbackName = "Winter's Wail",
		fallbackDesc = "Release a frost explosion when hit that freezes and slows nearby zombies.",
		fallbackModDesc = "Gain an extra charge and create a frost aura around yourself that slows and damages nearby zombies."
	},
	{
		bit = 13, ref = "perk_ethereal_razor",
		fallbackName = "Ethereal Razor",
		fallbackDesc = "Significantly increases melee damage, restores health on melee hits, and strikes multiple enemies.",
		fallbackModDesc = "Melee attacks deal massively increased damage and lunge attacks kill basic enemies in one hit."
	},
	{
		bit = 14, ref = "perk_zombshell",
		fallbackName = "Zombshell",
		fallbackDesc = "Zombies occasionally explode on death, creating a slowing field that makes enemies take extra damage.",
		fallbackModDesc = "Standing inside the contamination field hides you from zombies."
	},
	{
		bit = 15, ref = "perk_wolf_protector",
		fallbackName = "Blood Wolf Bite",
		fallbackDesc = "Dealing significant damage summons Luna, a spectral wolf that fights enemies alongside you.",
		fallbackModDesc = "Enemies killed by Luna have a chance to drop ammo, points, health, or Special Weapon charge."
	},
	{
		bit = 16, ref = "perk_death_dash",
		fallbackName = "Blaze Phase",
		fallbackDesc = "Crouch to charge a fiery dash that knocks back and burns zombies in your path.",
		fallbackModDesc = "Charging longer increases dash distance and knocks down nearby Special and Heavy enemies."
	},
}

------------------------ Havok Lua 5.1 safe bit helpers

local function HasBit( mask, bitIndex )
	local p = 2 ^ bitIndex
	return math.floor( mask / p ) % 2 == 1
end

local function SetBit( mask, bitIndex )
	if not HasBit( mask, bitIndex ) then
		return mask + ( 2 ^ bitIndex )
	end
	return mask
end

local function ClearBit( mask, bitIndex )
	if HasBit( mask, bitIndex ) then
		return mask - ( 2 ^ bitIndex )
	end
	return mask
end

local function ToggleBit( mask, bitIndex )
	local p = 2 ^ bitIndex
	if HasBit( mask, bitIndex ) then
		return mask - p
	else
		return mask + p
	end
end

local function CountBits( mask )
	local count = 0
	for i = 0, #PERKS - 1 do
		if HasBit( mask, i ) then
			count = count + 1
		end
	end
	return count
end

local function ReadMask()
	local mask = Engine[@"getdvarint"]( "shield_enh_Perka_Mask" )
	if mask == nil or mask < 0 or mask > ALL_MASK then
		return ALL_MASK
	end
	return mask
end

local function ReadModMask()
	local modMask = Engine[@"getdvarint"]( "shield_enh_Perka_ModMask" )
	if modMask == nil or modMask < 0 or modMask > ALL_MASK then
		return 0
	end
	return modMask
end

local function SaveMask( mask )
	Engine[@"setdvar"]( "shield_enh_Perka_Mask", mask )
	Engine[@"exec"]( Engine[@"getprimarycontroller"](), 'writejson "" Perka_Mask ' .. tostring( mask ) .. ' uint64_t ' .. JSON_PATH )
end

local function SaveModMask( modMask )
	Engine[@"setdvar"]( "shield_enh_Perka_ModMask", modMask )
	Engine[@"exec"]( Engine[@"getprimarycontroller"](), 'writejson "" Perka_ModMask ' .. tostring( modMask ) .. ' uint64_t ' .. JSON_PATH )
end

local function SavePerkaEnabled( val )
	Engine[@"setdvar"]( "shield_enh_Perka", val )
	Engine[@"exec"]( Engine[@"getprimarycontroller"](), 'writejson "" Perka ' .. tostring( val ) .. ' bool ' .. JSON_PATH )
end

------------------------ UI helpers (matching HudMenu.lua)

local function Label( parent, text, left, right, top, bottom, align, font )
	local element = LUI.UIText.new( 0.5, 0.5, left, right, 0.5, 0.5, top, bottom )
	element:setRGB( ColorSet.T8__OFF__WHITE.r, ColorSet.T8__OFF__WHITE.g, ColorSet.T8__OFF__WHITE.b )
	element:setTTF( font or "notosans_bold" )
	element:setAlignment( Enum[@"luialignment"][align or @"lui_alignment_left"] )
	element:setText( text )
	parent:addElement( element )
	return element
end

local function Box( parent, left, right, top, bottom, red, green, blue, alpha )
	local element = LUI.UIImage.new( 0.5, 0.5, left, right, 0.5, 0.5, top, bottom )
	element:setRGB( red, green, blue )
	element:setAlpha( alpha )
	parent:addElement( element )
	return element
end

local function ChildLabel( parent, text, left, right, top, bottom, align, font )
	local element = LUI.UIText.new( 0, 0, left, right, 0, 0, top, bottom )
	element:setRGB( ColorSet.T8__OFF__WHITE.r, ColorSet.T8__OFF__WHITE.g, ColorSet.T8__OFF__WHITE.b )
	element:setTTF( font or "notosans_bold" )
	element:setAlignment( Enum[@"luialignment"][align or @"lui_alignment_left"] )
	element:setText( text )
	parent:addElement( element )
	return element
end

local function ChildBox( parent, left, right, top, bottom, red, green, blue, alpha )
	local element = LUI.UIImage.new( 0, 0, left, right, 0, 0, top, bottom )
	element:setRGB( red, green, blue )
	element:setAlpha( alpha )
	parent:addElement( element )
	return element
end

local HALF = 700

local function Widen( popup )
	local PIECES = {
		{ "CenterBackground", 0 }, { "CenterTiledBacking", 0 }, { "LayoutBottomBar", 1.5 }, { "LayoutTopBar", 1.5 },
		{ "LayoutTopBarStripes", 0 }, { "TitleBackgroundBar", -11.5 }, { "TitleTiledBacking", -11.5 }
	}
	for index = 1, #PIECES do
		local piece = popup[PIECES[index][1]]
		if piece then
			piece:setLeftRight( 0.5, 0.5, -HALF - PIECES[index][2], HALF + PIECES[index][2] )
		end
	end
	if popup.TitleLayoutElementL then
		popup.TitleLayoutElementL:setLeftRight( 0.5, 0.5, -HALF + 17, -HALF + 33 )
	end
	if popup.TitleLayoutElementR then
		popup.TitleLayoutElementR:setLeftRight( 0.5, 0.5, HALF - 35, HALF - 19 )
	end
	if popup.buttons then
		popup.buttons:setLeftRight( 0.5, 0.5, -HALF + 20, -HALF + 668 )
	end
	if popup.featureOverlayButtonMouseOnly then
		popup.featureOverlayButtonMouseOnly:setLeftRight( 0.5, 0.5, -HALF + 20, -HALF + 206 )
	end
	if popup.BTNQuit then
		popup.BTNQuit:setLeftRight( 0.5, 0.5, HALF - 46, HALF - 12 )
	end
end

------------------------ Official BO4 perk icon / localized name / description / modifier lookup

local function BuildPerkLookup()
	local byRef = {}
	local mode = Enum[@"emodes"][@"mode_zombies"]
	local ok, items = pcall( function()
		return CoD.CACUtility.GetUnlockableItemsForLoadoutSlot( mode, "specialty" )
	end )
	if ok and type( items ) == "table" then
		for _, item in ipairs( items ) do
			if item ~= nil then
				if item.name ~= nil then
					byRef[item.name] = item
				end
				if item.nameHash ~= nil then
					byRef[item.nameHash] = item
				end
			end
		end
	end

	local resolved = {}
	for index = 1, #PERKS do
		local perk = PERKS[index]
		local item = byRef[perk.ref]
		if item == nil then
			local okHash, refHash = pcall( Engine[@"converttoxhash"], perk.ref )
			if okHash and refHash ~= nil then
				item = byRef[refHash]
			end
		end

		local displayName    = perk.fallbackName
		local description    = perk.fallbackDesc
		local modDescription = perk.fallbackModDesc
		local iconImage      = nil

		if item ~= nil then
			if item.displayName ~= nil then
				local okName, locName = pcall( Engine[@"hash_4F9F1239CFD921FE"], item.displayName )
				if okName and type( locName ) == "string" and locName ~= "" then
					displayName = locName
				end
			end
			if item.description ~= nil then
				local okDesc, locDesc = pcall( Engine[@"hash_4F9F1239CFD921FE"], item.description )
				if okDesc and type( locDesc ) == "string" and locDesc ~= "" then
					description = locDesc
				end
			end
			local modDescHash = item[@"modifierdescription"]
			if modDescHash ~= nil then
				local okMod, locMod = pcall( Engine[@"hash_4F9F1239CFD921FE"], modDescHash )
				if okMod and type( locMod ) == "string" and locMod ~= "" then
					modDescription = locMod
				end
			end
			local okImg, previewImg = pcall( CoD.CACUtility.GetPreviewImageLarge, mode, item )
			if okImg and previewImg ~= nil and previewImg ~= @"blacktransparent" and previewImg ~= @"$white" then
				local okAlready, already = pcall( CoD.BaseUtility.AlreadyRegistered, previewImg )
				if okAlready and already ~= nil then
					iconImage = already
				else
					iconImage = previewImg
				end
			elseif item.image ~= nil then
				local okReg, regImg = pcall( RegisterImage, item.image )
				if okReg and regImg ~= nil then
					iconImage = regImg
				end
			end
		end

		resolved[index] = {
			bit            = perk.bit,
			ref            = perk.ref,
			displayName    = displayName,
			description    = description,
			modDescription = modDescription,
			iconImage      = iconImage,
		}
	end

	return resolved
end

------------------------ Menu

local GRID_LEFT = -660
local GRID_TOP  = -295
local COL_W     = 318
local COL_GAP   = 16
local ROW_H     = 96
local ROW_GAP   = 12

CoD.Shield_Enh_PerkaMenu = InheritFrom( CoD.Menu )
LUI.createMenu.Shield_Enh_PerkaMenu = function ( controller )
	local self = CoD.Menu.NewForUIEditor( "Shield_Enh_PerkaMenu", controller )
	local menu = self
	self:setClass( CoD.Shield_Enh_PerkaMenu )
	self.soundSet = "none"
	self:setOwner( controller )
	self:setLeftRight( 0, 1, 0, 0 )
	self:setTopBottom( 0, 1, 0, 0 )
	self:playSound( "menu_open", controller )
	self.anyChildUsesUpdateState = true
	menu:addElementToPendingUpdateStateList( self )

	local CommomCenteredPopup = CoD.CommonCenteredPopup.new( menu, controller, 0, 1, 0, 0, 0, 1, 0, 0 )
	CommomCenteredPopup.TitleText:setText( "Perkaholic Perks" )
	CommomCenteredPopup.HeaderBackground:setAlpha( 0 )
	CommomCenteredPopup.HeaderTopBar:setAlpha( 0 )
	CommomCenteredPopup.HeaderBottomBar:setAlpha( 0 )
	Widen( CommomCenteredPopup )
	self:addElement( CommomCenteredPopup )
	self.CommomCenteredPopup = CommomCenteredPopup

	local mask    = ReadMask()
	local modMask = ReadModMask()
	local perkaOn = ( Engine[@"getdvarint"]( "shield_enh_Perka" ) == 1 )
	local perkData = BuildPerkLookup()

	-- Top control bar
	local RemoveLimitBtn = CoD.DirectorSelectButtonMiniInternal.new( menu, controller, 0.5, 0.5, -660, -300, 0.5, 0.5, -395, -345 )
	RemoveLimitBtn.MiddleText:setTTF( "notosans_bold" )
	RemoveLimitBtn.MiddleTextFocus:setTTF( "notosans_bold" )
	RemoveLimitBtn:linkToElementModel( self, nil, false, function ( model )
		RemoveLimitBtn:setModel( model, controller )
	end )
	self:addElement( RemoveLimitBtn )
	self.RemoveLimitBtn = RemoveLimitBtn
	RemoveLimitBtn.id = "RemoveLimitBtn"

	local RemoveLimitMark = Box( self, -672, -664, -391, -349, 0.25, 0.85, 0.35, 1 )
	self.RemoveLimitMark = RemoveLimitMark

	local SelectedCount = Label( self, "", -290, 10, -380, -360, @"lui_alignment_center" )
	self.SelectedCount = SelectedCount

	local EnableAllBtn = CoD.DirectorSelectButtonMiniInternal.new( menu, controller, 0.5, 0.5, 20, 165, 0.5, 0.5, -395, -345 )
	EnableAllBtn.MiddleText:setTTF( "notosans_bold" )
	EnableAllBtn.MiddleText:setText( "All Perks" )
	EnableAllBtn.MiddleTextFocus:setTTF( "notosans_bold" )
	EnableAllBtn.MiddleTextFocus:setText( "All Perks" )
	EnableAllBtn:linkToElementModel( self, nil, false, function ( model )
		EnableAllBtn:setModel( model, controller )
	end )
	self:addElement( EnableAllBtn )
	self.EnableAllBtn = EnableAllBtn
	EnableAllBtn.id = "EnableAllBtn"

	local DisableAllBtn = CoD.DirectorSelectButtonMiniInternal.new( menu, controller, 0.5, 0.5, 177, 322, 0.5, 0.5, -395, -345 )
	DisableAllBtn.MiddleText:setTTF( "notosans_bold" )
	DisableAllBtn.MiddleText:setText( "No Perks" )
	DisableAllBtn.MiddleTextFocus:setTTF( "notosans_bold" )
	DisableAllBtn.MiddleTextFocus:setText( "No Perks" )
	DisableAllBtn:linkToElementModel( self, nil, false, function ( model )
		DisableAllBtn:setModel( model, controller )
	end )
	self:addElement( DisableAllBtn )
	self.DisableAllBtn = DisableAllBtn
	DisableAllBtn.id = "DisableAllBtn"

	local EnableAllModsBtn = CoD.DirectorSelectButtonMiniInternal.new( menu, controller, 0.5, 0.5, 344, 496, 0.5, 0.5, -395, -345 )
	EnableAllModsBtn.MiddleText:setTTF( "notosans_bold" )
	EnableAllModsBtn.MiddleText:setText( "^3All Mods" )
	EnableAllModsBtn.MiddleTextFocus:setTTF( "notosans_bold" )
	EnableAllModsBtn.MiddleTextFocus:setText( "^3All Mods" )
	EnableAllModsBtn:linkToElementModel( self, nil, false, function ( model )
		EnableAllModsBtn:setModel( model, controller )
	end )
	self:addElement( EnableAllModsBtn )
	self.EnableAllModsBtn = EnableAllModsBtn
	EnableAllModsBtn.id = "EnableAllModsBtn"

	local DisableAllModsBtn = CoD.DirectorSelectButtonMiniInternal.new( menu, controller, 0.5, 0.5, 508, 660, 0.5, 0.5, -395, -345 )
	DisableAllModsBtn.MiddleText:setTTF( "notosans_bold" )
	DisableAllModsBtn.MiddleText:setText( "No Mods" )
	DisableAllModsBtn.MiddleTextFocus:setTTF( "notosans_bold" )
	DisableAllModsBtn.MiddleTextFocus:setText( "No Mods" )
	DisableAllModsBtn:linkToElementModel( self, nil, false, function ( model )
		DisableAllModsBtn:setModel( model, controller )
	end )
	self:addElement( DisableAllModsBtn )
	self.DisableAllModsBtn = DisableAllModsBtn
	DisableAllModsBtn.id = "DisableAllModsBtn"

	local HintText = Label( self, "", -660, 660, -335, -315, @"lui_alignment_left", "notosans_regular" )
	self.HintText = HintText

	-- Bottom description panel (proper single-line font heights for LUI UIText)
	self.DescBack    = Box( self, -660, 660, 264, 390, 0, 0, 0, 0.48 )
	self.DescLine    = Box( self, -660, 660, 264, 267, 0.04, 0.81, 1, 0.55 )
	self.DescTitle   = Label( self, "", -644, 644, 272, 296, @"lui_alignment_left", "notosans_bold" )
	self.DescText    = Label( self, "", -644, 644, 300, 319, @"lui_alignment_left", "notosans_regular" )
	self.DescText:setRGB( 0.82, 0.82, 0.82 )
	self.DescModText = Label( self, "", -644, 644, 344, 363, @"lui_alignment_left", "notosans_regular" )
	self.DescModText:setRGB( 0.92, 0.88, 0.72 )

	local function ShowPerkInfo( index )
		local info = perkData[index]
		if info == nil then
			return
		end
		local perkEnabled = HasBit( mask, info.bit )
		local modEnabled  = HasBit( modMask, info.bit )
		local perkTag = perkEnabled and "  ^2[PERK ON]" or "  ^1[PERK OFF]"
		local modTag  = modEnabled and "  ^3[MODIFIER ON]" or "  ^7[MODIFIER OFF]"
		self.DescTitle:setText( info.displayName .. perkTag .. modTag )
		self.DescText:setText( info.description )
		self.DescModText:setText( "^3Modifier: ^7" .. info.modDescription )
	end

	local function RefreshTopControls()
		local label = perkaOn and "Remove Perks Limit: ^2ON" or "Remove Perks Limit: ^1OFF"
		RemoveLimitBtn.MiddleText:setText( label )
		RemoveLimitBtn.MiddleTextFocus:setText( label )
		if perkaOn then
			RemoveLimitMark:setRGB( 0.25, 0.85, 0.35 )
			HintText:setText( "Click a perk to toggle it ON/OFF. Click MOD to enable its Tonic/Odin modifier ability (4th loadout slot always keeps its modifier)." )
			HintText:setRGB( 0.78, 0.78, 0.78 )
		else
			RemoveLimitMark:setRGB( 0.85, 0.25, 0.25 )
			HintText:setText( "^3Remove Perks Limit is OFF - enable it above for your custom Perkaholic perks & modifiers to take effect." )
			HintText:setRGB( 1, 0.85, 0.35 )
		end

		local selectedPerks = CountBits( mask )
		local selectedMods  = CountBits( modMask )
		local perkColor = selectedPerks > 0 and "^2" or "^1"
		local modColor  = selectedMods > 0 and "^3" or "^7"
		SelectedCount:setText( perkColor .. tostring( selectedPerks ) .. "/" .. tostring( #PERKS ) .. " Perks  ^7|  " .. modColor .. tostring( selectedMods ) .. "/" .. tostring( #PERKS ) .. " Mods" )
	end

	-- 17-perk visual grid (4 cols x 5 rows, each card has Perk toggle + MOD toggle)
	self.PerkCards = {}
	local focusedIndex = 1

	local function RefreshCard( index )
		local card = self.PerkCards[index]
		local info = perkData[index]
		if card == nil or info == nil then
			return
		end
		local perkEnabled = HasBit( mask, info.bit )
		local modEnabled  = HasBit( modMask, info.bit )

		if perkEnabled then
			card.mark:setRGB( 0.25, 0.85, 0.35 )
			card.mark:setAlpha( 1 )
			if info.iconImage ~= nil then
				card.icon:setAlpha( 1 )
			end
			card.nameText:setRGB( ColorSet.T8__OFF__WHITE.r, ColorSet.T8__OFF__WHITE.g, ColorSet.T8__OFF__WHITE.b )
			card.stateText:setText( "^2ON" )
		else
			card.mark:setRGB( 0.35, 0.35, 0.35 )
			card.mark:setAlpha( 0.45 )
			if info.iconImage ~= nil then
				card.icon:setAlpha( 0.28 )
			end
			card.nameText:setRGB( 0.55, 0.55, 0.55 )
			card.stateText:setText( "^1OFF" )
		end

		if modEnabled then
			card.modBar:setRGB( 1.0, 0.78, 0.15 )
			card.modBar:setAlpha( 1 )
			card.modLabel:setRGB( 1.0, 0.82, 0.2 )
			card.modState:setRGB( 1, 1, 1 )
			card.modState:setText( "^2ON" )
		elseif perkEnabled then
			card.modBar:setRGB( 0.35, 0.35, 0.35 )
			card.modBar:setAlpha( 0.35 )
			card.modLabel:setRGB( 0.65, 0.65, 0.65 )
			card.modState:setRGB( 1, 1, 1 )
			card.modState:setText( "^1OFF" )
		else
			card.modBar:setRGB( 0.25, 0.25, 0.25 )
			card.modBar:setAlpha( 0.25 )
			card.modLabel:setRGB( 0.42, 0.42, 0.42 )
			card.modState:setRGB( 0.45, 0.45, 0.45 )
			card.modState:setText( "--" )
		end
	end

	local function RefreshAllCards()
		for index = 1, #perkData do
			RefreshCard( index )
		end
		RefreshTopControls()
		ShowPerkInfo( focusedIndex )
	end

	for index = 1, #perkData do
		local info = perkData[index]
		local col = ( index - 1 ) % 4
		local row = math.floor( ( index - 1 ) / 4 )
		local left = GRID_LEFT + col * ( COL_W + COL_GAP )
		local top  = GRID_TOP + row * ( ROW_H + ROW_GAP )

		-- Left button: toggle perk ON/OFF
		local button = CoD.DirectorSelectButtonMiniInternal.new( menu, controller, 0.5, 0.5, left, left + 232, 0.5, 0.5, top, top + ROW_H )
		button.MiddleText:setText( "" )
		button.MiddleTextFocus:setText( "" )
		button:linkToElementModel( self, nil, false, function ( model )
			button:setModel( model, controller )
		end )

		local mark = ChildBox( button, 4, 9, 8, ROW_H - 8, 0.25, 0.85, 0.35, 1 )

		local icon = LUI.UIImage.new( 0, 0, 14, 64, 0, 0, 23, 73 )
		if info.iconImage ~= nil then
			icon:setImage( info.iconImage )
			icon:setAlpha( 1 )
		else
			icon:setAlpha( 0 )
		end
		button:addElement( icon )

		local nameLeft  = info.iconImage ~= nil and 70 or 18
		local nameText  = ChildLabel( button, info.displayName, nameLeft, 226, 20, 38, @"lui_alignment_left", "notosans_bold" )
		local stateText = ChildLabel( button, "^2ON", nameLeft, 226, 62, 80, @"lui_alignment_left", "notosans_bold" )

		local cardId = "PerkaCard_" .. tostring( index )
		self:addElement( button )
		self[cardId] = button
		button.id = cardId

		button:appendEventHandler( "gain_focus", function ( element, event )
			focusedIndex = index
			ShowPerkInfo( index )
		end )
		menu:AddButtonCallbackFunction( button, controller, Enum[@"luibutton"][@"lui_key_xba_pscross"], "ui_confirm", function ( element, menu, controller, model )
			PlaySoundAlias( "uin_paint_image_flip_toggle" )
			mask = ToggleBit( mask, info.bit )
			SaveMask( mask )
			if not HasBit( mask, info.bit ) and HasBit( modMask, info.bit ) then
				modMask = ClearBit( modMask, info.bit )
				SaveModMask( modMask )
			end
			focusedIndex = index
			RefreshCard( index )
			RefreshTopControls()
			ShowPerkInfo( index )
			return true
		end, function ( element, menu, controller )
			CoD.Menu.SetButtonLabel( menu, Enum[@"luibutton"][@"lui_key_xba_pscross"], @"menu/select", nil, "ui_confirm" )
			return true
		end, false )

		-- Right button: toggle modifier slot ability ON/OFF
		local modButton = CoD.DirectorSelectButtonMiniInternal.new( menu, controller, 0.5, 0.5, left + 238, left + COL_W, 0.5, 0.5, top, top + ROW_H )
		modButton.MiddleText:setText( "" )
		modButton.MiddleTextFocus:setText( "" )
		modButton:linkToElementModel( self, nil, false, function ( model )
			modButton:setModel( model, controller )
		end )

		local modBar   = ChildBox( modButton, 6, 74, 6, 11, 0.35, 0.35, 0.35, 0.35 )
		local modLabel = ChildLabel( modButton, "MOD", 2, 78, 24, 44, @"lui_alignment_center", "notosans_bold" )
		local modState = ChildLabel( modButton, "^1OFF", 2, 78, 54, 72, @"lui_alignment_center", "notosans_bold" )

		local modId = "PerkaMod_" .. tostring( index )
		self:addElement( modButton )
		self[modId] = modButton
		modButton.id = modId

		modButton:appendEventHandler( "gain_focus", function ( element, event )
			focusedIndex = index
			ShowPerkInfo( index )
		end )
		menu:AddButtonCallbackFunction( modButton, controller, Enum[@"luibutton"][@"lui_key_xba_pscross"], "ui_confirm", function ( element, menu, controller, model )
			PlaySoundAlias( "uin_paint_image_flip_toggle" )
			modMask = ToggleBit( modMask, info.bit )
			if HasBit( modMask, info.bit ) and not HasBit( mask, info.bit ) then
				mask = SetBit( mask, info.bit )
				SaveMask( mask )
			end
			SaveModMask( modMask )
			focusedIndex = index
			RefreshCard( index )
			RefreshTopControls()
			ShowPerkInfo( index )
			return true
		end, function ( element, menu, controller )
			CoD.Menu.SetButtonLabel( menu, Enum[@"luibutton"][@"lui_key_xba_pscross"], @"menu/select", nil, "ui_confirm" )
			return true
		end, false )

		self.PerkCards[index] = {
			button    = button,
			mark      = mark,
			icon      = icon,
			nameText  = nameText,
			stateText = stateText,
			modButton = modButton,
			modBar    = modBar,
			modLabel  = modLabel,
			modState  = modState,
		}
	end

	-- Top control callbacks
	menu:AddButtonCallbackFunction( RemoveLimitBtn, controller, Enum[@"luibutton"][@"lui_key_xba_pscross"], "ui_confirm", function ( element, menu, controller, model )
		PlaySoundAlias( "uin_paint_image_flip_toggle" )
		perkaOn = not perkaOn
		SavePerkaEnabled( perkaOn and 1 or 0 )
		RefreshTopControls()
		return true
	end, function ( element, menu, controller )
		CoD.Menu.SetButtonLabel( menu, Enum[@"luibutton"][@"lui_key_xba_pscross"], @"menu/select", nil, "ui_confirm" )
		return true
	end, false )

	menu:AddButtonCallbackFunction( EnableAllBtn, controller, Enum[@"luibutton"][@"lui_key_xba_pscross"], "ui_confirm", function ( element, menu, controller, model )
		PlaySoundAlias( "uin_paint_image_flip_toggle" )
		mask = ALL_MASK
		SaveMask( mask )
		RefreshAllCards()
		return true
	end, function ( element, menu, controller )
		CoD.Menu.SetButtonLabel( menu, Enum[@"luibutton"][@"lui_key_xba_pscross"], @"menu/select", nil, "ui_confirm" )
		return true
	end, false )

	menu:AddButtonCallbackFunction( DisableAllBtn, controller, Enum[@"luibutton"][@"lui_key_xba_pscross"], "ui_confirm", function ( element, menu, controller, model )
		PlaySoundAlias( "uin_paint_image_flip_toggle" )
		mask = 0
		modMask = 0
		SaveMask( mask )
		SaveModMask( modMask )
		RefreshAllCards()
		return true
	end, function ( element, menu, controller )
		CoD.Menu.SetButtonLabel( menu, Enum[@"luibutton"][@"lui_key_xba_pscross"], @"menu/select", nil, "ui_confirm" )
		return true
	end, false )

	menu:AddButtonCallbackFunction( EnableAllModsBtn, controller, Enum[@"luibutton"][@"lui_key_xba_pscross"], "ui_confirm", function ( element, menu, controller, model )
		PlaySoundAlias( "uin_paint_image_flip_toggle" )
		if mask == 0 then
			mask = ALL_MASK
			SaveMask( mask )
		end
		modMask = mask
		SaveModMask( modMask )
		RefreshAllCards()
		return true
	end, function ( element, menu, controller )
		CoD.Menu.SetButtonLabel( menu, Enum[@"luibutton"][@"lui_key_xba_pscross"], @"menu/select", nil, "ui_confirm" )
		return true
	end, false )

	menu:AddButtonCallbackFunction( DisableAllModsBtn, controller, Enum[@"luibutton"][@"lui_key_xba_pscross"], "ui_confirm", function ( element, menu, controller, model )
		PlaySoundAlias( "uin_paint_image_flip_toggle" )
		modMask = 0
		SaveModMask( modMask )
		RefreshAllCards()
		return true
	end, function ( element, menu, controller )
		CoD.Menu.SetButtonLabel( menu, Enum[@"luibutton"][@"lui_key_xba_pscross"], @"menu/select", nil, "ui_confirm" )
		return true
	end, false )

	RefreshAllCards()

	self.__defaultFocus = self.PerkaCard_1 or RemoveLimitBtn

	self:appendEventHandler( "input_source_changed", function ( element, event )
		event.menu = event.menu or menu
		menu:updateElementState( self, event )
	end )
	self:subscribeToModel( Engine[@"getmodelforcontroller"]( controller ).LastInput, function ( model )
		menu:updateElementState( self, {
			name = "model_validation",
			menu = menu,
			controller = controller,
			modelValue = model:get(),
			modelName = "LastInput"
		} )
	end, false )
	menu:AddButtonCallbackFunction( self, controller, Enum[@"luibutton"][@"lui_key_xbb_pscircle"], nil, function ( element, menu, controller, model )
		GoBack( self, controller )
		ClearMenuSavedState( menu )
		ForceNotifyGlobalModel( controller, "GametypeSettings.Update" )
		return true
	end, function ( element, menu, controller )
		CoD.Menu.SetButtonLabel( menu, Enum[@"luibutton"][@"lui_key_xbb_pscircle"], @"menu/back", nil, nil )
		return true
	end, false )
	CommomCenteredPopup.buttons:setModel( self.buttonModel, controller )
	if CoD.isPC then
		CommomCenteredPopup.id = "CommomCenteredPopup"
	end
	self:processEvent( {
		name = "menu_loaded",
		controller = controller
	} )

	if CoD.isPC and ( IsKeyboard( controller ) or self.ignoreCursor ) then
		self:restoreState( controller )
	end
	LUI.OverrideFunction_CallOriginalSecond( self, "close", self.__onClose )
	if PostLoadFunc then
		PostLoadFunc( self, controller )
	end

	CoD.EnhModPrintInfo( "Called", "Shield's Enh Perkaholic Perks Menu" )
	return self
end

CoD.Shield_Enh_PerkaMenu.__resetProperties = function ( self )

end

CoD.Shield_Enh_PerkaMenu.__clipsPerState = {
	DefaultState = {
		DefaultClip = function ( self, controller )
			self:__resetProperties()
			self:setupElementClipCounter( 0 )
		end
	}
}

CoD.Shield_Enh_PerkaMenu.__onClose = function ( self )
	self.CommomCenteredPopup:close()
	self.RemoveLimitBtn:close()
	self.RemoveLimitMark:close()
	self.SelectedCount:close()
	self.EnableAllBtn:close()
	self.DisableAllBtn:close()
	self.EnableAllModsBtn:close()
	self.DisableAllModsBtn:close()
	self.HintText:close()
	if self.PerkCards then
		for index = 1, #self.PerkCards do
			local card = self.PerkCards[index]
			card.mark:close()
			card.icon:close()
			card.nameText:close()
			card.stateText:close()
			card.button:close()
			card.modBar:close()
			card.modLabel:close()
			card.modState:close()
			card.modButton:close()
		end
	end
	self.DescBack:close()
	self.DescLine:close()
	self.DescTitle:close()
	self.DescText:close()
	self.DescModText:close()
end
