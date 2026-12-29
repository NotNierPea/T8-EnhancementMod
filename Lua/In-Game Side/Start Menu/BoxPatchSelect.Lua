--[[
      .\hksc.exe '.\Scripts\BoxPatchSelect.Lua' -o 'c:\Program Files (x86)\Call of Duty Black Ops 4\project-bo4\mods\EnhancementModT8\Lua\BoxPatchSelect.luac'
]]

------------------------

if CoD.isFrontend or CoD.isMultiplayer or CoD.isWarzone then
	return
end

CoD.InitEnhLuaFile()

------------------------

local SLOTS = { "NEXT BOX", "2ND BOX", "3RD BOX" }
local CARDS = 15

-- weapon ids in the 3 slots, 0 is empty
CoD.EnhBoxSlots = CoD.EnhBoxSlots or { 0, 0, 0 }

local function SendBoxPatchOption( response, id )
	CoD.BaseUtility.SendCustomMenuResponse( Engine[@"getprimarycontroller"](), "shield_enh_boxpatch", response, id )
end

local function WeaponName( weapon )
	return Engine[@"hash_4F9F1239CFD921FE"]( weapon.name )
end

------------------------

CoD.SetupSubModelForSave_BoxPatch = function(hud, controller)
	CoD.EnhBoxSlots = { 0, 0, 0 }
	hud:subscribeToGlobalModel(controller, "PerController", "scriptNotify", function ( model )
		if CoD.ModelUtility.IsParamModelEqualToHashString( model, @"shield_enh_saved_weapons" ) then
			local scriptData = CoD.GetScriptNotifyData(model)
			Engine[@"setdvar"]("shield_enh_saved_weapon" .. scriptData[1], scriptData[2])
		elseif CoD.ModelUtility.IsParamModelEqualToHashString( model, @"shield_enh_box_slots" ) then
			local scriptData = CoD.GetScriptNotifyData(model)
			CoD.EnhBoxSlots = { scriptData[1] or 0, scriptData[2] or 0, scriptData[3] or 0 }
			if CoD.EnhBoxMenuRefresh then
				CoD.EnhBoxMenuRefresh()
			end
		end
	end)
end

------------------------

-- 1080p, from the middle
local LEFT, WIDTH = -680, 1360
local SLOT_TOP, SLOT_WIDTH, SLOT_HEIGHT, SLOT_STEP, CLEAR_WIDTH = -390, 348, 150, 460, 86
local TAB_TOP, TAB_HEIGHT, TAB_GAP = -212, 46, 8
local CARD_TOP, CARD_WIDTH, CARD_HEIGHT, CARD_GAP, CARD_COLUMNS = -146, 260, 176, 15, 5

