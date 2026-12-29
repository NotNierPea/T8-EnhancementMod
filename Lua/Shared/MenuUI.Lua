------------------------

if CoD.isMultiplayer or CoD.isWarzone then
	return
end

-- game copy loads in the main menu too
if not CoD.InitEnhLuaFile then
	return
end

CoD.InitEnhLuaFile()

------------------------

-- parts of our menus
local UI = {}
CoD.EnhMenuUI = UI

UI.Box = function ( parent, left, right, top, bottom, red, green, blue, alpha )
	local element = LUI.UIImage.new( 0, 1, left, right, 0, 0, top, bottom )
	element:setRGB( red, green, blue )
	element:setAlpha( alpha )
	parent:addElement( element )
	return element
end

UI.Label = function ( parent, text, left, right, top, bottom, align )
	local element = LUI.UIText.new( 0, 1, left, right, 0, 0, top, bottom )
	element:setRGB( ColorSet.T8__OFF__WHITE.r, ColorSet.T8__OFF__WHITE.g, ColorSet.T8__OFF__WHITE.b )
	element:setTTF( "notosans_bold" )
	element:setAlignment( Enum[@"luialignment"][align or @"lui_alignment_left"] )
	element:setText( text )
	parent:addElement( element )
	return element
end

UI.Picture = function ( parent, left, right, top, bottom )
	local element = LUI.UIFixedAspectRatioImage.new( 0, 1, left, right, 0, 0, top, bottom )
	element:setAlpha( 0 )
	parent:addElement( element )
	return element
end

UI.SetPicture = function ( element, image )
	local ok, registered = pcall( RegisterImage, image or @"blacktransparent" )
	if image ~= nil and ok and registered then
		element:setImage( registered )
		element:setAlpha( 1 )
	else
		element:setAlpha( 0 )
	end
end

UI.SetButtonText = function ( button, text )
	button.MiddleText:setText( text )
	button.MiddleTextFocus:setText( text )
end

-- stock glow is too big for small buttons
UI.FlatFocus = function ( button )
	button.FocusGlow:setLeftRight( 0, 0, 0, 0 )
	button.FocusGlow:setTopBottom( 0, 0, 0, 0 )
	button.FocusHighlight:setAlpha( 0 )
	local fill = LUI.UIImage.new( 0, 1, 0, 0, 0, 1, 0, 0 )
	fill:setRGB( 0.98, 0.72, 0.28 )
	fill:setAlpha( 0 )
	-- brighter than the stock one
	local setAlpha = fill.setAlpha
	fill.setAlpha = function ( element, alpha )
		setAlpha( element, math.min( 1, alpha * 1.8 ) )
	end
	fill:addElementBefore( button.DotTiledBacking )
	button.FocusHighlight = fill
end

-- focus moves the text back, so lock it
UI.PlaceText = function ( button, left, right, align )
	local texts = { button.MiddleText, button.MiddleTextFocus }
	for index = 1, #texts do
		texts[index]:setLeftRight( 0, 1, left, right )
		texts[index]:setTopBottom( 0.5, 0.5, -10, 10 )
		texts[index]:setAlignment( Enum[@"luialignment"][align] )
		texts[index].setLeftRight = function () end
	end
end

UI.NewButton = function ( self, controller, id, left, top, width, height, onClick )
	local button = CoD.DirectorSelectButtonMiniInternal.new( self, controller, 0.5, 0.5, left, left + width, 0.5, 0.5, top, top + height )
	local texts = { button.MiddleText, button.MiddleTextFocus }
	for index = 1, #texts do
		texts[index]:setTTF( "notosans_bold" )
		texts[index]:setLetterSpacing( 0 )
	end
	if width < 230 or height < 100 then
		UI.FlatFocus( button )
	end
	button:linkToElementModel( self, nil, false, function ( model )
		button:setModel( model, controller )
	end )
	button:registerEventHandler( "gain_focus", function ( element, event )
		local result = nil
		if element.gainFocus then
			result = element:gainFocus( event )
		elseif element.super and element.super.gainFocus then
			result = element.super:gainFocus( event )
		end
		CoD.Menu.UpdateButtonShownState( element, self, controller, Enum[@"luibutton"][@"lui_key_xba_pscross"] )
		if result == nil then
			result = true
		end
		return result
	end )
	self:AddButtonCallbackFunction( button, controller, Enum[@"luibutton"][@"lui_key_xba_pscross"], "ui_confirm", function ( element, menu, controller, model )
		if button.enhHidden then
			return false
		end
		PlaySoundAlias( "uin_toggle_generic" )
		onClick()
		return true
	end, function ( element, menu, controller )
		CoD.Menu.SetButtonLabel( menu, Enum[@"luibutton"][@"lui_key_xba_pscross"], @"menu/select", nil, "ui_confirm" )
		return true
	end, false )
	-- hidden ones can't be focused
	local updateFocusability = button.updateFocusabilityFromState
	button.updateFocusabilityFromState = function ( element, controller )
		if element.enhHidden then
			element:makeNotFocusable( controller )
		else
			updateFocusability( element, controller )
		end
	end
	self:addElement( button )
	button.id = id
	self[id] = button
	table.insert( self.EnhButtons, button )
	return button
