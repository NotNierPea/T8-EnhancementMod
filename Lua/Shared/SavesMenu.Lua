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

local FOLDER = "project-bo4/saved/server/"

local SAVES = {
	{ slot = 1, title = "SLOT 1", file = "EnhGameSave" },
	{ slot = 2, title = "SLOT 2", file = "EnhGameSave_2" },
	{ slot = 3, title = "SLOT 3", file = "EnhGameSave_3" },
	{ slot = 4, title = "SLOT 4", file = "EnhGameSave_4" },
	{ slot = 5, title = "SLOT 5", file = "EnhGameSave_5" }
}

local MAPS = {
	[0] = { name = "Voyage of Despair", image = "img_zm_zodt8_aar_preview", playlist = 253 },
	[1] = { name = "IX", image = "img_zm_towers_aar_preview", playlist = 257 },
	[2] = { name = "Blood of the Dead", image = "img_zm_escape_aar_preview", playlist = 261 },
	[3] = { name = "Classified", image = "img_zm_office_aar_preview", playlist = 265 },
	[4] = { name = "Dead of the Night", image = "img_zm_mansion_aar_preview", playlist = 269 },
	[5] = { name = "Ancient Evil", image = "img_zm_red_aar_preview", playlist = 273 },
	[6] = { name = "Alpha Omega", image = "img_zm_alpha_omega_aar_preview", playlist = 277 },
	[7] = { name = "Tag der Toten", image = "img_zm_orange_aar_preview", playlist = 281 }
}

local KEYS = { "map", "round", "points", "kills", "time", "playtime", "set_classicmode", "set_gums", "set_directedmode" }

-- modes the save was made with
local MODES = {
	{ key = "set_classicmode", dvar = "shield_enh_ClassicMode", name = "Classic Mode" },
	{ key = "set_directedmode", dvar = "shield_enh_DirectedMode", name = "Directed Mode" },
	{ key = "set_gums", dvar = "shield_enh_Gums" }
}

local function Exec( command )
	Engine[@"exec"]( Engine[@"getprimarycontroller"](), command )
end

local function SaveDvar( save, key )
	return "shield_enh_save" .. save.slot .. "_" .. key
end

local function ReadSaves()
	for index = 1, #SAVES do
		for key = 1, #KEYS do
			Exec( "readjson " .. SaveDvar( SAVES[index], KEYS[key] ) .. ' "" ' .. KEYS[key] .. " int64_t -1 true " .. FOLDER .. SAVES[index].file .. ".json" )
		end
	end
end

local function SaveValue( save, key )
	return tonumber( Engine[@"getdvarstring"]( SaveDvar( save, key ) ) or "" ) or -1
end

local function SavedMap( save )
	return MAPS[SaveValue( save, "map" )]
end

------------------------

local function Commas( number )
	local text = string.format( "%d", number )
	while true do
		local count
		text, count = string.gsub( text, "^(%d+)(%d%d%d)", "%1,%2" )
		if count == 0 then
			return text
		end
	end
end

local function Duration( seconds )
	local minutes = math.floor( seconds / 60 )
	local hours = math.floor( minutes / 60 )
	if hours > 0 then
		return hours .. "h " .. ( minutes - hours * 60 ) .. "m"
	end
	return minutes .. "m"
end

-- numbers here are too small for a full time, so split it
local function SecondsSince( time )
	local ok, now = pcall( function ()
		return tostring( Engine[@"getcurrentutctimestr"]() )
	end )
	if not ok or not string.find( now, "^%d%d%d%d%d%d%d%d%d%d$" ) or not string.find( time, "^%d%d%d%d%d%d%d%d%d%d$" ) then
		return nil
	end
	local big = tonumber( string.sub( now, 1, 5 ) ) - tonumber( string.sub( time, 1, 5 ) )
	return big * 100000 + tonumber( string.sub( now, 6 ) ) - tonumber( string.sub( time, 6 ) )
end

