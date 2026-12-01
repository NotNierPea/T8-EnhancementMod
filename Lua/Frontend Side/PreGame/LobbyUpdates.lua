--[[
      .\hksc.exe '.\Lua\Frontend Side\PreGame\LobbyUpdates.lua' -o 'c:\Program Files (x86)\Call of Duty Black Ops 4\project-bo4\mods\EnhancementModT8\Lua\Frontend\LobbyUpdates.luac'
]]

------------------------

if not CoD.isFrontend then
	return
end

CoD.InitEnhLuaFile()

------------------------

--[[
	The zombies lobby with more than four players. Every change of any player (joining, rank, character, pose...) makes the
	game rebuild all of it, several times over: each widget that shows the characters calls UpdatePositionDraftModels, which
	goes through every controller and all the zombies characters (over a hundred with the custom ones) and makes the column
	list again, and each of seven models has the whole party list made again (OnSubscriptionNotified). More players: more
	changes, each costing more. Here both run at most every LEAST ms: at once when it's been that long, else once more at
	its end, so the last change is always shown.

	"set enh_lobby_profile 1" prints every 2 seconds what ran, how often and how long.
]]

local LEAST = 250

local Profile = CoD.EnhLobbyProfile or { names = {}, calls = {}, times = {}, skipped = {} }
CoD.EnhLobbyProfile = Profile

local function Now()
	return Engine[@"milliseconds"]()
end

local function Note( name, time, skipped )
	if Profile.calls[name] == nil then
		Profile.calls[name] = 0
		Profile.times[name] = 0
		Profile.skipped[name] = 0
		table.insert( Profile.names, name )
	end
	if skipped then
		Profile.skipped[name] = Profile.skipped[name] + 1
	else
		Profile.calls[name] = Profile.calls[name] + 1
		Profile.times[name] = Profile.times[name] + time
	end
end

local function Timed( name, run )
	return function ( ... )
		local start = Now()
		local a, b, c = run( ... )
		Note( name, Now() - start )
		return a, b, c
	end
end

-- at most every LEAST ms, the last call not lost
local function Throttled( name, run )
	local last = -LEAST
	local waiting = nil
	local asked = 0
	local function Run( argument )
		last = Now()
		waiting = nil
		local result = run( argument )
		Note( name, Now() - last )
		return result
	end
	return function ( argument )
		local now = Now()
		if now - last >= LEAST then
			return Run( argument )
		end
		Note( name, 0, true )
		local fresh = waiting == nil or now - asked > 4 * LEAST
		waiting = { argument }
		local root = LUI.roots and LUI.roots.UIRootFull
		if fresh and root then
			asked = now
			root:addElement( LUI.UITimer.newElementTimer( LEAST - ( now - last ), true, function ()
				if waiting then
					Run( waiting[1] )
				end
			end ) )
		elseif fresh then
			return Run( argument )
		end
	end
end

local function InZombies()
	return Engine[@"currentsessionmode"]() == Enum[@"emodes"][@"mode_zombies"]
end

------------------------ the characters

local function WrapDraftModels()
	local utility = CoD.PlayerRoleUtility
	if not utility or not utility.UpdatePositionDraftModels or utility.UpdatePositionDraftModels == utility.enhDraftModels then
		return
	end
	local game = utility.UpdatePositionDraftModels
	local throttled = Throttled( "draft models", game )
	utility.UpdatePositionDraftModels = function ( controller, ... )
		if InZombies() then
			return throttled( controller )
		end
		return game( controller, ... )
	end
	utility.enhDraftModels = utility.UpdatePositionDraftModels
end

------------------------ the party list

