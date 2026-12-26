--[[
      Interactive HUD Position Editor for Directed Mode & Zombie Counter
]]

------------------------

if CoD.isFrontend or CoD.isMultiplayer or CoD.isWarzone then
	return
end

CoD.InitEnhLuaFile()

------------------------

local JSON_PATH = "project-bo4/saved/server/EnhancementMain.json"

local DIRECTED_W = 410
local DIRECTED_H = 120
local DIRECTED_DEFAULT_X = 0
local DIRECTED_DEFAULT_Y = 535
local DIRECTED_MAX_X = 1510
local DIRECTED_MAX_Y = 960

local COUNTER_W = 360
local COUNTER_H = 34
local COUNTER_MAX_X = 1620
local COUNTER_MAX_Y = 1046

local BAR_X = 260
local BAR_W = 1400
local BAR_H = 116
local BAR_Y_BOTTOM = 940
local BAR_Y_TOP = 24
local BAR_BTN_OFFSET_Y = 40
local BAR_BTN_H = 64

local STEP_SIZES = { 10, 50, 2 }

local function Clamp( val, minVal, maxVal )
	if val < minVal then
		return minVal
	elseif val > maxVal then
		return maxVal
	end
	return val
end

local function GetCounterFont()
	local style = Engine[@"getdvarint"]("shield_enh_Counter_FontStyle")
	if style == 1 then
		return "notosans_bold"
	elseif style == 2 then
		return "notosans_light"
	elseif style == 3 then
		return "ttmussels_regular"
	elseif style == 4 then
		return "notosans_regular"
	elseif style == 5 then
		return "skorzhen"
	elseif style == 6 then
		return "dinnext_regular"
	elseif style == 7 then
		return "ttmussels_demibold"
	elseif style == 8 then
		return "shield_mom"
	end
	return "ttmussels_regular"
end

local function GetCounterPresetCoords()
	local preset = Engine[@"getdvarint"]("shield_enh_Counter_Position")
	if preset == 2 then
		return 831, 0
	elseif preset == 3 then
		return 1618, 551
	elseif preset == 4 then
		return 1618, 0
	elseif preset == 5 then
		return 5, 0
	end
	return 5, 551
end

local function MakeBorderLines( parent, x, y, w, h, thickness )
	local t = thickness or 2

	local top = LUI.UIImage.new( 0, 0, x, x + w, 0, 0, y, y + t )
	parent:addElement( top )

	local bottom = LUI.UIImage.new( 0, 0, x, x + w, 0, 0, y + h - t, y + h )
	parent:addElement( bottom )

	local left = LUI.UIImage.new( 0, 0, x, x + t, 0, 0, y, y + h )
	parent:addElement( left )

	local right = LUI.UIImage.new( 0, 0, x + w - t, x + w, 0, 0, y, y + h )
	parent:addElement( right )

	return { top, bottom, left, right }
end

local function RepositionBorderLines( borders, x, y, w, h, thickness )
	local t = thickness or 2
	borders[1]:setLeftRight( 0, 0, x, x + w )
	borders[1]:setTopBottom( 0, 0, y, y + t )

	borders[2]:setLeftRight( 0, 0, x, x + w )
	borders[2]:setTopBottom( 0, 0, y + h - t, y + h )

	borders[3]:setLeftRight( 0, 0, x, x + t )
	borders[3]:setTopBottom( 0, 0, y, y + h )

	borders[4]:setLeftRight( 0, 0, x + w - t, x + w )
	borders[4]:setTopBottom( 0, 0, y, y + h )
end

local function SetBorderStyle( borders, r, g, b, a )
	for i = 1, #borders do
		borders[i]:setRGB( r, g, b )
		borders[i]:setAlpha( a )
	end
end

