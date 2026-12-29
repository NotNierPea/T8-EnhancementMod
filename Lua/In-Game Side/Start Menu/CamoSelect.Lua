--[[
      .\hksc.exe '.\Scripts\CamoSelect.Lua' -o 'c:\Program Files (x86)\Call of Duty Black Ops 4\project-bo4\mods\EnhancementModT8\Lua\CamoSelect.luac'
]]

------------------------

if CoD.isFrontend or CoD.isMultiplayer or CoD.isWarzone then
	return
end

CoD.InitEnhLuaFile()

------------------------

local SLOTS, CARDS, STAGES = 3, 24, 9
local REACTS, DEFAULT = 1000, 2000

local OPTIONS_TABLE = "gamedata/weapons/common/camoOptions.csv"
local CUSTOM_TABLE = "gamedata/shield/custom_camos.csv"

-- weapon id, camo id, picked in the menu, reacts, in hand
CoD.EnhCamoSlots = CoD.EnhCamoSlots or {}

local function SendCamoOption( response, id )
	CoD.BaseUtility.SendCustomMenuResponse( Engine[@"getprimarycontroller"](), "shield_enh_class_changes", response, id )
end

------------------------

-- mastercrafts that need their own gun model
local NEEDS_MODEL = {}
for _, id in ipairs( { 96, 97, 99, 102, 105, 202, 203, 204, 205, 206, 207, 319, 320, 322, 325, 326, 327, 329, 337, 341, 367, 372, 374, 376, 378 } ) do
	NEEDS_MODEL[id] = true
end

-- pack a punch ones, not in the tables
local PAP_CAMOS = {
	{ "Voyage", @"t8_menu_zm_loadscreen_zodt8", 146, { "Purple", "Red", "Green", "Yellow", "Pink" } },
	{ "IX", @"t8_menu_zm_loadscreen_dlc0", 151, { "Blue", "Red", "Green", "Purple", "Orange" } },
	{ "Blood", @"t8_menu_zm_loadscreen_escape", 156, { "Yellow", "Red", "Yellow 2", "Green", "Purple" } },
	{ "Classified", @"t8_menu_zm_loadscreen_office", 161, { "1", "2", "3", "4", "5" } },
	{ "Dead", @"t8_menu_zm_loadscreen_mansion", 280, { "Green", "Purple", "Red", "Blue", "Orange" } },
	{ "Ancient Evil", @"t8_menu_zm_loadscreen_red", 74, { "Purple", "Blue", "Orange", "Yellow", "Green" } },
	{ "Alpha Omega", @"hash_c13a3bf6f2906c8e", 345, { "" } },
	{ "Tag", @"t8_menu_zm_loadscreen_orange", 394, { "" } }
}

local function CamoIndex( ref )
	return tonumber( Engine[@"tablelookup"]( OPTIONS_TABLE, 0, 1, "camo", 2, ref ) )
end

-- looks of a reactive camo, no doubles
local function CamoStages( id )
	local stages, seen = {}, {}
	local ref = Engine[@"tablelookup"]( OPTIONS_TABLE, 4, 1, "camo", 0, id )
	local bundle = ref and ref ~= @"hash_0" and ref ~= "" and Engine[@"hash_2E00B2F29271C60B"]( ref )
	if bundle and bundle.stages then
		for index = 1, #bundle.stages do
			local stage = bundle.stages[index]
			local camo = stage[@"disabled"] ~= 1 and stage[@"camooption"] and CamoIndex( stage[@"camooption"] )
			if camo and not seen[camo] and not NEEDS_MODEL[camo] then
				seen[camo] = true
				table.insert( stages, camo )
			end
		end
	end
	if #stages == 0 and not NEEDS_MODEL[id] then
		stages[1] = id
	end
	return stages
end

