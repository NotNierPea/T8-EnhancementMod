--[[
      acts.exe hksc 'Lua\In-Game Side\Gamemodes\MorePerks.Lua' 'ShieldConfig\project-bo4\mods\EnhancementModT8\Lua\Game\MorePerks.luac'
]]

------------------------

if CoD.isFrontend or CoD.isMultiplayer or CoD.isWarzone then
	return
end

CoD.InitEnhLuaFile()

------------------------

local ROW = 13
local PERKS = 24

local function AddPerks( name, first, last )
	DataSources[name] = DataSourceHelpers.CustomListSetup( name, function ( f11_arg0, f11_arg1, f11_arg2, f11_arg3, f11_arg4 )
		local items = DataSources.HUDItems.getModel( f11_arg1 )
		for index = first, last, 1 do
			local perk = items:create( "extraPerkVapor." .. index )
			perk:create( "state" )
			perk:create( "itemIndex" )
			perk:create( "altarName" ):set( @"hash_0" )
			perk:create( "specialEffectActive" )
			perk:create( "isLastAltar" ):set( false )
			perk:create( "modifierActive" ):set( 0 )
			perk:create( "chargeCount" )
			perk:create( "progress" )
			perk:create( "timerActive" )
			table.insert( f11_arg3, {
				model = perk
			} )
		end
		f11_arg0._perkVaporSubscriptions = true
	end )
end

AddPerks( "ExtraPerkVaporsCustom", 0, ROW - 1 )
AddPerks( "ExtraPerkVaporsCustom2", ROW, PERKS - 1 )

-- Bit order MUST match GetPerkaSelectablePerks() in Scripts/Perks/PerkPatch.gsc
-- Uses array of compile-time hash literals (never xhash table keys in BO4 Havok Lua)
local PERK_REFS = {
	{ @"perk_quick_revive",              0 },
	{ @"perk_staminup",                  1 },
	{ @"perk_dead_shot",                 2 },
	{ @"perk_additional_primary_weapon", 3 },
	{ @"perk_electric_cherry",           4 },
	{ @"perk_dying_wish",                5 },
	{ @"perk_tortoise",                  6 },
	{ @"perk_cooldown",                  7 },
	{ @"perk_bandolier",                 8 },
	{ @"perk_slider",                    9 },
	{ @"perk_stronghold",                10 },
	{ @"perk_death_perception",          11 },
	{ @"perk_widows_wine",               12 },
	{ @"perk_ethereal_razor",            13 },
	{ @"perk_zombshell",                 14 },
	{ @"perk_wolf_protector",            15 },
	{ @"perk_death_dash",                16 },
}

local function HasBit( mask, bitIndex )
	local p = 2 ^ bitIndex
	return math.floor( mask / p ) % 2 == 1
end

local function GetPerkBitFromItemIndex( itemIndex )
	if itemIndex == nil or itemIndex <= 0 then
		return nil
	end
	local ok, refHash = pcall( function()
		local offset = Enum[@"statindexoffset"][@"hash_49AF82A21BAD026D"]
		local ref = Engine[@"getitemref"]( itemIndex, offset )
		if ref == nil then
			return nil
		end
		return Engine[@"converttoxhash"]( ref )
	end )
	if not ok or refHash == nil then
		return nil
	end
	for i = 1, #PERK_REFS do
		if PERK_REFS[i][1] == refHash then
			return PERK_REFS[i][2]
		end
	end
	return nil
end