end

UI.ShowButton = function ( button, controller, show )
	if button.enhHidden == not show then
		return
	end
	button.enhHidden = not show
	button:setAlpha( show and 1 or 0 )
	if show then
		button:makeFocusable( controller )
	else
		button:makeNotFocusable( controller )
	end
end

-- wider popup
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
	popup.TitleLayoutElementL:setLeftRight( 0.5, 0.5, -HALF + 17, -HALF + 33 )
	popup.TitleLayoutElementR:setLeftRight( 0.5, 0.5, HALF - 35, HALF - 19 )
	popup.buttons:setLeftRight( 0.5, 0.5, -HALF + 20, -HALF + 668 )
	popup.featureOverlayButtonMouseOnly:setLeftRight( 0.5, 0.5, -HALF + 20, -HALF + 206 )
	popup.BTNQuit:setLeftRight( 0.5, 0.5, HALF - 46, HALF - 12 )
end

UI.NewMenu = function ( name, title, controller, narrow )
	local self = CoD.Menu.NewForUIEditor( name, controller )
	self:setClass( CoD[name] )
	self.soundSet = "none"
	self:setOwner( controller )
	self:setLeftRight( 0, 1, 0, 0 )
	self:setTopBottom( 0, 1, 0, 0 )
	self:playSound( "menu_open", controller )
	self.anyChildUsesUpdateState = true
	self:addElementToPendingUpdateStateList( self )
	self.EnhButtons = {}

	local CommomCenteredPopup = CoD.CommonCenteredPopup.new( self, controller, 0, 1, 0, 0, 0, 1, 0, 0 )
	CommomCenteredPopup.TitleText:setText( title )
	CommomCenteredPopup.HeaderBackground:setAlpha( 0 )
	CommomCenteredPopup.HeaderTopBar:setAlpha( 0 )
	CommomCenteredPopup.HeaderBottomBar:setAlpha( 0 )
	if not narrow then
		Widen( CommomCenteredPopup )
	end
	self:addElement( CommomCenteredPopup )
	self.CommomCenteredPopup = CommomCenteredPopup
	return self
end

-- line above the buttons
UI.NewHint = function ( self, left, width, top, text )
	local Hint = LUI.UIText.new( 0.5, 0.5, left, left + width, 0.5, 0.5, top, top + 22 )
	Hint:setRGB( 0.65, 0.63, 0.6 )
	Hint:setTTF( "notosans_bold" )
	Hint:setAlignment( Enum[@"luialignment"][@"lui_alignment_left"] )
	Hint:setText( text )
	self:addElement( Hint )
	self.Hint = Hint
end

-- lb and rb
UI.TabKeys = function ( self, controller, onStep )
	local KEYS = { { @"lui_key_lb", -1 }, { @"lui_key_rb", 1 } }
	for index = 1, #KEYS do
		local key, step = Enum[@"luibutton"][KEYS[index][1]], KEYS[index][2]
		self:AddButtonCallbackFunction( self, controller, key, nil, function ( element, menu, controller, model )
			PlaySoundAlias( "uin_toggle_generic" )
			onStep( step )
			return true
		end, function ( element, menu, controller )
			CoD.Menu.SetButtonLabel( menu, key, @"hash_0", nil, nil )
			return false
		end, false )
	end
end

UI.FinishMenu = function ( self, controller, focus )
	self:appendEventHandler( "input_source_changed", function ( element, event )
		event.menu = event.menu or self
		self:updateElementState( self, event )
	end )
	self:subscribeToModel( Engine[@"getmodelforcontroller"]( controller ).LastInput, function ( model )
		self:updateElementState( self, {
			name = "model_validation",
			menu = self,
			controller = controller,
			modelValue = model:get(),
			modelName = "LastInput"
		} )
	end, false )
	self:AddButtonCallbackFunction( self, controller, Enum[@"luibutton"][@"lui_key_xbb_pscircle"], nil, function ( element, menu, controller, model )
		GoBack( self, controller )
		return true
	end, function ( element, menu, controller )
		CoD.Menu.SetButtonLabel( menu, Enum[@"luibutton"][@"lui_key_xbb_pscircle"], @"menu/back", nil, nil )
		return true
	end, false )
	self.CommomCenteredPopup.buttons:setModel( self.buttonModel, controller )
	if CoD.isPC then
		self.CommomCenteredPopup.id = "CommomCenteredPopup"
	end
	self.__defaultFocus = focus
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
end

UI.CloseMenu = function ( self )
	self.CommomCenteredPopup:close()
	for index = 1, #self.EnhButtons do
		self.EnhButtons[index]:close()
	end
	if self.Hint then
		self.Hint:close()
	end
end
