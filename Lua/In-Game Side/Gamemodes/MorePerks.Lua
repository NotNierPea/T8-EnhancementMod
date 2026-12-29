--[[
      .\hksc.exe '.\Scripts\MorePerks.Lua' -o 'c:\Program Files (x86)\Call of Duty Black Ops 4\project-bo4\mods\EnhancementModT8\Lua\MorePerks.luac'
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
end

CoD.ApplyMorePerks = function(hud, controller, ExtraPerks)
	CoD.ZMPerkUtility.ExtraPerkVaporCount = PERKS

	ExtraPerks:setSpacing(-40)
	ExtraPerks:setHorizontalCount(ROW)
	ExtraPerks:setDataSource( "ExtraPerkVaporsCustom" )

	AddSecondRow( hud, controller, ExtraPerks )

	-- perks past the 13th
	hud:subscribeToGlobalModel( controller, "PerController", "scriptNotify", function ( model )
		if CoD.ModelUtility.IsParamModelEqualToHashString( model, @"shield_enh_extra_perk" ) then
			local data = CoD.GetScriptNotifyData( model )
			local perk = DataSources.HUDItems.getModel( controller ):create( "extraPerkVapor." .. data[1] )
			perk:create( "itemIndex" ):set( data[2] )
			perk:create( "state" ):set( data[3] )
		end
	end )

	CoD.EnhModPrintInfo("Activated Extra Perks Mode....")
end
