--[[
      .\hksc.exe '.\Lua\In-Game Side\More Players Fixes\MorePlayersHud.Lua' -o 'c:\Program Files (x86)\Call of Duty Black Ops 4\project-bo4\mods\EnhancementModT8\Lua\Game\MorePlayersHud.luac'
]]

------------------------

if CoD.isFrontend or CoD.isMultiplayer or CoD.isWarzone then
	return
end

CoD.InitEnhLuaFile()

------------------------

--[[
	Everyone else's portrait and points in the HUD with more than four players. The engine fills the HUD's list
	(PlayerList.0 to 3) for clients 0 to 3 only, but the scoreboard's models (Clients.<n>) are there for every player:
	this list is made of those, in the look of the HUD in use. It takes the place of the game's three entries once there
	is a fifth player. The portraits are the client's work (more_players.cpp, Clients.<n>.zombiePlayerIcon), without it
	the scoreboard's icons.
]]

local MAX_CLIENTS = 18
local MAX_ROWS = 8
local GAME_CLIENTS = 4

local function Value( model )
	if model == nil then
		return nil
	end
	return ( model:get() )
end

local function Number( model )
	local value = Value( model )
	return value ~= nil and tonumber( value ) or nil
end

local function IsRush( controller )
	return CoD.HUDUtility.IsAnyGameType( controller, "zstandard" )
end

local function Center( element, x, y, width, height, scale )
	element:setLeftRight( 0, 0, x - width / 2, x + width / 2 )
	element:setTopBottom( 0, 0, y - height / 2, y + height / 2 )
	element:setScale( scale, scale )
end

------------------------ points

-- a score's changes fly off as points, together every 200 ms (a crowd's would be hundreds of elements)
local function WatchPoints( host, client, controller, menu, small )
	local scoreboard = Engine[@"getmodelforclient"]( client ):create( "scoreboard" )
	local score = scoreboard:create( "score" )
	host.lastAnim = 0
	host.activeScoreElements = 0
	host.accountedForScore = Number( score )

	host:subscribeToModel( score, function ( model )
		local now = Number( score )
		if now == nil then
			return
		end
		if host.accountedForScore == nil then
			host.accountedForScore = now
		end
		if host.pointsWaiting or now == host.accountedForScore then
			return
		end
		host.pointsWaiting = true
		host:addElement( LUI.UITimer.newElementTimer( 200, true, function ()
			host.pointsWaiting = nil
			local total = Number( score )
			if total == nil then
				return
			end
			local change = total - host.accountedForScore
			host.accountedForScore = total
			if change ~= 0 and not host.pointsOff and host.activeScoreElements < 4 then
				CoD.HUDUtility.ZMScrEmitPoints( host, change, controller, menu, small, false )
			end
		end ) )
	end, false )
end

-- the game's own, for clients 0 to 3: a later player has them in entries 1 to 4 and their own score is none of the four
CoD.MorePlayersHudReload = function ()
	local utility = CoD.HUDUtility
	if utility == nil or utility.ZMScrPostLoad == nil or utility.ZMScrPostLoad == utility.enhPostLoad then
		return
	end

	local game = utility.ZMScrPostLoad
	utility.ZMScrPostLoad = function ( score, controller, menu )
		local own = Engine[@"getclientnum"]( controller )
		local later = own ~= nil and own >= GAME_CLIENTS and not IsRush( controller )
		if later and score.ZMScrPlusPoints4 == nil then
			local points = LUI.UIElement.new( 0, 0, 130, 258, 0, 0, -75, 24 )
			points:setScale( 0.75, 0.75 )
			score:addElement( points )
			score.ZMScrPlusPoints4 = points
		end
		game( score, controller, menu )
		if later then
			WatchPoints( score.ZMScrPlusPoints0, own, controller, menu, false )
		end
	end
	utility.enhPostLoad = utility.ZMScrPostLoad
end

------------------------ outfits

--[[
	The support mod's outfits with a portrait of their own (its SprayGestureWheel.lua has the same list: keep both the same).
	Its scripts tell every HUD each player's outfit: client, character, outfit.
]]
local OUTFIT_ICONS = {
	[@"shield/outfits/support/zm/1/name"] = @"peaks_portrait",
	[@"shield/outfits/support/zm/15/name"] = @"peaks_portrait",
	[@"shield/outfits/support/zm/26/name"] = @"misty_portrait",
	[@"shield/outfits/support/zm/5/shown_2"] = @"richtofen_greatwar_portrait",
	[@"shield/outfits/support/zm/29/shown_2"] = @"richtofen_greatwar_portrait"
}