local function TimeAgo( save )
	local seconds = SecondsSince( Engine[@"getdvarstring"]( SaveDvar( save, "time" ) ) or "" )
	if seconds == nil then
		return nil
	elseif seconds < 60 then
		return "just now"
	elseif seconds < 3600 then
		return math.floor( seconds / 60 ) .. " min ago"
	elseif seconds < 86400 then
		return math.floor( seconds / 3600 ) .. " h ago"
	end
	local days = math.floor( seconds / 86400 )
	return days .. ( days == 1 and " day ago" or " days ago" )
end

local function Join( parts )
	return table.concat( parts, "   |   " )
end

local function DetailText( save )
	local parts = { Commas( SaveValue( save, "points" ) ) .. " points" }
	if SaveValue( save, "playtime" ) >= 0 then
		table.insert( parts, Duration( SaveValue( save, "playtime" ) ) .. " played" )
	end
	if SaveValue( save, "kills" ) >= 0 then
		table.insert( parts, Commas( SaveValue( save, "kills" ) ) .. " kills" )
	end
	local ago = TimeAgo( save )
	if ago then
		table.insert( parts, ago )
	end
	return Join( parts )
end

local function ModeText( save )
	local parts = {}
	for index = 1, #MODES do
		if MODES[index].name and SaveValue( save, MODES[index].key ) == 1 then
			table.insert( parts, MODES[index].name )
		end
	end
	return Join( parts )
end

------------------------

local function LaunchSave( self, controller, save )
	local playlist = SavedMap( save ).playlist

	for index = 1, #MODES do
		local value = SaveValue( save, MODES[index].key )
		if value >= 0 then
			Exec( "set " .. MODES[index].dvar .. " " .. value )
		end
	end
	Exec( "set shield_enh_SaveSlot_Load " .. save.slot )
	Exec( "set shield_enh_SaveGame_Load 1" )

	CoD.OverlayUtility.CreateOverlay( controller, self, "EnhSaveLoaded" )

	-- leave current lobby
	if LobbyData.GetCurrentMenuTarget()[@"name"] ~= LuaEnum.UI.DIRECTOR_ONLINE_ZM_PREGAME then
		Engine[@"lobbyevent"]( "OnGoBack", {
			controller = controller,
			withParty = LuaEnum.LEAVE_WITH_PARTY.WITHOUT
		} )
	end

	-- load after leaving
	self:addElement( LUI.UITimer.newElementTimer( 3500, true, function ()
		Engine[@"setplaylistid"]( playlist )
		LuaUtils.SetQuickplayPlaylistID( playlist )
		CoD.ZombieUtility.SetPlaylistTab( 3, @"hash_773b5b4896f886cb" )
		CoD.DirectorUtility.NavigateToPrivateLobbyForCurrentMode( self, controller )

		self:addElement( LUI.UITimer.newElementTimer( 7000, true, function ()
			Exec( "lobbylaunchgame" )
		end ) )
	end ) )
end

------------------------

-- 1080p, from the middle
local LEFT, WIDTH, TOP = -317, 629, -372
local ROW_HEIGHT, ROW_STEP, DELETE_WIDTH = 146, 156, 112

local MENU = CoD.isFrontend and "Shield_Enh_SavesPopup" or "ShieldEnhSaveOptions"