local function BuildCamoTabs()
	local titles = { "BASIC", "MASTERY", "BLACK MARKET", "REACTIVE", "MASTERCRAFT", "PACK-A-PUNCH", "CUSTOM" }
	local categories = { perf = 1, tech = 1, mstr = 2, lootbase = 3, active = 4, theme = 5 }
	local tabs = {}
	for index = 1, #titles do
		tabs[index] = { title = titles[index], camos = {} }
	end
	table.insert( tabs[1].camos, { id = 0, name = "No Camo", stages = { 0 } } )

	local columns = Enum[@"attachmenttablecolumn_e"]
	local function Cell( row, column )
		return Engine[@"hash_4C6F8EC444864600"]( CoD.attachmentTable, row, columns[column] )
	end
	for _, row in ipairs( Engine[@"tablefindrows"]( CoD.attachmentTable, 1, "camo" ) or {} ) do
		local id = CamoIndex( Cell( row, @"hash_2419575E672F6FA2" ) )
		local tab = categories[Cell( row, @"attachmenttable_column_weaponoption_category" )]
		if id and tab then
			local stages = tab == 1 and { id } or CamoStages( id )
			if #stages > 0 then
				table.insert( tabs[tab].camos, {
					id = NEEDS_MODEL[id] and stages[1] or id,
					fixed = tab == 5,
					name = Engine[@"hash_4F9F1239CFD921FE"]( Cell( row, @"attachmenttable_column_name" ) ),
					image = Cell( row, @"attachmenttable_column_image" ),
					stages = stages
				} )
			end
		end
	end

	for _, map in ipairs( PAP_CAMOS ) do
		for index = 1, #map[4] do
			local id = map[3] + index - 1
			local name = map[4][index] == "" and map[1] or map[1] .. " " .. map[4][index]
			table.insert( tabs[6].camos, { id = id, name = name, image = map[2], stages = { id } } )
		end
	end

	-- from the support mod
	for row = 0, ( tonumber( Engine[@"gettablerowcount"]( CUSTOM_TABLE ) ) or 0 ) - 1 do
		local id = tonumber( Engine[@"tablelookupgetcolumnvalueforrow"]( CUSTOM_TABLE, row, 0 ) )
		local event = Engine[@"tablelookupgetcolumnvalueforrow"]( CUSTOM_TABLE, row, 4 ) or ""
		if id and id > 0 and event == "" then
			table.insert( tabs[7].camos, {
				id = id,
				name = Engine[@"tablelookupgetcolumnvalueforrow"]( CUSTOM_TABLE, row, 1 ) or "",
				image = Engine[@"tablelookupgetcolumnvalueforrow"]( CUSTOM_TABLE, row, 2 ),
				stages = { id }
			} )
		end
	end

	for index = #tabs, 1, -1 do
		if #tabs[index].camos == 0 then
			table.remove( tabs, index )
		end
	end
	return tabs
end

------------------------

CoD.SetupSubModelForSave_Camo = function(hud, controller)
	CoD.EnhCamoSlots = {}
	hud:subscribeToGlobalModel(controller, "PerController", "scriptNotify", function ( model )
		if CoD.ModelUtility.IsParamModelEqualToHashString( model, @"shield_enh_camo_slots" ) then
			local scriptData = CoD.GetScriptNotifyData(model)
			local flags = scriptData[4] or 0
			CoD.EnhCamoSlots[scriptData[1]] = {
				weapon = scriptData[2],
				camo = scriptData[3],
				picked = flags % 2 == 1,
				reacts = math.floor( flags / 2 ) % 2 == 1,
				held = math.floor( flags / 4 ) % 2 == 1
			}
			if CoD.EnhCamoMenuRefresh then
				CoD.EnhCamoMenuRefresh()
			end
		end
	end)
end

------------------------

-- 1080p, from the middle
local LEFT, WIDTH = -680, 1360
local SLOT_TOP, SLOT_WIDTH, SLOT_HEIGHT, SLOT_STEP, RESET_WIDTH = -390, 340, 142, 460, 94
local TAB_TOP, TAB_HEIGHT, TAB_GAP = -236, 42, 8
local BAR_TOP, BAR_HEIGHT, STAGE_LEFT, STAGE_WIDTH, STAGE_GAP = -186, 38, 90, 88, 6
local CARD_TOP, CARD_WIDTH, CARD_HEIGHT, CARD_GAP, CARD_COLUMNS = -138, 216, 131, 12, 6