local function OutfitIcon( worn, character )
	if worn == nil or worn.outfit == nil or worn.outfit <= 0 or worn.character ~= character then
		return nil
	end
	local customization = CoD.PlayerRoleUtility.GetCachedHeroCustomization( Enum[@"emodes"][@"mode_zombies"], character )
	local picked = customization and customization.outfits and customization.outfits[worn.outfit + 1]
	return picked and OUTFIT_ICONS[picked.displayName]
end

local function WatchOutfits( list, controller, update )
	list:subscribeToGlobalModel( controller, "PerController", "scriptNotify", function ( model )
		if Value( model ) ~= @"shield_outfit" then
			return
		end
		local data = CoD.GetScriptNotifyData( model )
		if data and data[1] then
			list.outfits[data[1]] = { character = data[2], outfit = data[3] }
			update( data[1] )
		end
	end )
end

------------------------ the players

local function NewPlayer( list, client )
	local root = Engine[@"getmodelforclient"]( client )
	local scoreboard = root:create( "scoreboard" )
	local player = {
		client = client,
		xuid = root:create( "xuid" ),
		icon = root:create( "zombiePlayerIcon" ),
		name = scoreboard:create( "playerName" ),
		score = scoreboard:create( "score" ),
		character = scoreboard:create( "characterIndex" ),
		connected = false
	}

	local model = Engine[@"createmodel"]( Engine[@"getmodelforcontroller"]( list.controller ), "EnhPlayerList." .. client )
	player.model = model
	model:create( "clientNum" ):set( client )
	model:create( "playerScore" ):set( Number( player.score ) or 0 )
	model:create( "playerScoreShown" ):set( 0 )
	model:create( "zombiePlayerIcon" ):set( @"blacktransparent" )
	model:create( "zombieInventoryIcon" ):set( "blacktransparent" )
	return player
end

local function Connected( player )
	local xuid = Value( player.xuid )
	local name = Value( player.name )
	return xuid ~= nil and xuid ~= LuaDefine.INVALID_XUID_X64 and name ~= nil and name ~= ""
end

local function Portrait( list, player )
	local character = Number( player.character )
	local ok, outfit = pcall( OutfitIcon, list.outfits[player.client], character )
	if ok and outfit then
		return outfit
	end
	local icon = Value( player.icon )
	if icon ~= nil then
		return icon
	end
	if character == nil or character < 0 then
		return @"blacktransparent"
	end
	return GetPositionDraftIconByIndex( character )
end

------------------------ a player's entry

-- the game's entry (the mod's alternative HUD has its own class in its place)
local function NewListing( list, hud, player )
	local row = LUI.UIElement.new( 0, 0, 0, 196, 0, 0, 0, 88 )
	list:addElement( row )

	local listing = CoD.ZMScr_ListingSm.new( hud, list.controller, 0, 0, 0, 128, 0, 0, 0, 88 )
	listing:setModel( player.model, list.controller )
	row:addElement( listing )
	row.Listing = listing
	if list.style == 1 then
		listing.AllyBGMainBlur:setScale( 0, 0 )
		listing.AllyBGMain:setScale( 0, 0 )
	end
	hud:sendInitializationEvents( list.controller, listing )

	if player.client < GAME_CLIENTS then
		local state = Engine[@"createmodel"]( Engine[@"getglobalmodel"](), "PlayerList.client" .. player.client )
		CoD.HUDUtility.ZMScrSetupTrialsElementsForClient( listing.TrialsInfo, list.controller, state )

		local models = Engine[@"getmodelforcontroller"]( list.controller )
		local item = models["zmInventory.player" .. player.client .. "hasItem"]
		if item and CoD.ZombieUtility.InventoryIcon ~= nil then
			row:subscribeToModel( item, function ( model )
				player.model:create( "zombieInventoryIcon" ):set( Value( item ) == 1 and CoD.ZombieUtility.InventoryIcon or "blacktransparent" )
			end )
		end
	end
	return row
end

local function NewRow( list, hud, player )
	if list.hooks then
		player.row = list.hooks.New( list.scores, list.controller, player.model )
	else
		player.row = NewListing( list, hud, player )
	end

	if player.client < GAME_CLIENTS then
		local own = Engine[@"getclientnum"]( list.controller )
		player.points = list.score["ZMScrPlusPoints" .. DataSources.PlayerListZM.clientNumToArrayIndex( player.client, own )]
	else
		player.points = LUI.UIElement.new( 0, 0, 0, 128, 0, 0, 0, 99 )
		list:addElement( player.points )
		WatchPoints( player.points, player.client, list.controller, hud, true )
	end
