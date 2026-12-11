--[[
      .\hksc.exe '.\Lua\Frontend Side\HudMenu.lua' -o 'c:\Program Files (x86)\Call of Duty Black Ops 4\project-bo4\mods\EnhancementModT8\Lua\HudMenu.luac'
]]

------------------------

if not CoD.isFrontend then
	return
end

CoD.InitEnhLuaFile()

-- the report player screen's dropdown pieces (CoD.ReportDropdown_Container's: emptyFocusable, Dropdown_LeftAlign; the
-- list it opens over the menu, DropDown_ItemList, DropdownListItem): loaded by those screens only
require( "ui/uieditor/widgets/pc/reportdropdown_container" )
require( "ui/uieditor/widgets/pc/dropdown_itemlist" )
-- (their utilities: loaded at the start, in case)
if CoD.PCUtility == nil or CoD.PCUtility.IsUnavailable == nil then
	require( "ui/utility/pcutility" )
end
if CoD.PCWidgetUtility == nil or CoD.PCWidgetUtility.CreateDropdown == nil then
	require( "ui/utility/pcwidgetutility" )
end

------------------------

-- The HUD menu (the settings menu's HUD button): BO4's own HUD or a style of the alternative HUD, a picture of each
-- (shield_enh_AltHud off is BO4's; on, shield_enh_AltHud_Style 0 Enhancement, 1 BO3, 2 BO2, 3 IW: BO3Hud.Lua's EnhHudStyle)
-- Pictures: enh_ff/tools/build_alt_huds.py (images/hud_previews/source/<style>.png); the HUDs' options: HudSettingsData

local JSON_PATH = "project-bo4/saved/server/EnhancementMain.json"

local HUDS = {
	{ id = "HudBO4", name = "Black Ops 4", alt = 0, preview = @"enh_hudpreview_bo4", desc = "Black Ops 4's own zombies HUD." },
	{ id = "HudEnh", name = "Enhancement", alt = 1, style = 0, preview = @"enh_hudpreview_enh", desc = "The Enhancement mod's own HUD." },
	{ id = "HudBO3", name = "Black Ops 3", alt = 1, style = 1, preview = @"enh_hudpreview_bo3", desc = "The Giant's HUD, from Black Ops 3." },
	{ id = "HudBO2", name = "Black Ops 2", alt = 1, style = 2, preview = @"enh_hudpreview_bo2", desc = "Black Ops 2's zombies HUD, ported by Kingslayer Kyle." },
	{ id = "HudIW", name = "Infinite Warfare", alt = 1, style = 3, preview = @"enh_hudpreview_iw", desc = "Infinite Warfare's zombies HUD, ported by Kingslayer Kyle." }
}

local function CurrentHud()
	if Engine[@"getdvarint"]( "shield_enh_AltHud" ) ~= 1 then
		return 1
	end
	local style = Engine[@"getdvarint"]( "shield_enh_AltHud_Style" )
	for index = 2, #HUDS do
		if HUDS[index].style == style then
			return index
		end
	end
	return 2
end

-- (BO4's keeps the style the alternative HUD had)
local function SaveHud( hud )
	local controller = Engine[@"getprimarycontroller"]()
	Engine[@"setdvar"]( "shield_enh_AltHud", hud.alt )
	Engine[@"exec"]( controller, 'writejson "" AltHud ' .. hud.alt .. ' bool ' .. JSON_PATH )
	if hud.style ~= nil then
		Engine[@"setdvar"]( "shield_enh_AltHud_Style", hud.style )
		Engine[@"exec"]( controller, 'writejson "" AltHud_Style ' .. hud.style .. ' uint64_t ' .. JSON_PATH )
	end
end

local function Label( parent, text, left, right, top, bottom, align )
	local element = LUI.UIText.new( 0.5, 0.5, left, right, 0.5, 0.5, top, bottom )
	element:setRGB( ColorSet.T8__OFF__WHITE.r, ColorSet.T8__OFF__WHITE.g, ColorSet.T8__OFF__WHITE.b )
	element:setTTF( "notosans_bold" )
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

-- the popup's panel as wide as the menu (CommonCenteredPopup's is 696: its pieces' halves widened)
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
	-- (its back button and prompts at the panel's left, its close button on the title bar's right: as the stock 696's)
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

------------------------ the options: the game's dropdowns

-- (the HUD settings, ModSettingsData's CoD.EnhHudSettings: in this order, the longest list first)
local OPTION_ORDER = { shield_enh_AltHud_Size = 1, shield_enh_RoundColor = 2, shield_enh_Althud_Interaction_FontStyle = 3 }

local function HudOptions()
	local options = CoD.EnhHudSettings and CoD.EnhHudSettings() or {}
	table.sort( options, function ( a, b )
		return ( OPTION_ORDER[a.dvar] or 9 ) < ( OPTION_ORDER[b.dvar] or 9 )
	end )
	return options
end

local function SaveOption( option, value )
	Engine[@"setdvar"]( option.dvar, value )
	local key = string.gsub( option.dvar, "shield_enh_", "" )
	Engine[@"exec"]( Engine[@"getprimarycontroller"](), 'writejson "" ' .. key .. ' ' .. tostring( value ) .. ' ' .. option.json_type .. ' ' .. JSON_PATH )
end

local function CurrentChoice( option )
	local value = Engine[@"getdvarint"]( option.dvar )
	for index = 1, #option.choices do
		if option.choices[index].value == value then
			return option.choices[index]
		end
	end
	for index = 1, #option.choices do
		if option.choices[index].default then
			return option.choices[index]
		end
	end
	return option.choices[1]
end

-- a dropdown as the report player screen's (CoD.ReportDropdown_Container, rebuilt for any options): a box with the value
-- and an arrow; clicked, CoD.PCWidgetUtility.CreateDropdown opens its list over the menu (items name / value, shown as
-- they are). Its model is as the report one's (ReportPlayerDropDown): optionsDataSource, isOpen, currentValue
local DROPDOWN_BUTTON = Enum[@"hash_3DD78803F918E9D"][@"hash_3865DD2DB1EFE9F8"]

-- a list's place: the game's (PrepareContextList) goes by its items' height before they're in, under the box, then above
-- it a frame later when there's no room under (the user saw it jump). Ours: by its rows' height from the start
local function PlaceList( menu, controller, owner, rows )
	local list = menu[owner.id .. "Dropdown"]
	if list == nil or list._anchor == nil then
		return
	end
	local view = list.ScrollView and list.ScrollView.View
	local stencil = view and view.itemStencil
	local first = type( stencil ) == "table" and stencil:getFirstChild() or nil
	local row = first and first:getHeight() or 0
	if row <= 0 then
		row = CoD.DropdownListItem and CoD.DropdownListItem.__defaultHeight or 60
	end
	local height = rows * row
	list.updatePosAndSize = function ()
		local left, top, right, bottom = list._anchor:getScreenRect( controller )
		-- (under the box only when it fits above the panel's bottom bar, not just the screen's bottom)
		local _, _, _, limit = menu:getScreenRect( controller )
		local bar = menu.CommomCenteredPopup and menu.CommomCenteredPopup.LayoutBottomBar
		if bar then
			local _, barTop = bar:getScreenRect( controller )
			if barTop then
				limit = math.min( limit, barTop )
			end
		end
		if limit < bottom + height + 1 then
			list:setTopBottom( true, false, top - height, top + 1 )
		else
			list:setTopBottom( true, false, bottom, bottom + height + 1 )
		end
		list:setLeftRight( true, false, left, right )
		return true
	end
	list.updatePosAndSize()
end

-- (the box's own center opens its list, Dropdown_List_LeftAlign, straight through CreateDropdown: placed after, for
-- owners of ours only)
if CoD.PCWidgetUtility and CoD.PCWidgetUtility.CreateDropdown and not CoD.PCWidgetUtility.enhHudLists then
	CoD.PCWidgetUtility.enhHudLists = true
	local create = CoD.PCWidgetUtility.CreateDropdown
	CoD.PCWidgetUtility.CreateDropdown = function ( owner, anchor, controller, menu, ... )
		local result = create( owner, anchor, controller, menu, ... )
		if owner and owner.enhHudRows then
			PlaceList( menu, controller, owner, owner.enhHudRows )
		end
		return result
	end
end

local function NewDropdown( menu, controller, index, option, left, top, width, height )
	local items, names = {}, {}
	for choice = 1, #option.choices do
		items[choice] = { name = option.choices[choice].option, value = option.choices[choice].value }
		names[option.choices[choice].value] = option.choices[choice].option
	end
	local source = "EnhHudOptionList" .. index
	DataSources[source] = DataSourceHelpers.DropdownListSetup( "PC." .. source, items )

	local model = Engine[@"getmodelforcontroller"]( controller ):create( "EnhHudOption" .. index )
	model:create( "name" ):set( Engine[@"hash_4F9F1239CFD921FE"]( option.name ) )
	model:create( "optionsDataSource" ):set( source )
	model:create( "isOpen" ):set( false )
	model:create( "currentValue" ):set( CurrentChoice( option ).value )

	local self = LUI.UIElement.new( 0.5, 0.5, left, left + width, 0.5, 0.5, top, top + height )
	self.id = "HudOption" .. index
	self.soundSet = "ChooseDecal"
	self.onlyChildrenFocusable = true
	self.anyChildUsesUpdateState = true
	menu:addElementToPendingUpdateStateList( self )
	self._optionProperties = {
		_options = items,
		_getCurrentValue = function ( profileVar, controller )
			return model.currentValue:get()
		end,
		_setCurrentValue = function ( profileVar, controller, value )
			model.currentValue:set( value )
			SaveOption( option, value )
		end
	}

	local BG = LUI.UIImage.new( 0, 1, 0, 0, 0, 1, 0, 0 )
	BG:setRGB( 0, 0, 0 )
	BG:setAlpha( 0.2 )
	self:addElement( BG )
	self.BG = BG

	local emptyFocusable = CoD.emptyFocusable.new( menu, controller, 0, 1, 0, 0, 0, 1, 0, 0 )
	emptyFocusable:linkToElementModel( emptyFocusable, "refreshWidget", true, function ( model, element )
		CoD.Menu.UpdateButtonShownState( element, menu, controller, DROPDOWN_BUTTON )
	end )
	emptyFocusable:registerEventHandler( "gain_focus", function ( element, event )
		local result = nil
		if element.gainFocus then
			result = element:gainFocus( event )
		elseif element.super.gainFocus then
			result = element.super:gainFocus( event )
		end
		CoD.Menu.UpdateButtonShownState( element, menu, controller, DROPDOWN_BUTTON )
		return result
	end )
	menu:AddButtonCallbackFunction( emptyFocusable, controller, DROPDOWN_BUTTON, "ui_confirm", function ( element, menu, controller, model )
		if not CoD.PCUtility.IsUnavailable( self, controller ) then
			CoD.PCWidgetUtility.CreateDropdown( self, self.DropdownList, controller, menu, "DropDown_ItemList" )
			return true
		end
	end, function ( element, menu, controller )
		if not CoD.PCUtility.IsUnavailable( self, controller ) then
			CoD.Menu.SetButtonLabel( menu, DROPDOWN_BUTTON, @"hash_0", nil, "ui_confirm" )
		end
		return false
	end, false )
	self:addElement( emptyFocusable )
	self.emptyFocusable = emptyFocusable

	local DropdownList = CoD.Dropdown_LeftAlign.new( menu, controller, 0, 1, 0, 0, 0, 1, 0, 0 )
	DropdownList:mergeStateConditions( {
		{
			stateName = "Unavailable",
			condition = function ( menu, element, event )
				return CoD.PCUtility.IsUnavailable( self, controller )
			end
		},
		{
			stateName = "Open",
			condition = function ( menu, element, event )
				return CoD.ModelUtility.IsSelfModelValueTrue( self, controller, "isOpen" )
			end
		},
		{
			stateName = "Close",
			condition = function ( menu, element, event )
				return not CoD.ModelUtility.IsSelfModelValueTrue( self, controller, "isOpen" )
			end
		}
	} )
	local STATE_MODELS = { "refreshWidget", "isOpen" }
	for state = 1, #STATE_MODELS do
		DropdownList:linkToElementModel( DropdownList, STATE_MODELS[state], true, function ( model )
			menu:updateElementState( DropdownList, {
				name = "model_validation",
				menu = menu,
				controller = controller,
				modelValue = model:get(),
				modelName = STATE_MODELS[state]
			} )
		end )
	end
	DropdownList:linkToElementModel( self, nil, false, function ( model )
		DropdownList:setModel( model, controller )
	end )
	DropdownList:linkToElementModel( self, "currentValue", true, function ( model )
		local value = model:get()
		if value ~= nil and names[value] ~= nil then
			DropdownList.TextBox:setText( names[value] )
		end
	end )
	self:addElement( DropdownList )
	self.DropdownList = DropdownList
	self.enhHudRows, DropdownList.enhHudRows = #items, #items

	self:mergeStateConditions( {
		{
			stateName = "Unavailable",
			condition = function ( menu, element, event )
				return CoD.PCUtility.IsUnavailable( self, controller )
			end
		}
	} )
	self:linkToElementModel( self, "refreshWidget", true, function ( model )
		menu:updateElementState( self, {
			name = "model_validation",
			menu = menu,
			controller = controller,
			modelValue = model:get(),
			modelName = "refreshWidget"
		} )
	end )
	-- (its model given: the list's handlers, as the report one's setModel)
	LUI.OverrideFunction_CallOriginalFirst( self, "setModel", function ( element, model )
		CoD.PCWidgetUtility.PrepareDropdownList( self, controller, menu, model, self.DropdownList )
	end )
	emptyFocusable.id = "emptyFocusable"
	DropdownList.id = "DropdownList"
	self.__defaultFocus = emptyFocusable
	LUI.OverrideFunction_CallOriginalSecond( self, "close", function ( element )
		element.emptyFocusable:close()
		element.DropdownList:close()
	end )

	menu:addElement( self )
	menu[self.id] = self
	self:setModel( model, controller )
	return self
end

------------------------

-- the column of HUDs left, the picture right of it, the options under the picture (1080p, from the middle)
local BUTTON_LEFT, BUTTON_WIDTH, BUTTON_TOP, BUTTON_STEP = -670, 320, -410, 68
local PREVIEW_LEFT, PREVIEW_TOP = -310, -386
local OPTIONS_TOP, OPTIONS_STEP = 222, 64
local OPTION_LABEL, OPTION_WIDTH, OPTION_HEIGHT = 300, 480, 56

CoD.Shield_Enh_HudMenu = InheritFrom( CoD.Menu )
LUI.createMenu.Shield_Enh_HudMenu = function ( controller )
	local self = CoD.Menu.NewForUIEditor( "Shield_Enh_HudMenu", controller )
	local menu = self
	self:setClass( CoD.Shield_Enh_HudMenu )
	self.soundSet = "none"
	self:setOwner( controller )
	self:setLeftRight( 0, 1, 0, 0 )
	self:setTopBottom( 0, 1, 0, 0 )
	self:playSound( "menu_open", controller )
	self.anyChildUsesUpdateState = true
	menu:addElementToPendingUpdateStateList( self )

	local CommomCenteredPopup = CoD.CommonCenteredPopup.new( menu, controller, 0, 1, 0, 0, 0, 1, 0, 0 )
	CommomCenteredPopup.TitleText:setText( "HUD" )
	CommomCenteredPopup.HeaderBackground:setAlpha( 0 )
	CommomCenteredPopup.HeaderTopBar:setAlpha( 0 )
	CommomCenteredPopup.HeaderBottomBar:setAlpha( 0 )
	Widen( CommomCenteredPopup )
	self:addElement( CommomCenteredPopup )
	self.CommomCenteredPopup = CommomCenteredPopup

	-- the picture: a frame, the HUD's name above (and if it's the one in use), what it is under
	self.PreviewFrame = Box( self, PREVIEW_LEFT - 3, PREVIEW_LEFT + 963, PREVIEW_TOP - 3, PREVIEW_TOP + 543, 0.04, 0.81, 1, 0.6 )
	self.PreviewBack = Box( self, PREVIEW_LEFT, PREVIEW_LEFT + 960, PREVIEW_TOP, PREVIEW_TOP + 540, 0, 0, 0, 1 )
	self.Preview = LUI.UIImage.new( 0.5, 0.5, PREVIEW_LEFT, PREVIEW_LEFT + 960, 0.5, 0.5, PREVIEW_TOP, PREVIEW_TOP + 540 )
	self:addElement( self.Preview )
	self.PreviewName = Label( self, "", PREVIEW_LEFT, PREVIEW_LEFT + 700, PREVIEW_TOP - 44, PREVIEW_TOP - 10 )
	self.PreviewInUse = Label( self, "^2IN USE", PREVIEW_LEFT + 700, PREVIEW_LEFT + 960, PREVIEW_TOP - 40, PREVIEW_TOP - 12, @"lui_alignment_right" )
	self.PreviewDesc = Label( self, "", PREVIEW_LEFT, PREVIEW_LEFT + 960, PREVIEW_TOP + 556, PREVIEW_TOP + 582 )

	local current = CurrentHud()
	local shown = nil
	local function Show( index )
		shown = index
		local hud = HUDS[index]
		-- (a picture in no loaded zone would be a COM error: none rather than that)
		local ok, image = pcall( RegisterImage, hud.preview )
		if ok and image then
			self.Preview:setImage( image )
			self.Preview:setAlpha( 1 )
		else
			self.Preview:setAlpha( 0 )
		end
		self.PreviewName:setText( hud.name )
		self.PreviewInUse:setAlpha( index == current and 1 or 0 )
		self.PreviewDesc:setText( hud.desc )
	end

	-- the HUDs, the one in use marked by a bar on its left
	local function Mark()
		for index = 1, #HUDS do
			self[HUDS[index].id .. "Mark"]:setAlpha( index == current and 1 or 0 )
		end
		if shown ~= nil then
			Show( shown )
		end
	end

	for index = 1, #HUDS do
		local hud = HUDS[index]
		local top = BUTTON_TOP + ( index - 1 ) * BUTTON_STEP
		local button = CoD.DirectorSelectButtonMiniInternal.new( menu, controller, 0.5, 0.5, BUTTON_LEFT, BUTTON_LEFT + BUTTON_WIDTH, 0.5, 0.5, top, top + 56 )
		button.MiddleText:setTTF( "notosans_bold" )
		button.MiddleText:setText( hud.name )
		button.MiddleTextFocus:setTTF( "notosans_bold" )
		button.MiddleTextFocus:setText( hud.name )
		button:linkToElementModel( self, nil, false, function ( model )
			button:setModel( model, controller )
		end )
		-- (the game's own way: its focus first, then ours)
		button:registerEventHandler( "gain_focus", function ( element, event )
			local result = nil
			if element.gainFocus then
				result = element:gainFocus( event )
			elseif element.super and element.super.gainFocus then
				result = element.super:gainFocus( event )
			end
			CoD.Menu.UpdateButtonShownState( element, menu, controller, Enum[@"luibutton"][@"lui_key_xba_pscross"] )
			Show( index )
			if result == nil then
				result = true
			end
			return result
		end )
		menu:AddButtonCallbackFunction( button, controller, Enum[@"luibutton"][@"lui_key_xba_pscross"], "ui_confirm", function ( element, menu, controller, model )
			PlaySoundAlias( "uin_paint_image_flip_toggle" )
			SaveHud( hud )
			current = index
			Show( index )
			Mark()
			CoD.EnhModPrintInfo( "HUD: " .. hud.name )
			return true
		end, function ( element, menu, controller )
			CoD.Menu.SetButtonLabel( menu, Enum[@"luibutton"][@"lui_key_xba_pscross"], @"menu/select", nil, "ui_confirm" )
			return true
		end, false )
		self:addElement( button )
		self[hud.id] = button
		button.id = hud.id

		self[hud.id .. "Mark"] = Box( self, BUTTON_LEFT - 14, BUTTON_LEFT - 6, top + 6, top + 50, 0.3, 0.85, 0.3, 1 )
	end
	Show( current )
	Mark()

	-- the HUDs' options under the picture (size, the Enhancement HUD's round colour and font): a name, its dropdown
	-- (the name without its "Alternative HUD:", in this menu)
	self.Options, self.OptionNames = {}, {}
	local options = HudOptions()
	for index = 1, #options do
		local top = OPTIONS_TOP + ( index - 1 ) * OPTIONS_STEP
		local name = Engine[@"hash_4F9F1239CFD921FE"]( options[index].name )
		if type( name ) == "string" then
			name = string.gsub( name, "^[^:]*:%s*", "" )
		end
		self.OptionNames[index] = Label( self, name, PREVIEW_LEFT, PREVIEW_LEFT + OPTION_LABEL - 10, top + 14, top + 42 )
		self.Options[index] = NewDropdown( menu, controller, index, options[index], PREVIEW_LEFT + OPTION_LABEL, top, OPTION_WIDTH, OPTION_HEIGHT )
	end

	self.__defaultFocus = self[HUDS[current].id]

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

	CoD.EnhModPrintInfo( "Called", "Shield's Enh HUD Menu" )
	return self
end

CoD.Shield_Enh_HudMenu.__resetProperties = function ( self )

end

CoD.Shield_Enh_HudMenu.__clipsPerState = {
	DefaultState = {
		DefaultClip = function ( self, controller )
			self:__resetProperties()
			self:setupElementClipCounter( 0 )
		end
	}
}

CoD.Shield_Enh_HudMenu.__onClose = function ( self )
	self.CommomCenteredPopup:close()
	for index = 1, #self.Options do
		self.Options[index]:close()
		self.OptionNames[index]:close()
	end
	for index = 1, #HUDS do
		self[HUDS[index].id]:close()
		self[HUDS[index].id .. "Mark"]:close()
	end
	self.Preview:close()
	self.PreviewBack:close()
	self.PreviewFrame:close()
	self.PreviewName:close()
	self.PreviewInUse:close()
	self.PreviewDesc:close()
end
