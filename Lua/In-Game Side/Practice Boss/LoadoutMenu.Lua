--[[
      .\hksc.exe '.\Scripts\LoadoutMenu.Lua' -o 'c:\Program Files (x86)\Call of Duty Black Ops 4\project-bo4\mods\EnhancementModT8\Lua\LoadoutMenu.luac'
]]

------------------------

if CoD.isFrontend or CoD.isMultiplayer or CoD.isWarzone then
	return
end

CoD.InitEnhLuaFile()

------------------------

local CARDS = 16

local function SendLoadoutOption( id )
	CoD.BaseUtility.SendCustomMenuResponse( Engine[@"getprimarycontroller"](), "shield_enh_loadout", "blah", id )
end

-- ids are in PracticeBosses.gsc
local function GetSections()
	local sections = {
		{ title = "CURRENT WEAPON", rows = {
			{ { "Pack", 1, "vulture_pap" }, { "Unpack", 0, "vulture_pap" } },
			{ { "Cryofreeze", 106, @"t7_icon_zm_aat_thunder_wall" }, { "Kill-O-Watt", 107, @"t7_icon_zm_aat_dead_wire" } },
			{ { "Fire Bomb", 108, @"t7_icon_zm_aat_blast_furnace" }, { "Brain Decay", 109, @"t7_icon_zm_aat_turned" } }
		} },
		{ title = "PERKS", rows = {
			{ { "Perk 1", 102 }, { "Perk 2", 103 }, { "Perk 3", 104 }, { "Perk 4", 105 } },
			{ { "All Four", 2, "vulture_perk" }, { "Remove", 3 } },
			{ { "Perkaholic", 4, "ui_icon_elixirs_near_perkaholic" } }
		} },
		{ title = "SHIELD", rows = {
			{ { "Give", 100, @"i_wpn_t8_sig_battle_shield_glass_c" }, { "Remove", 101 } }
		} }
	}
	if Engine[@"getdvarint"]( "shield_enh_ClassicMode" ) == 1 then
		table.insert( sections, { title = "CLASSIC PERKS", rows = {
			{ { "Juggernog", 111, @"jugg_classic" }, { "Speed Cola", 116, @"speed_classic" } },
			{ { "Double Tap", 112, @"double_classic" }, { "Who's Who", 113, @"who_classic" } },
			{ { "Vulture Aid", 115, @"vult_classic" }, { "Elemental Pop", 114, @"elem_classic" } },
			{ { "All Six", 110, "vulture_perk" }, { "Remove", 117 } }
		} } )
	end
	return sections
end

------------------------

CoD.SetupEnhLoadoutMenu = function ( hud, controller )
	hud:subscribeToGlobalModel( controller, "PerController", "scriptNotify", function ( model )
		if CoD.ModelUtility.IsParamModelEqualToHashString( model, @"shield_enh_loadout_request" ) and not CoD.EnhLoadoutOpen then
			OpenPopup( hud, "ShieldEnhLoadoutOptions", controller )
		end
	end )
end

------------------------

-- 1080p, from the middle
local TOP = -428
local SIDE_LEFT, SIDE_WIDTH, SIDE_GAP = -680, 380, 8
local GRID_LEFT, GRID_WIDTH = -276, 956
local TAB_TOP, TAB_HEIGHT, TAB_GAP = -394, 40, 8
local CARD_TOP, CARD_WIDTH, CARD_HEIGHT, CARD_GAP, CARD_COLUMNS = -290, 230, 168, 12, 4