local function MakeMenuButton( self, menu, controller, id, label, x, y, w, h, onClick )
	local btn = CoD.DirectorSelectButtonMiniInternal.new( menu, controller, 0, 0, x, x + w, 0, 0, y, y + h )
	btn.MiddleText:setTTF( "notosans_bold" )
	btn.MiddleText:setText( label )
	btn.MiddleTextFocus:setTTF( "notosans_bold" )
	btn.MiddleTextFocus:setText( label )

	btn:mergeStateConditions( {
		{
			stateName = "Locked",
			condition = function ( f_menu, f_element, f_event )
				return false
			end
		}
	} )

	btn:linkToElementModel( self, nil, false, function ( model )
		btn:setModel( model, controller )
	end )

	btn:registerEventHandler( "gain_focus", function ( element, event )
		local result = nil
		if element.gainFocus then
			result = element:gainFocus( event )
		elseif element.super and element.super.gainFocus then
			result = element.super:gainFocus( event )
		end
		CoD.Menu.UpdateButtonShownState( element, menu, controller, Enum[@"luibutton"][@"lui_key_xba_pscross"] )
		if result == nil then
			result = true
		end
		return result
	end )

	menu:AddButtonCallbackFunction( btn, controller, Enum[@"luibutton"][@"lui_key_xba_pscross"], "ui_confirm", function ( element, f_menu, f_controller, model )
		PlaySoundAlias( "uin_paint_image_flip_toggle" )
		onClick( f_controller )
		return true
	end, function ( element, f_menu, f_controller )
		CoD.Menu.SetButtonLabel( f_menu, Enum[@"luibutton"][@"lui_key_xba_pscross"], @"menu/select", nil, "ui_confirm" )
		return true
	end, false )

	self:addElement( btn )
	self[id] = btn
	btn.id = id
	return btn
end

------------------------