CoD.ShieldEnhBoxPatchOptions = InheritFrom( CoD.Menu )
LUI.createMenu.ShieldEnhBoxPatchOptions = function ( controller )
	local UI = CoD.EnhMenuUI
	local self = UI.NewMenu( "ShieldEnhBoxPatchOptions", "BOX PATCH", controller )

	local Hint = LUI.UIText.new( 0.5, 0.5, LEFT, LEFT + WIDTH, 0.5, 0.5, SLOT_TOP - 38, SLOT_TOP - 16 )
	Hint:setRGB( 0.65, 0.63, 0.6 )
	Hint:setTTF( "notosans_bold" )
	Hint:setAlignment( Enum[@"luialignment"][@"lui_alignment_left"] )
	Hint:setText( "Pick the weapons for the next three box spins, the box always gives them." )
	self:addElement( Hint )
	self.Hint = Hint

	local tabs = CoD.EnhWeaponPages( controller, CARDS )
	local byId = {}
	for index = 1, #tabs do
		for row = 1, #tabs[index].weapons do
			byId[tabs[index].weapons[row].id] = tabs[index].weapons[row]
		end
	end

	local slots, tabButtons, cards = {}, {}, {}
	local selected, currentTab = 1, 1

	local function FirstEmpty()
		for index = 1, #SLOTS do
			if CoD.EnhBoxSlots[index] == 0 then
				return index
			end
		end
	end

	local function RefreshSlots()
		for index = 1, #SLOTS do
			local slot = slots[index]
			local weapon = byId[CoD.EnhBoxSlots[index]]
			UI.SetPicture( slot.Picture, weapon and weapon.image )
			UI.SetButtonText( slot, weapon and WeaponName( weapon ) or "Empty" )
			slot.Mark:setAlpha( index == selected and 1 or 0 )
			if index == selected then
				slot.Caption:setRGB( 1, 0.8, 0.3 )
			else
				slot.Caption:setRGB( 0.65, 0.63, 0.6 )
			end
			UI.ShowButton( slot.Clear, controller, weapon ~= nil )
		end
		-- which slots a weapon is in
		for index = 1, #cards do
			local text = ""
			local weapon = cards[index].weapon
			for slot = 1, #SLOTS do
				if weapon ~= nil and CoD.EnhBoxSlots[slot] == weapon.id then
					text = text .. ( text == "" and "" or ", " ) .. SLOTS[slot]
				end
			end
			cards[index].Used:setText( text )
			cards[index].Mark:setAlpha( text == "" and 0 or 1 )
		end
	end

	local function SetSlot( index, id )
		CoD.EnhBoxSlots[index] = id
		SendBoxPatchOption( "boxpatch_" .. index .. "_enh", id )
	end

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
				UI.SetPicture( cards[index].Picture, weapon.image )
				UI.SetButtonText( cards[index], WeaponName( weapon ) )
			end
		end
		RefreshSlots()
	end

	for index = 1, #SLOTS do
		local left = LEFT + ( index - 1 ) * SLOT_STEP
		local slot = UI.NewButton( self, controller, "Slot" .. index, left, SLOT_TOP, SLOT_WIDTH, SLOT_HEIGHT, function ()
			selected = index
			RefreshSlots()
		end )
		slot.MiddleText:setTopBottom( 1, 1, -34, -14 )
		slot.MiddleTextFocus:setTopBottom( 1, 1, -34, -14 )
		slot.Picture = UI.Picture( slot, 40, -40, 36, 108 )
		slot.Caption = UI.Label( slot, SLOTS[index], 14, -14, 12, 32 )
		slot.Mark = UI.Box( slot, 0, 0, 0, 4, 1, 0.8, 0.3, 1 )
		slot.Clear = UI.NewButton( self, controller, "Clear" .. index, left + SLOT_WIDTH + 6, SLOT_TOP, CLEAR_WIDTH, SLOT_HEIGHT, function ()
			selected = index
			SetSlot( index, 0 )
			RefreshSlots()
		end )
		UI.SetButtonText( slot.Clear, "Clear" )
		slots[index] = slot
	end

	local tabWidth = ( WIDTH - ( #tabs - 1 ) * TAB_GAP ) / #tabs
	for index = 1, #tabs do
		local tab = UI.NewButton( self, controller, "Tab" .. index, LEFT + ( index - 1 ) * ( tabWidth + TAB_GAP ), TAB_TOP, tabWidth, TAB_HEIGHT, function ()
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
		card = UI.NewButton( self, controller, "Weapon" .. index, LEFT + column * ( CARD_WIDTH + CARD_GAP ), CARD_TOP + row * ( CARD_HEIGHT + CARD_GAP ), CARD_WIDTH, CARD_HEIGHT, function ()
			SetSlot( selected, card.weapon.id )
			selected = FirstEmpty() or selected
			RefreshSlots()
		end )
		card.MiddleText:setTopBottom( 1, 1, -34, -14 )
		card.MiddleTextFocus:setTopBottom( 1, 1, -34, -14 )
		card.Picture = UI.Picture( card, 24, -24, 34, 128 )
		card.Used = UI.Label( card, "", 12, -12, 10, 28 )
		card.Used:setRGB( 1, 0.8, 0.3 )
		card.Mark = UI.Box( card, 0, 0, 0, 4, 1, 0.8, 0.3, 0 )
		cards[index] = card
	end

	selected = FirstEmpty() or 1
	ShowTab( 1 )
	CoD.EnhBoxMenuRefresh = RefreshSlots
	SendBoxPatchOption( "boxpatch_sync_enh", 0 )

	UI.TabKeys( self, controller, function ( step )
		ShowTab( ( currentTab - 1 + step ) % #tabs + 1 )
	end )
	UI.FinishMenu( self, controller, cards[1] )

	CoD.EnhModPrintInfo( "Called", "Shield BoxPatch Menu" )
	return self
end

CoD.ShieldEnhBoxPatchOptions.__resetProperties = function ( self )

end

CoD.ShieldEnhBoxPatchOptions.__clipsPerState = {
	DefaultState = {
		DefaultClip = function ( self, controller )
			self:__resetProperties()
			self:setupElementClipCounter( 0 )
		end
	}
}

CoD.ShieldEnhBoxPatchOptions.__onClose = function ( self )
	CoD.EnhBoxMenuRefresh = nil
	CoD.EnhMenuUI.CloseMenu( self )
end