local function Resubscribe( list, lobbyRoot )
	local element = list._subscriptionElement
	local notified = list.OnSubscriptionNotified
	if not element or not notified or element.enhResubscribed then
		return
	end
	element.enhResubscribed = true
	element:unsubscribeFromAllModels()

	local throttled = Throttled( "party list", notified )
	local function Notified( model )
		-- (what the game leaves out)
		if model == lobbyRoot.privateClient.update and ( lobbyRoot.lobbyMode:get() ~= Enum[@"lobbymode"][@"lobby_mode_custom"] or InZombies() ) then
			return
		end
		if InZombies() then
			throttled( nil )
		else
			notified( model )
		end
	end

	local global = Engine[@"getglobalmodel"]()
	local MODELS = {
		lobbyRoot.privateClient.update,
		lobbyRoot.privateClient.count,
		lobbyRoot.gameClient.update,
		lobbyRoot.lobbyNav,
		lobbyRoot.publicLobby.stage,
		global:create( "LobbyClientPose" ),
		global.PartyPrivacy.privacy
	}
	for index = 1, #MODELS do
		element:subscribeToModel( MODELS[index], Notified, false )
	end

	local function RankMode()
		CoD.RankUtility.UpdateRankModeModel( lobbyRoot.lobbyMode:get(), lobbyRoot.lobbyMainMode:get() )
	end
	element:subscribeToModel( lobbyRoot.lobbyMode, RankMode, false )
	element:subscribeToModel( lobbyRoot.lobbyMainMode, RankMode )
end

local function WrapPartyList()
	local utility = CoD.DirectorUtility
	if not utility or not utility.InitLobbyListsOnce or utility.InitLobbyListsOnce == utility.enhInitLobbyLists then
		return
	end
	local game = utility.InitLobbyListsOnce
	utility.InitLobbyListsOnce = function ( lobbyRoot, ... )
		local result = game( lobbyRoot, ... )
		local ok, err = pcall( Resubscribe, DataSources.DirectorPartyList, lobbyRoot )
		if not ok then
			CoD.EnhModPrintInfo( "lobby list not slowed: " .. tostring( err ) )
		end
		return result
	end
	utility.enhInitLobbyLists = utility.InitLobbyListsOnce
end

------------------------ what it costs

local function WrapCosts()
	if Profile.wrapped then
		return
	end
	Profile.wrapped = true

	if CoD.LobbyUtility and CoD.LobbyUtility.GetClientList then
		CoD.LobbyUtility.GetClientList = Timed( "client list", CoD.LobbyUtility.GetClientList )
	end
	if CoD.DirectorUtility and CoD.DirectorUtility.UpdateLobbyClientInfo then
		CoD.DirectorUtility.UpdateLobbyClientInfo = Timed( "client info", CoD.DirectorUtility.UpdateLobbyClientInfo )
	end
	if DataSourceHelperRecreate then
		local recreate = DataSourceHelperRecreate
		DataSourceHelperRecreate = function ( controller, name, ... )
			local start = Now()
			recreate( controller, name, ... )
			Note( "recreate " .. tostring( name ), Now() - start )
		end
	end
	if CoD.Menu and CoD.Menu.UpdatePendingElements then
		CoD.Menu.UpdatePendingElements = Timed( "element states", CoD.Menu.UpdatePendingElements )
	end
end

local function Report()
	local parts = {}
	for index = 1, #Profile.names do
		local name = Profile.names[index]
		local calls, skipped = Profile.calls[name], Profile.skipped[name]
		if calls > 0 or skipped > 0 then
			table.insert( parts, name .. " x" .. calls .. " " .. Profile.times[name] .. " ms" .. ( skipped > 0 and ( " (" .. skipped .. " put together)" ) or "" ) )
		end
		Profile.calls[name] = 0
		Profile.times[name] = 0
		Profile.skipped[name] = 0
	end
	return table.concat( parts, ", " )
end

local function StartReports()
	local root = LUI.roots and LUI.roots.UIRootFull
	if not root or Profile.timer then
		return
	end
	local last = Now()
	local before = last
	local updates, longest = 0, 0
	Profile.timer = LUI.UITimer.newElementTimer( 10, false, function ()
		local now = Now()
		updates = updates + 1
		longest = math.max( longest, now - before )
		before = now
		if now - last < 2000 then
			return
		end
		local text = Report()
		if Engine[@"getdvarint"]( "enh_lobby_profile" ) == 1 then
			Engine[@"printinfo"]( 0, "^3[enh lobby] " .. updates .. " updates in " .. ( now - last ) .. " ms, longest gap " .. longest .. " ms: " .. text .. "\n" )
		end
		last = now
		updates = 0
		longest = 0
	end )
	root:addElement( Profile.timer )
end

------------------------

local ok, err = pcall( function ()
	WrapCosts()
	WrapDraftModels()
	WrapPartyList()
	StartReports()
end )
if not ok then
	CoD.EnhModPrintInfo( "lobby updates: " .. tostring( err ) )
end