CoD.ShieldEnhCamoOptions = InheritFrom( CoD.Menu )
LUI.createMenu.ShieldEnhCamoOptions = function ( controller )
	local UI = CoD.EnhMenuUI
	local self = UI.NewMenu( "ShieldEnhCamoOptions", "CAMOS", controller )

	local Hint = LUI.UIText.new( 0.5, 0.5, LEFT, LEFT + WIDTH, 0.5, 0.5, SLOT_TOP - 38, SLOT_TOP - 16 )
	Hint:setRGB( 0.65, 0.63, 0.6 )
	Hint:setTTF( "notosans_bold" )
	Hint:setAlignment( Enum[@"luialignment"][@"lui_alignment_left"] )
	Hint:setText( "Pick a weapon, then a camo. It stays on after Pack-a-Punch." )
	self:addElement( Hint )
	self.Hint = Hint

	CoD.EnhCamoTabs = CoD.EnhCamoTabs or BuildCamoTabs()
	local tabs = CoD.EnhCamoTabs

	local weapons, byCamo = {}, {}
	for _, tab in ipairs( CoD.EnhWeaponTabs( controller ) ) do
		for _, weapon in ipairs( tab.weapons ) do
			weapons[weapon.id] = weapon
		end
	end
	for _, tab in ipairs( tabs ) do
		for _, camo in ipairs( tab.camos ) do
			byCamo[camo.id] = byCamo[camo.id] or camo
			for _, stage in ipairs( camo.stages ) do
				byCamo[stage] = byCamo[stage] or camo
			end
		end
	end

	local slots, tabButtons, cards, stages, last = {}, {}, {}, {}, {}
	local selected, currentTab, currentPage = 1, 1, 1
	local StageLabel, PageLabel, Previous, Next = nil, nil, nil, nil

	local function Info( index )
		return CoD.EnhCamoSlots[index - 1] or { weapon = 0, camo = 0 }
	end

	local function Has( camo, id )
		if camo.id == id then
			return true
		end
		for _, stage in ipairs( camo.stages ) do
			if stage == id then
				return true
			end
		end
		return false
	end

	-- some looks are in two camos
	local function SlotCamo( index )
		local id = Info( index ).camo
		if last[index] and Has( last[index], id ) then
			return last[index]
		end
		return byCamo[id]
	end

	local function HasStages( camo )
		return camo ~= nil and #camo.stages > 1
	end

	local function CanReact( camo )
		return HasStages( camo ) and not camo.fixed
	end

	local function CamoText( index )
		local info, camo = Info( index ), SlotCamo( index )
		if camo == nil then
			return "Camo " .. info.camo
		end
		if HasStages( camo ) then
			if info.reacts then
				return camo.name .. " (Reactive)"
			end
			for stage = 1, #camo.stages do
				if camo.stages[stage] == info.camo then
					return camo.name .. " " .. stage
				end
			end
		end
		return camo.name
	end

	local function WeaponInfo( id )
		if weapons[id] then
			return Engine[@"hash_4F9F1239CFD921FE"]( weapons[id].name ), weapons[id].image
		end
		-- not in the weapon tables
		if id > 1000 then
			return Engine[@"hash_4F9F1239CFD921FE"]( GetItemNameFromIndex( Enum[@"statindexoffset"][@"hash_13057ABF96AF8289"], id - 1000 ) ), GetWeaponItemImageFromIndex( id - 1000 )
		end
		return "Weapon", nil
	end

	local function Refresh()
		if Info( selected ).weapon == 0 then
			for index = SLOTS, 1, -1 do
				if Info( index ).weapon ~= 0 then
					selected = index
				end
			end
		end
		for index = 1, SLOTS do
			local slot, info = slots[index], Info( index )
			local used = info.weapon ~= 0
			UI.ShowButton( slot, controller, used )
			UI.ShowButton( slot.Reset, controller, used and info.picked == true )
			if used then
				local name, image = WeaponInfo( info.weapon )
				UI.SetPicture( slot.Picture, image )
				UI.SetButtonText( slot, name )
				slot.Camo:setText( CamoText( index ) )
				slot.Caption:setText( info.held and "IN HAND" or "WEAPON " .. index )
				slot.Mark:setAlpha( index == selected and 1 or 0 )
			end
		end

		for index = 1, #cards do
			local text = ""
			for slot = 1, SLOTS do
				if cards[index].camo ~= nil and Info( slot ).weapon ~= 0 and SlotCamo( slot ) == cards[index].camo then
					text = text .. ( text == "" and "" or ", " ) .. slot
				end
			end
			cards[index].Used:setText( text )
			cards[index].Mark:setAlpha( text == "" and 0 or 1 )
		end

		local info, camo = Info( selected ), SlotCamo( selected )
		local show = info.weapon ~= 0 and HasStages( camo )
		StageLabel:setAlpha( show and 1 or 0 )
		for index = 1, #stages do
			local stage = nil
			if show and index > 1 then
				stage = camo.stages[index - 1]
			elseif show and CanReact( camo ) then
				stage = camo.id
			end
			stages[index].camo = stage
			UI.ShowButton( stages[index], controller, stage ~= nil )
			local on = index == 1 and info.reacts or index > 1 and not info.reacts and stage == info.camo
			stages[index].Mark:setAlpha( stage ~= nil and on and 1 or 0 )
		end
	end

	local function PageCount( tab )
		return math.ceil( #tabs[tab].camos / CARDS )
	end

	local function ShowPage( tab, page )
		currentTab, currentPage = tab, page
		for index = 1, #tabButtons do
			tabButtons[index].Mark:setAlpha( index == tab and 1 or 0 )
		end
		for index = 1, #cards do
			local camo = tabs[tab].camos[( page - 1 ) * CARDS + index]
			cards[index].camo = camo
			UI.ShowButton( cards[index], controller, camo ~= nil )
			if camo ~= nil then
				UI.SetPicture( cards[index].Picture, camo.image )
				UI.SetButtonText( cards[index], camo.name )
			end
		end
		local pages = PageCount( tab )
		UI.ShowButton( Previous, controller, pages > 1 )
		UI.ShowButton( Next, controller, pages > 1 )
		PageLabel:setText( pages > 1 and page .. " / " .. pages or "" )
		Refresh()
	end

	local function StepPage( step )
		ShowPage( currentTab, ( currentPage - 1 + step ) % PageCount( currentTab ) + 1 )
	end

	local function SetCamo( camo, id, reacts )
		local info = Info( selected )
		if info.weapon == 0 then
			return
		end
		last[selected] = camo
		info.camo, info.picked, info.reacts = id, true, reacts
		SendCamoOption( "weapon_" .. selected .. "_enh", id + ( reacts and REACTS or 0 ) )
		Refresh()
	end

	for index = 1, SLOTS do
		local left = LEFT + ( index - 1 ) * SLOT_STEP
		local slot = UI.NewButton( self, controller, "Slot" .. index, left, SLOT_TOP, SLOT_WIDTH, SLOT_HEIGHT, function ()
			selected = index
			Refresh()
		end )
		slot.MiddleText:setTopBottom( 1, 1, -52, -32 )
		slot.MiddleTextFocus:setTopBottom( 1, 1, -52, -32 )
		slot.Picture = UI.Picture( slot, 40, -40, 30, 88 )
		slot.Caption = UI.Label( slot, "", 14, -14, 10, 28 )
		slot.Caption:setRGB( 0.65, 0.63, 0.6 )
		slot.Camo = UI.Label( slot, "", 14, -14, 114, 132, @"lui_alignment_center" )
		slot.Camo:setRGB( 1, 0.8, 0.3 )
		slot.Mark = UI.Box( slot, 0, 0, 0, 4, 1, 0.8, 0.3, 0 )
		slot.Reset = UI.NewButton( self, controller, "Reset" .. index, left + SLOT_WIDTH + 6, SLOT_TOP, RESET_WIDTH, SLOT_HEIGHT, function ()
			selected = index
			last[index] = nil
			SendCamoOption( "weapon_" .. index .. "_enh", DEFAULT )
			Refresh()
		end )
		UI.PlaceText( slot.Reset, 4, -4, @"lui_alignment_center" )
		UI.SetButtonText( slot.Reset, "Default" )
		slots[index] = slot
	end

	local tabWidth = ( WIDTH - ( #tabs - 1 ) * TAB_GAP ) / #tabs
	for index = 1, #tabs do
		local tab = UI.NewButton( self, controller, "Tab" .. index, LEFT + ( index - 1 ) * ( tabWidth + TAB_GAP ), TAB_TOP, tabWidth, TAB_HEIGHT, function ()
			ShowPage( index, 1 )
		end )
		UI.PlaceText( tab, 6, -6, @"lui_alignment_center" )
		UI.SetButtonText( tab, tabs[index].title )
		tab.Mark = UI.Box( tab, 0, 0, TAB_HEIGHT - 4, TAB_HEIGHT, 1, 0.8, 0.3, 0 )
		tabButtons[index] = tab
	end

	-- stages on the left, pages on the right
	local function BarLabel( left, width, align )
		local label = LUI.UIText.new( 0.5, 0.5, left, left + width, 0.5, 0.5, BAR_TOP + 9, BAR_TOP + 29 )
		label:setTTF( "notosans_bold" )
		label:setRGB( 0.65, 0.63, 0.6 )
		label:setAlignment( Enum[@"luialignment"][align] )
		self:addElement( label )
		table.insert( self.EnhButtons, label )
		return label
	end

	StageLabel = BarLabel( LEFT, STAGE_LEFT, @"lui_alignment_left" )
	StageLabel:setText( "STAGE" )
	for index = 1, STAGES do
		local stage = nil
		stage = UI.NewButton( self, controller, "Stage" .. index, LEFT + STAGE_LEFT + ( index - 1 ) * ( STAGE_WIDTH + STAGE_GAP ), BAR_TOP, STAGE_WIDTH, BAR_HEIGHT, function ()
			SetCamo( SlotCamo( selected ), stage.camo, index == 1 )
		end )
		UI.PlaceText( stage, 4, -4, @"lui_alignment_center" )
		UI.SetButtonText( stage, index == 1 and "Reactive" or tostring( index - 1 ) )
		stage.Mark = UI.Box( stage, 0, 0, BAR_HEIGHT - 4, BAR_HEIGHT, 1, 0.8, 0.3, 0 )
		stages[index] = stage
	end

	Previous = UI.NewButton( self, controller, "Previous", LEFT + WIDTH - 280, BAR_TOP, 100, BAR_HEIGHT, function ()
		StepPage( -1 )
	end )
	UI.PlaceText( Previous, 4, -4, @"lui_alignment_center" )
	UI.SetButtonText( Previous, "Previous" )
	PageLabel = BarLabel( LEFT + WIDTH - 176, 72, @"lui_alignment_center" )
	Next = UI.NewButton( self, controller, "Next", LEFT + WIDTH - 100, BAR_TOP, 100, BAR_HEIGHT, function ()
		StepPage( 1 )
	end )
	UI.PlaceText( Next, 4, -4, @"lui_alignment_center" )
	UI.SetButtonText( Next, "Next" )

	for index = 1, CARDS do
		local column = ( index - 1 ) % CARD_COLUMNS
		local row = math.floor( ( index - 1 ) / CARD_COLUMNS )
		local card = nil
		card = UI.NewButton( self, controller, "Camo" .. index, LEFT + column * ( CARD_WIDTH + CARD_GAP ), CARD_TOP + row * ( CARD_HEIGHT + CARD_GAP ), CARD_WIDTH, CARD_HEIGHT, function ()
			SetCamo( card.camo, card.camo.id, CanReact( card.camo ) )
		end )
		card.MiddleText:setTopBottom( 1, 1, -28, -8 )
		card.MiddleTextFocus:setTopBottom( 1, 1, -28, -8 )
		card.Picture = UI.Picture( card, 14, -14, 14, 96 )
		card.Used = UI.Label( card, "", 10, -10, 8, 26 )
		card.Used:setRGB( 1, 0.8, 0.3 )
		card.Mark = UI.Box( card, 0, 0, 0, 4, 1, 0.8, 0.3, 0 )
		cards[index] = card
	end

	for index = 1, SLOTS do
		if Info( index ).held then
			selected = index
		end
	end
	ShowPage( 1, 1 )
	CoD.EnhCamoMenuRefresh = Refresh
	SendCamoOption( "camo_sync_enh", 0 )

	UI.TabKeys( self, controller, function ( step )
		local page = currentPage + step
		if page >= 1 and page <= PageCount( currentTab ) then
			ShowPage( currentTab, page )
			return
		end
		local tab = ( currentTab - 1 + step ) % #tabs + 1
		ShowPage( tab, step < 0 and PageCount( tab ) or 1 )
	end )
	UI.FinishMenu( self, controller, cards[1] )

	local total = 0
	for _, tab in ipairs( tabs ) do
		total = total + #tab.camos
	end
	CoD.EnhModPrintInfo( total .. " camos", "Shield Camos Menu" )
	return self
end

CoD.ShieldEnhCamoOptions.__resetProperties = function ( self )

end

CoD.ShieldEnhCamoOptions.__clipsPerState = {
	DefaultState = {
		DefaultClip = function ( self, controller )
			self:__resetProperties()
			self:setupElementClipCounter( 0 )
		end
	}
}

CoD.ShieldEnhCamoOptions.__onClose = function ( self )
	CoD.EnhCamoMenuRefresh = nil
	CoD.EnhMenuUI.CloseMenu( self )
end