local function ApplySlotWidgetHighlight( hud, controller, listWidget, colIdx, isActive )
	pcall( function()
		if listWidget == nil or listWidget.getItemAtPosition == nil or colIdx == nil then
			return
		end
		local item = listWidget:getItemAtPosition( 1, colIdx + 1 )
		if item == nil then
			return
		end

		local itemModel = item.getModel and item:getModel() or nil
		if itemModel ~= nil then
			local mLast = itemModel:create( "isLastAltar" )
			local mMod  = itemModel:create( "modifierActive" )
			mLast:set( isActive )
			mMod:set( isActive and 1 or 0 )
			if Engine[@"forcenotifymodelsubscriptions"] then
				Engine[@"forcenotifymodelsubscriptions"]( mLast )
				Engine[@"forcenotifymodelsubscriptions"]( mMod )
			end
		end

		if item.ModifierFrame ~= nil and hud ~= nil and hud.updateElementState ~= nil then
			hud:updateElementState( item.ModifierFrame, {
				name = "model_validation",
				menu = hud,
				controller = controller,
				modelValue = isActive and 1 or 0,
				modelName = "modifierActive"
			} )
		end

		local nativeActive = ( item.ModifierFrame ~= nil and item.ModifierFrame.currentState == "Active" )
		if isActive and not nativeActive then
			if item.EnhPerkaModGlow == nil then
				local glow = LUI.UIElement.new( 0, 1, -8, 8, 0, 1, -8, 8 )
				local frame1 = LUI.UIImage.new( 0, 1, 0, 0, 0, 1, 0, 0 )
				frame1:setImage( RegisterImage( @"hash_6BE87F41005A7725" ) )
				frame1:setRGB( 1.0, 0.85, 0.25 )
				glow:addElement( frame1 )

				local frame2 = LUI.UIImage.new( 0, 1, 0, 0, 0, 1, 0, 0 )
				frame2:setImage( RegisterImage( @"hash_6BE87F41005A7725" ) )
				frame2:setRGB( 1.0, 0.85, 0.25 )
				frame2:setAlpha( 0.75 )
				frame2:setMaterial( LUI.UIImage.GetCachedMaterial( @"ui_add" ) )
				glow:addElement( frame2 )

				if glow.setPriority then
					glow:setPriority( -1 )
				end
				item:addElement( glow )
				item.EnhPerkaModGlow = glow
			end
			item.EnhPerkaModGlow:setAlpha( 1 )
		elseif item.EnhPerkaModGlow ~= nil then
			item.EnhPerkaModGlow:setAlpha( 0 )
		end
	end )
end

-- second row, follows the first
local ROW_UP = 60

local function AddSecondRow( hud, controller, ExtraPerks )
	local states = CoD.ZMPerkUtility.PerkVaporStates
	local row = LUI.UIList.new( hud, controller, -40, 0, nil, false, false, false, false )
	row:mergeStateConditions( {
		{
			stateName = "Hidden",
			condition = function ( menu, element, event )
				return CoD.ModelUtility.IsSelfModelValueEqualToEnumEitherValue( element, controller, "state", states.DEFAULT, states.HIDDEN )
			end
		},
		{
			stateName = "Available",
			condition = function ( menu, element, event )
				return AlwaysFalse()
			end
		}
	} )
	row:linkToElementModel( row, "state", true, function ( model )
		hud:updateElementState( row, {
			name = "model_validation",
			menu = hud,
			controller = controller,
			modelValue = model:get(),
			modelName = "state"
		} )
	end )
	row:setLeftRight( 0.5, 0.5, 201, 631 )
	row:setTopBottom( 0.5, 0.5, -28.5 - ROW_UP, 69.5 - ROW_UP )
	row:setScale( 1.25, 1.25 )
	row:setWidgetType( CoD.ZMPerkVaporItem )
	row:setHorizontalCount( ROW )
	row:setSpacing( -40 )
	row:setAlignment( Enum[@"luialignment"][@"lui_alignment_left"] )
	row:setDataSource( "ExtraPerkVaporsCustom2" )
	ExtraPerks:getParent():addElement( row )
	row.id = "EnhExtraPerks2"

	local same = { "setAlpha", "setRGB", "setScale", "setLeftRight", "setSpacing", "completeAnimation", "close" }
	for index = 1, #same do
		local name = same[index]
		LUI.OverrideFunction_CallOriginalFirst( ExtraPerks, name, function ( element, ... )
			row[name]( row, ... )
		end )
	end
	LUI.OverrideFunction_CallOriginalFirst( ExtraPerks, "setTopBottom", function ( element, topAnchor, bottomAnchor, top, bottom )
		row:setTopBottom( topAnchor, bottomAnchor, top - ROW_UP, bottom - ROW_UP )
	end )
	return row
end