CoD.ShieldEnhLoadoutOptions = InheritFrom( CoD.Menu )
LUI.createMenu.ShieldEnhLoadoutOptions = function ( controller )
	local UI = CoD.EnhMenuUI
	local self = UI.NewMenu( "ShieldEnhLoadoutOptions", "LOADOUT", controller )
	CoD.EnhLoadoutOpen = true

	local Hint = LUI.UIText.new( 0.5, 0.5, GRID_LEFT, GRID_LEFT + GRID_WIDTH, 0.5, 0.5, TOP, TOP + 22 )
	Hint:setRGB( 0.65, 0.63, 0.6 )
	Hint:setTTF( "notosans_bold" )
	Hint:setAlignment( Enum[@"luialignment"][@"lui_alignment_left"] )
	Hint:setText( "You get everything right away, pick as much as you want." )
	self:addElement( Hint )
	self.Hint = Hint

	local function Give( id, name )
		SendLoadoutOption( id )
		Hint:setRGB( 1, 0.8, 0.3 )
		Hint:setText( "Last picked: " .. name )
	end

	-- options on the left
	local sections = GetSections()
	local rowHeight = #sections > 3 and 52 or 76
	local top, options = TOP, 0
	local firstOption = nil
	for index = 1, #sections do
		local section = sections[index]
		local Caption = LUI.UIText.new( 0.5, 0.5, SIDE_LEFT, SIDE_LEFT + SIDE_WIDTH, 0.5, 0.5, top, top + 20 )
		Caption:setRGB( 1, 0.8, 0.3 )
		Caption:setTTF( "notosans_bold" )
		Caption:setAlignment( Enum[@"luialignment"][@"lui_alignment_left"] )
		Caption:setText( section.title )
		self:addElement( Caption )
		top = top + 28
		for row = 1, #section.rows do
			local buttons = section.rows[row]
			local width = ( SIDE_WIDTH - ( #buttons - 1 ) * SIDE_GAP ) / #buttons
			for column = 1, #buttons do
				local name, id, image = buttons[column][1], buttons[column][2], buttons[column][3]
				options = options + 1
				local button = UI.NewButton( self, controller, "Option" .. options, SIDE_LEFT + ( column - 1 ) * ( width + SIDE_GAP ), top, width, rowHeight, function ()
					Give( id, section.title .. ", " .. name )
				end )
				UI.SetButtonText( button, name )
				local middle = rowHeight / 2
				if image then
					button.Picture = UI.Picture( button, 10, 44 - width, middle - 17, middle + 17 )
					UI.SetPicture( button.Picture, image )
					UI.PlaceText( button, 52, -4, @"lui_alignment_left" )
				else
					UI.PlaceText( button, 2, -2, @"lui_alignment_center" )
				end
				firstOption = firstOption or button
			end
			top = top + rowHeight + SIDE_GAP
		end
		top = top + 14
	end

	-- weapons on the right
	local tabs = CoD.EnhWeaponPages( controller, CARDS )
	local tabButtons, cards = {}, {}
	local currentTab = 1

	local function ShowTab( tab )
		currentTab = tab
		for index = 1, #tabButtons do
			tabButtons[index].Mark:setAlpha( index == tab and 1 or 0 )
		end
		for index = 1, #cards do
			local weapon = tabs[tab].weapons[index]
			cards[index].weapon = weapon
			UI.ShowButton( cards[index], controller, weapon ~= nil )
			if weapon ~= nil then
				cards[index].name = Engine[@"hash_4F9F1239CFD921FE"]( weapon.name )
				UI.SetPicture( cards[index].Picture, weapon.image )
				UI.SetButtonText( cards[index], cards[index].name )
			end
		end
	end

	-- two rows of tabs
	local tabColumns = math.ceil( #tabs / 2 )
	local tabWidth = ( GRID_WIDTH - ( tabColumns - 1 ) * TAB_GAP ) / tabColumns
	for index = 1, #tabs do
		local column = ( index - 1 ) % tabColumns
		local row = math.floor( ( index - 1 ) / tabColumns )
		local tab = UI.NewButton( self, controller, "Tab" .. index, GRID_LEFT + column * ( tabWidth + TAB_GAP ), TAB_TOP + row * ( TAB_HEIGHT + TAB_GAP ), tabWidth, TAB_HEIGHT, function ()
			ShowTab( index )
		end )
		tab.MiddleText:setTopBottom( 0.5, 0.5, -10, 10 )
		tab.MiddleTextFocus:setTopBottom( 0.5, 0.5, -10, 10 )
		UI.SetButtonText( tab, tabs[index].title )
		tab.Mark = UI.Box( tab, 0, 0, TAB_HEIGHT - 4, TAB_HEIGHT, 1, 0.8, 0.3, 0 )
		tabButtons[index] = tab
	end

	for index = 1, CARDS do
		local column = ( index - 1 ) % CARD_COLUMNS
		local row = math.floor( ( index - 1 ) / CARD_COLUMNS )
		local card = nil
		card = UI.NewButton( self, controller, "Weapon" .. index, GRID_LEFT + column * ( CARD_WIDTH + CARD_GAP ), CARD_TOP + row * ( CARD_HEIGHT + CARD_GAP ), CARD_WIDTH, CARD_HEIGHT, function ()
			-- weapons are 200+
			Give( 200 + card.weapon.id, card.name )
		end )
		card.MiddleText:setTopBottom( 1, 1, -34, -14 )
		card.MiddleTextFocus:setTopBottom( 1, 1, -34, -14 )
		card.Picture = UI.Picture( card, 20, -20, 24, 122 )
		cards[index] = card
	end

	ShowTab( 1 )
	UI.TabKeys( self, controller, function ( step )
		ShowTab( ( currentTab - 1 + step ) % #tabs + 1 )
	end )
	UI.FinishMenu( self, controller, cards[1].weapon and cards[1] or firstOption )
	return self
end

CoD.ShieldEnhLoadoutOptions.__resetProperties = function ( self )

end

CoD.ShieldEnhLoadoutOptions.__clipsPerState = {
	DefaultState = {
		DefaultClip = function ( self, controller )
			self:__resetProperties()
			self:setupElementClipCounter( 0 )
		end
	}
}

CoD.ShieldEnhLoadoutOptions.__onClose = function ( self )
	CoD.EnhLoadoutOpen = nil
	CoD.EnhMenuUI.CloseMenu( self )
end