CoD.ShieldEnhHudPositionEditor = InheritFrom( CoD.Menu )
LUI.createMenu.ShieldEnhHudPositionEditor = function ( controller, f1_arg1 )
	local self = CoD.Menu.NewForUIEditor( "ShieldEnhHudPositionEditor", controller )
	local menu = self
	self:setClass( CoD.ShieldEnhHudPositionEditor )
	self.soundSet = "none"
	self:setOwner( controller )
	self:setLeftRight( 0, 1, 0, 0 )
	self:setTopBottom( 0, 1, 0, 0 )
	self:playSound( "menu_open", controller )
	self.anyChildUsesUpdateState = true
	menu:addElementToPendingUpdateStateList( self )

	-- Initial positions
	local directedCustom = Engine[@"getdvarint"]("shield_enh_Directed_CustomPos") == 1 and 1 or 0
	local directedX = DIRECTED_DEFAULT_X
	local directedY = DIRECTED_DEFAULT_Y
	if directedCustom == 1 then
		directedX = Clamp( Engine[@"getdvarint"]("shield_enh_Directed_PosX") or DIRECTED_DEFAULT_X, 0, DIRECTED_MAX_X )
		directedY = Clamp( Engine[@"getdvarint"]("shield_enh_Directed_PosY") or DIRECTED_DEFAULT_Y, 0, DIRECTED_MAX_Y )
	end

	local counterCustom = Engine[@"getdvarint"]("shield_enh_Counter_CustomPos") == 1 and 1 or 0
	local counterX, counterY = GetCounterPresetCoords()
	if counterCustom == 1 then
		counterX = Clamp( Engine[@"getdvarint"]("shield_enh_Counter_PosX") or counterX, 0, COUNTER_MAX_X )
		counterY = Clamp( Engine[@"getdvarint"]("shield_enh_Counter_PosY") or counterY, 0, COUNTER_MAX_Y )
	end

	local selectedTarget = "directed" -- "directed" or "counter"
	local stepIndex = 1
	local barAtTop = false
	local dragging = nil
	local dragOffsetX = 0
	local dragOffsetY = 0
	local lastCursorX = nil
	local lastCursorY = nil
	local receivedMouseMove = false

	if self.setHandleMouse then
		self:setHandleMouse( true )
	end
	if self.setHandleMouseMove then
		self:setHandleMouseMove( true )
	end
	if self.setHandleMouseButton then
		self:setHandleMouseButton( true )
	end

	-- 1. Semi-transparent backdrop + subtle center guide lines
	local Backdrop = LUI.UIImage.new( 0, 1, 0, 0, 0, 1, 0, 0 )
	Backdrop:setRGB( 0, 0, 0 )
	Backdrop:setAlpha( 0.50 )
	self:addElement( Backdrop )
	self.Backdrop = Backdrop

	local GuideV = LUI.UIImage.new( 0.5, 0.5, -1, 1, 0, 1, 0, 0 )
	GuideV:setRGB( 1, 1, 1 )
	GuideV:setAlpha( 0.15 )
	self:addElement( GuideV )
	self.GuideV = GuideV

	local GuideH = LUI.UIImage.new( 0, 1, 0, 0, 0.5, 0.5, -1, 1 )
	GuideH:setRGB( 1, 1, 1 )
	GuideH:setAlpha( 0.15 )
	self:addElement( GuideH )
	self.GuideH = GuideH

	-- 2. Full-screen DragCanvas (CoD.emptyFocusable added BEFORE bar buttons so buttons stay on top)
	local DragCanvas = CoD.emptyFocusable.new( menu, controller, 0, 1, 0, 0, 0, 1, 0, 0 )
	DragCanvas.id = "DragCanvas"
	if DragCanvas.setHandleMouse then
		DragCanvas:setHandleMouse( true )
	end
	if DragCanvas.setHandleMouseMove then
		DragCanvas:setHandleMouseMove( true )
	end
	if DragCanvas.setHandleMouseButton then
		DragCanvas:setHandleMouseButton( true )
	end
	DragCanvas:registerEventHandler( "gain_focus", function ( element, event )
		local result = nil
		if element.gainFocus then
			result = element:gainFocus( event )
		elseif element.super and element.super.gainFocus then
			result = element.super:gainFocus( event )
		end
		CoD.Menu.UpdateButtonShownState( element, menu, controller, Enum[@"luibutton"][@"lui_key_xba_pscross"] )
		if result == nil then
			result = true
		end
		return result
	end )
	self:addElement( DragCanvas )
	self.DragCanvas = DragCanvas

	-- 3. Directed Mode 1:1 Preview (410 x 120)
	local DirectedPreview = LUI.UIElement.new( 0, 0, directedX, directedX + DIRECTED_W, 0, 0, directedY, directedY + DIRECTED_H )
	DirectedPreview.id = "DirectedPreview"

	local DirBg = LUI.UIImage.new( 0, 0, 0, DIRECTED_W, 0, 0, 0, DIRECTED_H )
	DirBg:setRGB( 1, 1, 1 )
	DirBg:setAlpha( 1 )
	DirBg:setImage( RegisterImage(@"score_bg") )
	DirectedPreview:addElement( DirBg )

	local DirIcon = LUI.UIImage.new( 0, 0, 0, 55, 0, 0, 0, 50 )
	DirIcon:setRGB( 1, 1, 1 )
	DirIcon:setAlpha( 1 )
	DirIcon:setImage( RegisterImage(@"directed_image") )
	DirectedPreview:addElement( DirIcon )

	local DirTitle = LUI.UIText.new( 0, 0, 58, 388, 0, 0, 10, 40 )
	DirTitle:setRGB( 1, 0.35, 0.35 )
	DirTitle:setTTF( "skorzhen" )
	DirTitle:setAlignment( Enum[@"luialignment"][@"lui_alignment_left"] )
	DirTitle:setAlignment( Enum[@"luialignment"][@"lui_alignment_top"] )
	DirTitle:setText( "Pack-a-Punch" )
	DirectedPreview:addElement( DirTitle )

	local DirDesc = LUI.UIText.new( 0, 0, 13, 390, 0, 0, 55, 75 )
	DirDesc:setRGB( 1, 0.75, 0.35 )
	DirDesc:setTTF( "skorzhen" )
	DirDesc:setAlignment( Enum[@"luialignment"][@"lui_alignment_left"] )
	DirDesc:setAlignment( Enum[@"luialignment"][@"lui_alignment_top"] )
	DirDesc:setText( "Locate the four Encounters and get the Heads. (0/4)" )
	DirectedPreview:addElement( DirDesc )

	local DirTag = LUI.UIText.new( 0, 0, 4, 240, 0, 0, -20, -2 )
	DirTag:setRGB( 0.2, 0.9, 1 )
	DirTag:setTTF( "notosans_bold" )
	DirTag:setAlignment( Enum[@"luialignment"][@"lui_alignment_left"] )
	DirTag:setText( "DIRECTED MODE" )
	DirectedPreview:addElement( DirTag )

	local DirBorders = MakeBorderLines( DirectedPreview, 0, 0, DIRECTED_W, DIRECTED_H, 2 )

	self:addElement( DirectedPreview )
	self.DirectedPreview = DirectedPreview

	-- 4. Zombie Counter 1:1 Preview (360 x 34)
	local CounterPreview = LUI.UIElement.new( 0, 0, counterX, counterX + COUNTER_W, 0, 0, counterY, counterY + COUNTER_H )
	CounterPreview.id = "CounterPreview"

	local CounterBg = LUI.UIImage.new( 0, 0, 0, COUNTER_W, 0, 0, 0, COUNTER_H )
	CounterBg:setRGB( 0, 0, 0 )
	CounterBg:setAlpha( 0.35 )
	CounterPreview:addElement( CounterBg )

	local CounterText = LUI.UIText.new( 0, 0, 0, 600, 0, 0, 2, 32 )
	CounterText:setTTF( GetCounterFont() )
	CounterText:setAlignment( Enum[@"luialignment"][@"lui_alignment_left"] )
	if Engine[@"getdvarint"]("shield_enh_Counter_OnlyRemainingZombies") == 1 then
		CounterText:setText( "^524 ^1Zombies remaining" )
	else
		CounterText:setText( "^1Zombies: ^524 ^1(^524 ^1remaining)" )
	end
	CounterPreview:addElement( CounterText )

	local CounterTag = LUI.UIText.new( 0, 0, 4, 240, 0, 0, -20, -2 )
	CounterTag:setRGB( 1, 1, 1 )
	CounterTag:setTTF( "notosans_bold" )
	CounterTag:setAlignment( Enum[@"luialignment"][@"lui_alignment_left"] )
	CounterTag:setText( "ZOMBIE COUNTER" )
	CounterPreview:addElement( CounterTag )

	local CounterBorders = MakeBorderLines( CounterPreview, 0, 0, COUNTER_W, COUNTER_H, 2 )

	self:addElement( CounterPreview )
	self.CounterPreview = CounterPreview

	-- 5. Floating Control Bar elements added directly to self (1400 x 116)
	local BarBg = LUI.UIImage.new( 0, 0, BAR_X, BAR_X + BAR_W, 0, 0, BAR_Y_BOTTOM, BAR_Y_BOTTOM + BAR_H )
	BarBg:setRGB( 0.06, 0.06, 0.08 )
	BarBg:setAlpha( 0.88 )
	self:addElement( BarBg )
	self.BarBg = BarBg

	local BarBorders = MakeBorderLines( self, BAR_X, BAR_Y_BOTTOM, BAR_W, BAR_H, 2 )
	SetBorderStyle( BarBorders, 0.45, 0.55, 0.65, 0.85 )
	self.BarBorders = BarBorders

	local StatusText = LUI.UIText.new( 0, 0, BAR_X + 16, BAR_X + BAR_W - 16, 0, 0, BAR_Y_BOTTOM + 8, BAR_Y_BOTTOM + 30 )
	StatusText:setTTF( "notosans_bold" )
	StatusText:setRGB( 0.92, 0.95, 1.0 )
	StatusText:setAlignment( Enum[@"luialignment"][@"lui_alignment_center"] )
	self:addElement( StatusText )
	self.StatusText = StatusText

	-- Helpers to sync UI, dvars, and JSON
	local TargetButton = nil
	local StepButton = nil
	local BarPosButton = nil
	local barButtons = {}

	local function SyncDvarsAndLiveHud()
		Engine[@"setdvar"]( "shield_enh_Directed_CustomPos", directedCustom )
		Engine[@"setdvar"]( "shield_enh_Directed_PosX", directedX )
		Engine[@"setdvar"]( "shield_enh_Directed_PosY", directedY )
		Engine[@"setdvar"]( "shield_enh_Counter_CustomPos", counterCustom )
		Engine[@"setdvar"]( "shield_enh_Counter_PosX", counterX )
		Engine[@"setdvar"]( "shield_enh_Counter_PosY", counterY )

		if CoD.UpdateDirectedModePosition then
			CoD.UpdateDirectedModePosition()
		end
		if CoD.UpdateZombieCounterPosition then
			CoD.UpdateZombieCounterPosition()
		end
	end

	local function SavePositionsToJson()
		SyncDvarsAndLiveHud()
		local primaryCtrl = Engine[@"getprimarycontroller"]()
		Engine[@"exec"]( primaryCtrl, 'writejson "" Directed_CustomPos ' .. tostring( directedCustom ) .. ' bool ' .. JSON_PATH )
		Engine[@"exec"]( primaryCtrl, 'writejson "" Directed_PosX ' .. tostring( directedX ) .. ' uint64_t ' .. JSON_PATH )
		Engine[@"exec"]( primaryCtrl, 'writejson "" Directed_PosY ' .. tostring( directedY ) .. ' uint64_t ' .. JSON_PATH )
		Engine[@"exec"]( primaryCtrl, 'writejson "" Counter_CustomPos ' .. tostring( counterCustom ) .. ' bool ' .. JSON_PATH )
		Engine[@"exec"]( primaryCtrl, 'writejson "" Counter_PosX ' .. tostring( counterX ) .. ' uint64_t ' .. JSON_PATH )
		Engine[@"exec"]( primaryCtrl, 'writejson "" Counter_PosY ' .. tostring( counterY ) .. ' uint64_t ' .. JSON_PATH )
	end

	local function RefreshEditorVisuals()
		DirectedPreview:setLeftRight( 0, 0, directedX, directedX + DIRECTED_W )
		DirectedPreview:setTopBottom( 0, 0, directedY, directedY + DIRECTED_H )

		CounterPreview:setLeftRight( 0, 0, counterX, counterX + COUNTER_W )
		CounterPreview:setTopBottom( 0, 0, counterY, counterY + COUNTER_H )

		if selectedTarget == "directed" then
			SetBorderStyle( DirBorders, 0.2, 0.9, 1.0, 1.0 )
			DirTag:setRGB( 0.2, 0.9, 1.0 )
			DirTag:setAlpha( 1.0 )
			SetBorderStyle( CounterBorders, 1.0, 1.0, 1.0, 0.35 )
			CounterTag:setRGB( 1.0, 1.0, 1.0 )
			CounterTag:setAlpha( 0.55 )
		else
			SetBorderStyle( DirBorders, 1.0, 1.0, 1.0, 0.35 )
			DirTag:setRGB( 1.0, 1.0, 1.0 )
			DirTag:setAlpha( 0.55 )
			SetBorderStyle( CounterBorders, 0.2, 0.9, 1.0, 1.0 )
			CounterTag:setRGB( 0.2, 0.9, 1.0 )
			CounterTag:setAlpha( 1.0 )
		end

		local activeLabel = selectedTarget == "directed" and "Directed Mode" or "Zombie Counter"
		StatusText:setText(
			"Active: " .. activeLabel ..
			"   |   Directed: (" .. directedX .. ", " .. directedY .. ")" ..
			"   |   Counter: (" .. counterX .. ", " .. counterY .. ")" ..
			"   |   Drag boxes, click screen, or use Arrow Keys"
		)

		if TargetButton ~= nil then
			local tLabel = selectedTarget == "directed" and "Edit: Directed" or "Edit: Counter"
			TargetButton.MiddleText:setText( tLabel )
			TargetButton.MiddleTextFocus:setText( tLabel )
		end

		if StepButton ~= nil then
			local sLabel = "Step: " .. tostring( STEP_SIZES[stepIndex] ) .. "px"
			StepButton.MiddleText:setText( sLabel )
			StepButton.MiddleTextFocus:setText( sLabel )
		end

		if BarPosButton ~= nil then
			local bLabel = barAtTop and "Bar: Top" or "Bar: Bottom"
			BarPosButton.MiddleText:setText( bLabel )
			BarPosButton.MiddleTextFocus:setText( bLabel )
		end
	end

	local function SetBarTopBottom( barY )
		BarBg:setTopBottom( 0, 0, barY, barY + BAR_H )
		RepositionBorderLines( BarBorders, BAR_X, barY, BAR_W, BAR_H, 2 )
		StatusText:setTopBottom( 0, 0, barY + 8, barY + 30 )
		local btnY = barY + BAR_BTN_OFFSET_Y
		for i = 1, #barButtons do
			barButtons[i]:setTopBottom( 0, 0, btnY, btnY + BAR_BTN_H )
		end
	end

	local function MoveActiveBy( dx, dy )
		if selectedTarget == "directed" then
			directedX = Clamp( directedX + dx, 0, DIRECTED_MAX_X )
			directedY = Clamp( directedY + dy, 0, DIRECTED_MAX_Y )
			directedCustom = 1
		else
			counterX = Clamp( counterX + dx, 0, COUNTER_MAX_X )
			counterY = Clamp( counterY + dy, 0, COUNTER_MAX_Y )
			counterCustom = 1
		end
		SyncDvarsAndLiveHud()
		RefreshEditorVisuals()
	end

	-- Build all 9 Control Bar buttons directly on self (exact HudMenu.lua pattern)
	local btnY = BAR_Y_BOTTOM + BAR_BTN_OFFSET_Y
	local curX = BAR_X + 16
	local gap = 12

	TargetButton = MakeMenuButton( self, menu, controller, "HudEdit_TargetBtn", "Edit: Directed", curX, btnY, 210, BAR_BTN_H, function ()
		if selectedTarget == "directed" then
			selectedTarget = "counter"
		else
			selectedTarget = "directed"
		end
		RefreshEditorVisuals()
	end )
	table.insert( barButtons, TargetButton )
	curX = curX + 210 + gap

	local LeftButton = MakeMenuButton( self, menu, controller, "HudEdit_LeftBtn", "<", curX, btnY, 70, BAR_BTN_H, function ()
		MoveActiveBy( -STEP_SIZES[stepIndex], 0 )
	end )
	table.insert( barButtons, LeftButton )
	curX = curX + 70 + gap

	local UpButton = MakeMenuButton( self, menu, controller, "HudEdit_UpBtn", "UP", curX, btnY, 70, BAR_BTN_H, function ()
		MoveActiveBy( 0, -STEP_SIZES[stepIndex] )
	end )
	table.insert( barButtons, UpButton )
	curX = curX + 70 + gap

	local DownButton = MakeMenuButton( self, menu, controller, "HudEdit_DownBtn", "DN", curX, btnY, 70, BAR_BTN_H, function ()
		MoveActiveBy( 0, STEP_SIZES[stepIndex] )
	end )
	table.insert( barButtons, DownButton )
	curX = curX + 70 + gap

	local RightButton = MakeMenuButton( self, menu, controller, "HudEdit_RightBtn", ">", curX, btnY, 70, BAR_BTN_H, function ()
		MoveActiveBy( STEP_SIZES[stepIndex], 0 )
	end )
	table.insert( barButtons, RightButton )
	curX = curX + 70 + gap

	StepButton = MakeMenuButton( self, menu, controller, "HudEdit_StepBtn", "Step: 10px", curX, btnY, 165, BAR_BTN_H, function ()
		stepIndex = ( stepIndex % #STEP_SIZES ) + 1
		RefreshEditorVisuals()
	end )
	table.insert( barButtons, StepButton )
	curX = curX + 165 + gap

	BarPosButton = MakeMenuButton( self, menu, controller, "HudEdit_BarPosBtn", "Bar: Bottom", curX, btnY, 175, BAR_BTN_H, function ()
		barAtTop = not barAtTop
		SetBarTopBottom( barAtTop and BAR_Y_TOP or BAR_Y_BOTTOM )
		RefreshEditorVisuals()
	end )
	table.insert( barButtons, BarPosButton )
	curX = curX + 175 + gap

	local ResetButton = MakeMenuButton( self, menu, controller, "HudEdit_ResetBtn", "Reset", curX, btnY, 140, BAR_BTN_H, function ()
		directedCustom = 0
		directedX = DIRECTED_DEFAULT_X
		directedY = DIRECTED_DEFAULT_Y
		counterCustom = 0
		counterX, counterY = GetCounterPresetCoords()
		SavePositionsToJson()
		RefreshEditorVisuals()
	end )
	table.insert( barButtons, ResetButton )
	curX = curX + 140 + gap

	local SaveButton = MakeMenuButton( self, menu, controller, "HudEdit_SaveBtn", "Save & Close", curX, btnY, 226, BAR_BTN_H, function ( f_controller )
		SavePositionsToJson()
		GoBack( self, f_controller )
	end )
	table.insert( barButtons, SaveButton )

	self.TargetButton = TargetButton
	self.LeftButton = LeftButton
	self.UpButton = UpButton
	self.DownButton = DownButton
	self.RightButton = RightButton
	self.StepButton = StepButton
	self.BarPosButton = BarPosButton
	self.ResetButton = ResetButton
	self.SaveButton = SaveButton

	-- Coordinate conversion from window/event space to 1920x1080 LUI space
	local function GetLuiCoords( event )
		if event == nil or event.x == nil or event.y == nil then
			return nil, nil
		end
		local mLeft, mTop, mRight, mBottom = 0, 0, 1920, 1080
		local okRect, l, t, r, b = pcall( function ()
			if self.getRect then
				return self:getRect()
			end
			return nil
		end )
		if okRect and l ~= nil and t ~= nil and r ~= nil and b ~= nil and r > l and b > t then
			mLeft, mTop, mRight, mBottom = l, t, r, b
		elseif self.getScreenRect then
			local okScr, sl, st, sr, sb = pcall( function ()
				return self:getScreenRect( controller )
			end )
			if okScr and sl ~= nil and st ~= nil and sr ~= nil and sb ~= nil and sr > sl and sb > st then
				mLeft, mTop, mRight, mBottom = sl, st, sr, sb
			end
		end
		local luiX = ( ( event.x - mLeft ) / ( mRight - mLeft ) ) * 1920
		local luiY = ( ( event.y - mTop ) / ( mBottom - mTop ) ) * 1080
		return luiX, luiY, mLeft, mTop, mRight, mBottom
	end

	local function IsInsideRect( px, py, rx, ry, rw, rh )
		return px >= rx and px <= ( rx + rw ) and py >= ry and py <= ( ry + rh )
	end

	local function IsInsideControlBar( lx, ly )
		local barY = barAtTop and BAR_Y_TOP or BAR_Y_BOTTOM
		return IsInsideRect( lx, ly, BAR_X, barY, BAR_W, BAR_H )
	end

	local function ApplyDragAt( lx, ly )
		if dragging == "directed" then
			directedX = Clamp( math.floor( lx - dragOffsetX + 0.5 ), 0, DIRECTED_MAX_X )
			directedY = Clamp( math.floor( ly - dragOffsetY + 0.5 ), 0, DIRECTED_MAX_Y )
			directedCustom = 1
		elseif dragging == "counter" then
			counterX = Clamp( math.floor( lx - dragOffsetX + 0.5 ), 0, COUNTER_MAX_X )
			counterY = Clamp( math.floor( ly - dragOffsetY + 0.5 ), 0, COUNTER_MAX_Y )
			counterCustom = 1
		else
			return
		end
		SyncDvarsAndLiveHud()
		RefreshEditorVisuals()
	end

	-- Track FreeCursor position (raw window pixels on PC, matching self:getRect()) to drive smooth mouse drag
	pcall( function ()
		if DataSources and DataSources.FreeCursor and DataSources.FreeCursor.getModel then
			local fcModel = DataSources.FreeCursor.getModel( controller )
			if fcModel and fcModel.position then
				self:subscribeToModel( fcModel.position, function ( model )
					local ok, fx, fy = pcall( function ()
						return model:get()
					end )
					if ok and type( fx ) == "number" and type( fy ) == "number" then
						local cx, cy = nil, nil
						if fx <= 1.05 and fy <= 1.05 then
							cx = fx * 1920
							cy = fy * 1080
						else
							cx, cy = GetLuiCoords( { x = fx, y = fy } )
						end
						if cx ~= nil and cy ~= nil then
							lastCursorX = cx
							lastCursorY = cy
							if dragging ~= nil and not receivedMouseMove then
								ApplyDragAt( cx, cy )
							end
						end
					end
				end, false )
			end
		end
	end )

	local function HandleCanvasPressAt( lx, ly )
		if lx == nil or ly == nil or IsInsideControlBar( lx, ly ) then
			return
		end

		local hitCounter = IsInsideRect( lx, ly, counterX, counterY, COUNTER_W, COUNTER_H )
		local hitDirected = IsInsideRect( lx, ly, directedX, directedY, DIRECTED_W, DIRECTED_H )

		if hitCounter and hitDirected then
			selectedTarget = "counter"
			dragging = "counter"
			dragOffsetX = lx - counterX
			dragOffsetY = ly - counterY
		elseif hitCounter then
			selectedTarget = "counter"
			dragging = "counter"
			dragOffsetX = lx - counterX
			dragOffsetY = ly - counterY
		elseif hitDirected then
			selectedTarget = "directed"
			dragging = "directed"
			dragOffsetX = lx - directedX
			dragOffsetY = ly - directedY
		else
			dragging = selectedTarget
			if selectedTarget == "directed" then
				dragOffsetX = DIRECTED_W * 0.5
				dragOffsetY = DIRECTED_H * 0.5
			else
				dragOffsetX = COUNTER_W * 0.5
				dragOffsetY = COUNTER_H * 0.5
			end
			ApplyDragAt( lx, ly )
			return
		end

		RefreshEditorVisuals()
	end

	-- Mouse Drag + Click-to-Place (BO4 native mousedown/mousemove/mouseup + FreeCursor.position)
	local function OnMouseDown( element, event )
		if event and event._hudPosHandled then
			return
		end
		if event and event.button ~= nil and event.button ~= "left" and event.button ~= 0 then
			return
		end
		if event then
			event._hudPosHandled = true
		end
		local lx, ly = GetLuiCoords( event )
		if lx ~= nil and ly ~= nil then
			lastCursorX = lx
			lastCursorY = ly
			HandleCanvasPressAt( lx, ly )
		end
	end

	local function OnMouseMove( element, event )
		if event and event._hudPosHandledMove then
			return
		end
		if event then
			event._hudPosHandledMove = true
		end
		local lx, ly = GetLuiCoords( event )
		if lx ~= nil and ly ~= nil then
			receivedMouseMove = true
			lastCursorX = lx
			lastCursorY = ly
			if dragging ~= nil then
				ApplyDragAt( lx, ly )
			end
		end
	end

	local function OnMouseUp( element, event )
		if event and event._hudPosHandledUp then
			return
		end
		if event then
			event._hudPosHandledUp = true
		end
		dragging = nil
	end

	DragCanvas:registerEventHandler( "mousedown", OnMouseDown )
	DragCanvas:registerEventHandler( "mousemove", OnMouseMove )
	DragCanvas:registerEventHandler( "mouseup", OnMouseUp )
	DragCanvas:registerEventHandler( "leftmousedown", OnMouseDown )
	DragCanvas:registerEventHandler( "mousedrag", OnMouseMove )
	DragCanvas:registerEventHandler( "leftmouseup", OnMouseUp )

	-- Backup click-to-place on DragCanvas via ui_confirm (fires when clicking anywhere outside bar buttons)
	menu:AddButtonCallbackFunction( DragCanvas, controller, Enum[@"luibutton"][@"lui_key_xba_pscross"], "ui_confirm", function ( element, f_menu, f_controller, model )
		if dragging == nil and lastCursorX ~= nil and lastCursorY ~= nil and not IsInsideControlBar( lastCursorX, lastCursorY ) then
			HandleCanvasPressAt( lastCursorX, lastCursorY )
			dragging = nil
			return true
		end
		return false
	end, function ( element, f_menu, f_controller )
		return false
	end, false )

	-- Append to menu root (never replace built-in CoD.Menu mouse routing!)
	self:appendEventHandler( "mousedown", OnMouseDown )
	self:appendEventHandler( "mousemove", OnMouseMove )
	self:appendEventHandler( "mouseup", OnMouseUp )
	self:appendEventHandler( "leftmousedown", OnMouseDown )
	self:appendEventHandler( "mousedrag", OnMouseMove )
	self:appendEventHandler( "leftmouseup", OnMouseUp )

	-- Keyboard Arrow Keys / D-Pad via gamepad_button
	self:appendEventHandler( "gamepad_button", function ( element, event )
		if event and event.down then
			if event.button == "left" or event.button == "dpad_left" then
				MoveActiveBy( -STEP_SIZES[stepIndex], 0 )
			elseif event.button == "right" or event.button == "dpad_right" then
				MoveActiveBy( STEP_SIZES[stepIndex], 0 )
			elseif event.button == "up" or event.button == "dpad_up" then
				MoveActiveBy( 0, -STEP_SIZES[stepIndex] )
			elseif event.button == "down" or event.button == "dpad_down" then
				MoveActiveBy( 0, STEP_SIZES[stepIndex] )
			end
		end
	end )

	-- ESC / Circle: save and close
	menu:AddButtonCallbackFunction( self, controller, Enum[@"luibutton"][@"lui_key_xbb_pscircle"], nil, function ( element, f_menu, f_controller, model )
		SavePositionsToJson()
		GoBack( self, f_controller )
		return true
	end, function ( element, f_menu, f_controller )
		CoD.Menu.SetButtonLabel( f_menu, Enum[@"luibutton"][@"lui_key_xbb_pscircle"], @"menu/back", nil, nil )
		return true
	end, false )

	self:appendEventHandler( "input_source_changed", function ( f9_arg0, f9_arg1 )
		f9_arg1.menu = f9_arg1.menu or menu
		menu:updateElementState( self, f9_arg1 )
	end )

	local controllerModel = Engine[@"getmodelforcontroller"]( controller )
	self:subscribeToModel( controllerModel.LastInput, function ( f10_arg0 )
		menu:updateElementState( self, {
			name = "model_validation",
			menu = menu,
			controller = controller,
			modelValue = f10_arg0:get(),
			modelName = "LastInput"
		} )
	end, false )

	RefreshEditorVisuals()

	self.__defaultFocus = TargetButton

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

	return self
end

CoD.ShieldEnhHudPositionEditor.__resetProperties = function ( self )
end

CoD.ShieldEnhHudPositionEditor.__clipsPerState = {
	DefaultState = {
		DefaultClip = function ( self, controller )
			self:__resetProperties()
			self:setupElementClipCounter( 0 )
		end
	}
}

CoD.ShieldEnhHudPositionEditor.__onClose = function ( self )
	if self.TargetButton then self.TargetButton:close() end
	if self.LeftButton then self.LeftButton:close() end
	if self.UpButton then self.UpButton:close() end
	if self.DownButton then self.DownButton:close() end
	if self.RightButton then self.RightButton:close() end
	if self.StepButton then self.StepButton:close() end
	if self.BarPosButton then self.BarPosButton:close() end
	if self.ResetButton then self.ResetButton:close() end
	if self.SaveButton then self.SaveButton:close() end
	if self.StatusText then self.StatusText:close() end
	if self.BarBorders then
		for i = 1, #self.BarBorders do
			self.BarBorders[i]:close()
		end
	end
	if self.BarBg then self.BarBg:close() end
	if self.CounterPreview then self.CounterPreview:close() end
	if self.DirectedPreview then self.DirectedPreview:close() end
	if self.DragCanvas then self.DragCanvas:close() end
	if self.GuideH then self.GuideH:close() end
	if self.GuideV then self.GuideV:close() end
	if self.Backdrop then self.Backdrop:close() end
end