end

------------------------ where they go

-- how the entries stack in each HUD: the left edge, the first one's middle, how far apart, the size, the room upwards
local function Stack( list )
	if list.style == 1 then
		local classic = Engine[@"getdvarint"]( "shield_enh_ClassicMode" ) == 1
		return { left = 36.8, middle = classic and 172 or 292, spacing = 64, scale = 0.8, room = classic and 376 or 480 }
	end
	return { left = 24, middle = 232, spacing = 84, scale = 1, room = 436 }
end

local function Layout( list )
	local shown = {}
	for client = 0, MAX_CLIENTS - 1 do
		local player = list.players[client]
		if player and player.connected then
			shown[#shown + 1] = player
		end
	end

	local count = #shown
	local columns = math.max( 1, math.ceil( count / MAX_ROWS ) )
	local rows = math.max( 1, math.ceil( count / columns ) )

	if list.hooks then
		for index = 1, count do
			local player = shown[index]
			local column = math.floor( ( index - 1 ) / rows )
			list.hooks.Place( player.row, player.points, column, ( index - 1 ) % rows )
		end
		return
	end

	local stack = Stack( list )
	local scale = math.min( count > 5 and 0.75 or count > 3 and 0.85 or 1, stack.room / ( rows * stack.spacing ) )
	local size = stack.scale * scale
	for index = 1, count do
		local player = shown[index]
		local column = math.floor( ( index - 1 ) / rows )
		local x = stack.left + ( column * 190 + 98 ) * size
		local y = stack.middle - ( ( index - 1 ) % rows ) * stack.spacing * scale
		Center( player.row, x, y, 196, 88, size )
		if player.points then
			Center( player.points, x + 72 * size, y + 1.5 * size, 128, 99, 0.75 * size )
		end
	end
end

------------------------ the list

-- the game's three entries: hidden for good, their clips can't show them again
local function HideGame( list )
	local ENTRIES = { "Listing2", "Listing3", "Listing4" }
	for index = 1, #ENTRIES do
		local entry = list.score[ENTRIES[index]]
		if entry then
			entry:completeAnimation()
			entry:setAlpha( 0 )
			entry.setAlpha = function () end
		end
	end
	if list.hooks and list.hooks.Hide then
		list.hooks.Hide( list.scores )
	end
end

local function Show( list, hud )
	local first = not list.on
	list.on = true
	if first then
		HideGame( list )
	end
	for client = 0, MAX_CLIENTS - 1 do
		local player = list.players[client]
		if player and player.connected and not player.row then
			NewRow( list, hud, player )
		end
	end
	Layout( list )
end

local function Update( list, hud, player )
	local connected = Connected( player )
	player.model:create( "zombiePlayerIcon" ):set( connected and Portrait( list, player ) or @"blacktransparent" )
	if connected == player.connected then
		return
	end
	player.connected = connected
	player.model:create( "playerScoreShown" ):set( connected and 1 or 0 )
	if player.points and player.client >= GAME_CLIENTS then
		player.points.pointsOff = not connected
	end
	if list.on or ( connected and player.client >= GAME_CLIENTS ) then
		Show( list, hud )
	end
end

-- a later player's own entry, which the engine has for clients 0 to 3 only
local function FillOwn( list, own )
	local root = Engine[@"getmodelforclient"]( own )
	local scoreboard = root:create( "scoreboard" )
	local score = scoreboard:create( "score" )
	local player = { client = own, icon = root:create( "zombiePlayerIcon" ), character = scoreboard:create( "characterIndex" ) }
	local model = Engine[@"createmodel"]( Engine[@"getmodelforcontroller"]( list.controller ), "PlayerList.0" )

	model:create( "clientNum" ):set( own )
	model:create( "playerScoreShown" ):set( 1 )
	list:subscribeToModel( score, function ()
		model:create( "playerScore" ):set( Number( score ) or 0 )
	end )
	local function Icon()
		model:create( "zombiePlayerIcon" ):set( Portrait( list, player ) )
	end
	list.OwnIcon = Icon
	list:subscribeToModel( player.icon, Icon )
	list:subscribeToModel( player.character, Icon )
end

------------------------ revive icons

--[[
	The engine's revive icons are for clients 0 to 3 (setupBleedOutWidget has a table of four a local client). From the
	fifth player on the same widget stands on the player's entity, as Blackout's revive prompt does (at the screen's edge
	out of view, smaller far away). Who is down comes from the server as "enh_down" each second (MorePlayersCore.gsc:
	player, 1 or 0, the time left and the whole time in ms), who revives them as "enh_reviving" (player, reviver + 1 or 0,
	the revive's time in ms, how much of it is done in thousandths): the reviver has the icon in the middle of the screen,
	as the engine's.
]]
local REVIVE_CLIENTS = 127
local REVIVE_LOST = 8000
local REVIVE_HEIGHT = 30
local REVIVE_SCALE = 0.45

local function NewRevive( menu, controller, client, model )
	local holder = LUI.UIElement.new( 0, 0, 0, 0, 0, 0, 0, 0 )
	holder.id = "EnhRevive" .. client
	holder:setModel( model, controller )
	holder:setEntityContainerClamp( true )
	holder:setEntityContainerScale( true )

	local widget = CoD.ZM_Revive.new( menu, controller, 0, 0, 0, CoD.ZM_Revive.__defaultWidth, 0, 0, 0, CoD.ZM_Revive.__defaultHeight )
	widget:setModel( model, controller )
	widget:setScale( REVIVE_SCALE, REVIVE_SCALE )
	holder:addElement( widget )
	holder.widget = widget
	menu:sendInitializationEvents( controller, widget )
	menu.fullscreenContainer:addElement( holder )
	return holder
end

CoD.EnhReviveIcons = function ( menu, controller )
	local container = menu.fullscreenContainer
	local root = DataSources.WorldSpaceIndicators.getModel( controller )
	if container == nil or root == nil or container.enhRevives or CoD.ZM_Revive == nil then
		return
	end

	container.enhRevives = {}
	for client = GAME_CLIENTS, REVIVE_CLIENTS - 1 do
		local model = root:create( "bleedOutModel" .. client )
		for _, name in ipairs( { "clockPercent", "bleedOutPercent", "stateFlags", "arrowAngle", "hide", "direction", "enhDown" } ) do
			model:create( name ):set( 0 )
		end
		model:create( "clamped" ):set( false )
		model:create( "playerName" ):set( "" )
		model:create( "prompt" ):set( @"zmui/revive" )

		local item = {}
		item.Place = function ( middle )
			if item.middle == middle then
				return
			end
			item.middle = middle
			if middle then
				item.holder:setEntityContainerStopUpdating( true )
				item.holder:setLeftRight( 0.5, 0.5, 0, 0 )
				item.holder:setTopBottom( 0.5, 0.5, 0, 0 )
				item.holder:setScale( 1, 1 )
			else
				item.holder:setLeftRight( 0, 0, 0, 0 )
				item.holder:setTopBottom( 0, 0, 0, 0 )
				item.holder:setEntityContainerStopUpdating( false )
				item.holder:setupEntityContainer( client, 0, 0, REVIVE_HEIGHT )
			end
		end
		item.Tick = function ()
			item.ticking = nil
			if item.reviver == nil then
				return
			end
			local passed = Engine[@"milliseconds"]() - item.start
			-- (its end lost: the reviver left)
			if passed > item.total * ( 1 - item.done ) + 1000 then
				item.reviver = nil
				item.Update()
				return
			end
			model:create( "clockPercent" ):set( math.min( 1, item.done + passed / item.total ) )
			item.ticking = true
			container:addElement( LUI.UITimer.newElementTimer( 50, true, item.Tick ) )
		end
		item.Reviving = function ( reviver, total, done )
			item.reviver = reviver > 0 and total > 0 and reviver - 1 or nil
			item.start = Engine[@"milliseconds"]()
			item.total = total
			item.done = done / 1000
			model:create( "clockPercent" ):set( item.reviver and item.done or 0 )
			item.Update()
			if item.reviver and not item.ticking then
				item.Tick()
			end
		end
		-- (no word for so long: its end was lost)
		item.Check = function ()
			item.checking = nil
			if Number( model:create( "enhDown" ) ) ~= 1 then
				return
			end
			if Engine[@"milliseconds"]() - item.heard >= REVIVE_LOST then
				model:create( "enhDown" ):set( 0 )
				return
			end
			item.checking = true
			container:addElement( LUI.UITimer.newElementTimer( REVIVE_LOST / 2, true, item.Check ) )
		end
		item.Down = function ( down, left, total )
			item.heard = Engine[@"milliseconds"]()
			model:create( "bleedOutPercent" ):set( total > 0 and math.max( 0, math.min( 1, left / total ) ) or 0 )
			model:create( "enhDown" ):set( down )
			if down == 1 and not item.checking then
				item.Check()
			end
		end
		item.Update = function ()
			local own = Engine[@"getclientnum"]( controller )
			local on = Number( model:create( "enhDown" ) ) == 1 and own ~= client
			if on and item.holder == nil then
				item.holder = NewRevive( menu, controller, client, model )
			end
			if item.holder == nil then
				return
			end
			if on ~= item.on then
				item.on = on
				if on then
					model:create( "playerName" ):set( Engine[@"getgamertagforclient"]( controller, client ) )
					item.holder:setupEntityContainer( client, 0, 0, REVIVE_HEIGHT )
				else
					item.reviver = nil
				end
				item.holder:setAlpha( on and 1 or 0 )
			end

			local middle = on and item.reviver ~= nil and item.reviver == own
			item.Place( middle )
			local clamped = Value( model:create( "clamped" ) )
			model:create( "arrowAngle" ):set( Number( model:create( "direction" ) ) or 0 )
			-- (bleeding out, being revived, at the screen's edge)
			local flags = 0
			if on then
				flags = 1 + ( item.reviver and 2 or 0 ) + ( not middle and ( clamped == true or clamped == 1 ) and 4 or 0 )
			end
			model:create( "stateFlags" ):set( flags )
		end
		container.enhRevives[client] = item
		container:subscribeToModel( model:create( "enhDown" ), item.Update, false )
		container:subscribeToModel( model:create( "clamped" ), item.Update, false )
		container:subscribeToModel( model:create( "direction" ), item.Update, false )
	end

	container:subscribeToGlobalModel( controller, "PerController", "scriptNotify", function ( model )
		local event = Value( model )
		if event ~= @"enh_reviving" and event ~= @"enh_down" then
			return
		end
		local data = CoD.GetScriptNotifyData( model )
		local item = data and container.enhRevives[data[1]]
		if item then
			local tell = event == @"enh_down" and item.Down or item.Reviving
			tell( data[2] or 0, data[3] or 0, data[4] or 0 )
		end
	end )
end

------------------------

CoD.ApplyMorePlayersHud = function ( hud, controller )
	local SafeArea = hud.SafeAreaContainer
	local score = SafeArea and SafeArea.ScorePC
	if score == nil or score.Listing2 == nil or SafeArea.EnhPlayers or IsRush( controller ) then
		return
	end

	-- (the game's own score container's place)
	local list = LUI.UIElement.new( 0, 0, 8, 209, 1, 1, -446, -146 )
	list.id = "EnhPlayers"
	SafeArea:addElement( list )
	SafeArea.EnhPlayers = list
	list.controller = controller
	list.score = score
	list.style = CoD.EnhHudStyle()
	-- (a style of the alternative HUD with its own scores: BO3Hud.Lua, T6Hud.Lua, IW7Hud.Lua)
	local styled = list.style >= 2 and SafeArea.EnhStyleHud or nil
	list.scores = styled and styled.Scores
	list.hooks = list.scores and styled.ScoreHooks
	list.players = {}
	list.outfits = {}
	if list.style >= 2 and list.hooks == nil then
		return
	end

	local own = Engine[@"getclientnum"]( controller )
	-- the engine clears the last match's players up to this match's limit only
	for client = 0, math.min( MAX_CLIENTS, Dvar[@"com_maxclients"]:get() ) - 1 do
		if client ~= own then
			local player = NewPlayer( list, client )
			list.players[client] = player

			local function Changed()
				Update( list, hud, player )
			end
			list:subscribeToModel( player.xuid, Changed, false )
			list:subscribeToModel( player.name, Changed, false )
			list:subscribeToModel( player.character, Changed, false )
			list:subscribeToModel( player.icon, Changed, false )
			list:subscribeToModel( player.score, function ()
				player.model:create( "playerScore" ):set( Number( player.score ) or 0 )
			end, false )
		end
	end

	local visible = nil
	local function UpdateVisibility()
		local now = CoD.EnhHudVisible( controller )
		if now == visible then
			return
		end
		visible = now
		list:completeAnimation()
		list:beginAnimation( 150 )
		list:setAlpha( now and 1 or 0 )
	end
	list:setAlpha( 0 )
	CoD.EnhWatchHudVisible( list, controller, UpdateVisibility )
	UpdateVisibility()

	WatchOutfits( list, controller, function ( client )
		if list.players[client] then
			Update( list, hud, list.players[client] )
		elseif client == own and list.OwnIcon then
			list.OwnIcon()
		end
	end )

	if own ~= nil and own >= GAME_CLIENTS then
		FillOwn( list, own )
	end
	for client = 0, MAX_CLIENTS - 1 do
		if list.players[client] then
			Update( list, hud, list.players[client] )
		end
	end
	if own ~= nil and own >= GAME_CLIENTS and not list.on then
		Show( list, hud )
	end
end