CoD.ApplyMorePerks = function( hud, controller, ExtraPerks, PerksLogic )
	CoD.ZMPerkUtility.ExtraPerkVaporCount = PERKS

	ExtraPerks:setSpacing(-40)
	ExtraPerks:setHorizontalCount(ROW)
	ExtraPerks:setDataSource( "ExtraPerkVaporsCustom" )

	local row2 = AddSecondRow( hud, controller, ExtraPerks )

	-- perks past the 13th
	hud:subscribeToGlobalModel( controller, "PerController", "scriptNotify", function ( model )
		if CoD.ModelUtility.IsParamModelEqualToHashString( model, @"shield_enh_extra_perk" ) then
			local data = CoD.GetScriptNotifyData( model )
			local perk = DataSources.HUDItems.getModel( controller ):create( "extraPerkVapor." .. data[1] )
			perk:create( "itemIndex" ):set( data[2] )
			perk:create( "state" ):set( data[3] )
		end
	end )
	local hudItems = DataSources.HUDItems.getModel( controller )
	if hudItems == nil then
		CoD.EnhModPrintInfo("Activated Extra Perks Mode....")
		return
	end

	local activeModMask = 0
	local managedSlots = {}

	local function RefreshSlot( slot )
		local state = slot.stateModel:get() or 0
		local states = CoD.ZMPerkUtility and CoD.ZMPerkUtility.PerkVaporStates or nil
		local owned = false
		if states ~= nil then
			owned = ( state == states.CONSUMED or state == states.COOLING_DOWN )
		else
			owned = ( state >= 2 )
		end

		local itemIndex = slot.itemModel:get() or 0
		local bit = GetPerkBitFromItemIndex( itemIndex )
		local isActive = ( owned and bit ~= nil and activeModMask > 0 and HasBit( activeModMask, bit ) )

		slot.lastAltarModel:set( isActive )
		slot.modActiveModel:set( isActive and 1 or 0 )
		if Engine[@"forcenotifymodelsubscriptions"] then
			pcall( Engine[@"forcenotifymodelsubscriptions"], slot.lastAltarModel )
			pcall( Engine[@"forcenotifymodelsubscriptions"], slot.modActiveModel )
		end

		ApplySlotWidgetHighlight( hud, controller, slot.listWidget, slot.colIdx, isActive )
	end

	local function RefreshAll()
		for i = 1, #managedSlots do
			RefreshSlot( managedSlots[i] )
		end
	end

	local function TrackSlot( modelPath, listWidget, colIdx )
		local slotModel = hudItems:create( modelPath )
		if slotModel == nil then
			return
		end
		local slot = {
			itemModel      = slotModel:create( "itemIndex" ),
			stateModel     = slotModel:create( "state" ),
			lastAltarModel = slotModel:create( "isLastAltar" ),
			modActiveModel = slotModel:create( "modifierActive" ),
			listWidget     = listWidget,
			colIdx         = colIdx,
		}
		managedSlots[#managedSlots + 1] = slot

		hud:subscribeToModel( slot.itemModel, function()
			RefreshSlot( slot )
		end, false )
		hud:subscribeToModel( slot.stateModel, function()
			RefreshSlot( slot )
		end, false )
	end

	-- Loadout slots 0..2 (never touch slot 3 / Odin so vanilla Tonic/Odin modifier highlight stays intact)
	local loadoutList = PerksLogic and PerksLogic.vapors or nil
	for idx = 0, 2 do
		TrackSlot( "perkVapor." .. idx, loadoutList, idx )
	end

	-- Extra perk slots 0..12 (row 1) and 13..23 (row 2)
	for idx = 0, ROW - 1 do
		TrackSlot( "extraPerkVapor." .. idx, ExtraPerks, idx )
	end
	for idx = ROW, PERKS - 1 do
		TrackSlot( "extraPerkVapor." .. idx, row2, idx - ROW )
	end

	hud:subscribeToGlobalModel( controller, "PerController", "scriptNotify", function ( model )
		if CoD.ModelUtility.IsParamModelEqualToHashString( model, @"notify_boss_ui" ) then
			local scriptData = CoD.GetScriptNotifyData( model )
			if scriptData ~= nil and tonumber( scriptData[1] ) == 100 then
				local lo = tonumber( scriptData[2] ) or 0
				local hi = tonumber( scriptData[3] ) or 0
				activeModMask = lo + ( hi * 512 )
				RefreshAll()
			end
		end
	end )

	CoD.EnhModPrintInfo("Activated Extra Perks Mode....")
end