CoD[MENU] = InheritFrom( CoD.Menu )
LUI.createMenu[MENU] = function ( controller )
	local UI = CoD.EnhMenuUI
	local self = UI.NewMenu( MENU, CoD.isFrontend and "SAVED GAMES" or "SAVE GAME", controller, true )
	UI.NewHint( self, LEFT, WIDTH, TOP - 34, CoD.isFrontend and "Pick a save to load it. Saves are for solo only." or "Pick a slot to save in. Saves are for solo only." )

	local cards = {}
	local asking, busy = nil, false

	local function Refresh()
		for index = 1, #cards do
			local card, save = cards[index], SAVES[index]
			local map = SavedMap( save )
			UI.SetPicture( card.Picture, map and map.image )
			card.Name:setText( map and map.name .. " | Round: " .. SaveValue( save, "round" ) or "No Save Available.." )
			card.Detail:setText( map and DetailText( save ) or "" )
			card.Ask:setText( asking == card and "Click again to overwrite" or map and ModeText( save ) or "" )
			UI.SetButtonText( card.Delete, asking == card.Delete and "Sure?" or "Delete" )
			-- make room for delete
			card:setLeftRight( 0.5, 0.5, LEFT, LEFT + WIDTH - ( map and DELETE_WIDTH + 8 or 0 ) )
			card.Delete:setLeftRight( 0.5, 0.5, LEFT + WIDTH - ( map and DELETE_WIDTH or 0 ), LEFT + WIDTH )
			UI.ShowButton( card.Delete, controller, map ~= nil )
		end
	end

	-- first click only asks
	local function Asked( button )
		if asking == button then
			asking = nil
			return true
		end
		asking = button
		Refresh()
		return false
	end

	local function PickSave( card, save )
		local map = SavedMap( save )
		if busy then
			return
		end

		if CoD.isFrontend then
			asking = nil
			Refresh()
			if map then
				busy = true
				LaunchSave( self, controller, save )
			end
			return
		end

		if map and not Asked( card ) then
			return
		end

		busy = true
		Exec( "set shield_enh_SaveSlot " .. save.slot )
		Exec( "set shield_enh_SaveGame 1" )
		CloseStartMenu( self, controller )
	end

	for index = 1, #SAVES do
		local save = SAVES[index]
		local top = TOP + ( index - 1 ) * ROW_STEP

		local card = nil
		card = UI.NewButton( self, controller, "Save" .. index, LEFT, top, WIDTH, ROW_HEIGHT, function ()
			PickSave( card, save )
		end )
		UI.FlatFocus( card )
		UI.SetButtonText( card, "" )
		card.Picture = LUI.UIImage.new( 0, 1, 5, -5, 0, 1, 5, -5 )
		card.Picture:setAlpha( 0 )
		card:addElement( card.Picture )
		card.Shade = LUI.UIImage.new( 0, 1, 5, -5, 0, 1, 5, -5 )
		card.Shade:setRGB( 0, 0, 0 )
		card.Shade:setAlpha( 0.6 )
		card:addElement( card.Shade )
		card.Caption = UI.Label( card, save.title, 18, -18, 14, 34 )
		card.Caption:setRGB( 1, 0.8, 0.3 )
		card.Ask = UI.Label( card, "", 18, -18, 14, 34, @"lui_alignment_right" )
		card.Name = UI.Label( card, "", 18, -18, 80, 108 )
		card.Detail = UI.Label( card, "", 18, -18, 114, 132 )
		card.Detail:setRGB( 0.65, 0.63, 0.6 )

		card.Delete = UI.NewButton( self, controller, "Delete" .. index, LEFT + WIDTH - DELETE_WIDTH, top, DELETE_WIDTH, ROW_HEIGHT, function ()
			if busy or not Asked( card.Delete ) then
				return
			end
			-- no map means empty
			Exec( 'writejson "" map -1 int32_t ' .. FOLDER .. save.file .. ".json" )
			Exec( "set " .. SaveDvar( save, "map" ) .. " -1" )
			self:addElement( LUI.UITimer.newElementTimer( 100, true, Refresh ) )
		end )
		card.Delete.MiddleText:setTopBottom( 0.5, 0.5, -10, 10 )
		card.Delete.MiddleTextFocus:setTopBottom( 0.5, 0.5, -10, 10 )
		cards[index] = card
	end

	Refresh()
	ReadSaves()

	-- the reads land a bit later
	self:addElement( LUI.UITimer.newElementTimer( 100, true, Refresh ) )
	self:addElement( LUI.UITimer.newElementTimer( 500, true, Refresh ) )

	UI.FinishMenu( self, controller, cards[1] )

	CoD.EnhModPrintInfo( "Called", MENU )
	return self
end

CoD[MENU].__resetProperties = function ( self )

end

CoD[MENU].__clipsPerState = {
	DefaultState = {
		DefaultClip = function ( self, controller )
			self:__resetProperties()
			self:setupElementClipCounter( 0 )
		end
	}
}

CoD[MENU].__onClose = function ( self )
	CoD.EnhMenuUI.CloseMenu( self )
end
