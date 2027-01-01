--[[
      .\hksc.exe '.\Lua\Frontend Side\Other\Attachments.lua' -o 'c:\Program Files (x86)\Call of Duty Black Ops 4\project-bo4\mods\EnhancementModT8\Lua\Frontend\Attachments.luac'
]]

------------------------

if not CoD.isFrontend then
	return
end

CoD.InitEnhLuaFile()

------------------------

local JSON_PATH = "project-bo4/saved/server/EnhArmoryAttachments.json"

CoD.EnhMaxArmorySlots = CoD.EnhMaxArmorySlots or 20
CoD.EnhEngineWeaponSlots = CoD.EnhEngineWeaponSlots or 8
CoD.EnhPreviewWeaponSlots = 5
CoD.EnhArmoryCache = CoD.EnhArmoryCache or {}

-- All 46 BO4 Zombies Armory weapon refs (from zm_gunlevels.csv)
local ALL_ZM_WEAPONS = {
	"ar_accurate_t8",
	"ar_an94_t8",
	"ar_damage_t8",
	"ar_doublebarrel_t8",
	"ar_fastfire_t8",
	"ar_galil_t8",
	"ar_modular_t8",
	"ar_peacekeeper_t8",
	"ar_standard_t8",
	"ar_stealth_t8",
	"tr_damageburst_t8",
	"tr_flechette_t8",
	"tr_longburst_t8",
	"tr_midburst_t8",
	"tr_powersemi_t8",
	"sniper_damagesemi_t8",
	"sniper_fastrechamber_t8",
	"sniper_locus_t8",
	"sniper_mini14_t8",
	"sniper_powerbolt_t8",
	"sniper_powersemi_t8",
	"sniper_quickscope_t8",
	"lmg_heavy_t8",
	"lmg_spray_t8",
	"lmg_standard_t8",
	"lmg_stealth_t8",
	"smg_accurate_t8",
	"smg_capacity_t8",
	"smg_fastburst_t8",
	"smg_fastfire_t8",
	"smg_folding_t8",
	"smg_handling_t8",
	"smg_minigun_t8",
	"smg_standard_t8",
	"smg_vmp_t8",
	"shotgun_fullauto_t8",
	"shotgun_precision_t8",
	"shotgun_pump_t8",
	"shotgun_semiauto_t8",
	"pistol_burst_t8",
	"pistol_fullauto_t8",
	"pistol_revolver_t8",
	"pistol_standard_t8",
	"launcher_standard_t8",
	"special_ballisticknife_t8_dw",
	"special_crossbow_t8"
}

-- Attachments that can be emulated in GSC if a weapon exceeds the 8-slot engine WeaponInfo limit.
-- Higher priority number = pushed to overflow first so preview & engine slots stay aligned with GSC.
local OVERFLOW_PRIORITY = {
	stalker = 5,
	stalker2 = 5,
	fmj = 4,
	fmj2 = 4,
	damage = 3,
	damage2 = 3,
	extbarrel = 2,
	extbarrel2 = 2,
	supply = 1
}

-- Reverse map from BO4 weapon xhash -> clean ASCII ref string
local WEAPON_HASH_TO_REF = {}
for _, wref in ipairs( ALL_ZM_WEAPONS ) do
	local h1 = Engine[@"converttoxhash"]( wref )
	if h1 then
		WEAPON_HASH_TO_REF[h1] = wref
	end
	local h2 = Engine[@"converttoxhash"]( "#" .. wref )
	if h2 then
		WEAPON_HASH_TO_REF[h2] = wref
	end
end

-- Preload saved weapon attachment strings asynchronously at frontend startup
if not CoD.EnhArmoryPreloaded then
	CoD.EnhArmoryPreloaded = true
	local ctrl = Engine[@"getprimarycontroller"]()
	for _, wref in ipairs( ALL_ZM_WEAPONS ) do
		Engine[@"exec"]( ctrl, ( 'readjson shield_enh_att_%s "" #%s string "" false %s' ):format( wref, wref, JSON_PATH ) )
	end
end

local function IsAttachmentLimitRemoved()
	return Engine[@"getdvarint"]( "shield_enh_AttachmentsLimit" ) == 1
end

local function GetWeaponRef( weaponItemIndex, sessionMode )
	if not weaponItemIndex then
		return nil
	end

	local offsetArmory = Enum[@"statindexoffset"][@"hash_6569E84652131CD7"]
	local okHash, weaponHash = pcall( Engine[@"hash_7B98952F69D937F9"], weaponItemIndex, offsetArmory, sessionMode )
	if okHash and weaponHash then
		local mapped = WEAPON_HASH_TO_REF[weaponHash]
		if mapped then
			return mapped
		end
		if type( weaponHash ) == "string" and weaponHash ~= "" then
			local cleaned = string.gsub( weaponHash, "^#", "" )
			if cleaned ~= "" and cleaned ~= "none" and cleaned ~= "weapon_null" then
				return cleaned
			end
		end
	end

	-- Fallback: try Engine[@"getitemref"] with standard weapon offset and armory offset
	local offsets = {
		Enum[@"statindexoffset"][@"hash_13057ABF96AF8289"],
		offsetArmory
	}
	for _, off in ipairs( offsets ) do
		if off then
			local ok, ref = pcall( Engine[@"getitemref"], weaponItemIndex, off, sessionMode )
			if not ok or not ref or ref == "" then
				ok, ref = pcall( Engine[@"getitemref"], weaponItemIndex, off )
			end
			if ok and ref then
				if WEAPON_HASH_TO_REF[ref] then
					return WEAPON_HASH_TO_REF[ref]
				end
				if type( ref ) == "string" and ref ~= "" then
					local cleaned = string.gsub( ref, "^#", "" )
					if cleaned ~= "" and cleaned ~= "none" and cleaned ~= "weapon_null" then
						return cleaned
					end
				end
			end
		end
	end

	if CoD.EnhModPrintInfo then
		CoD.EnhModPrintInfo( "GetWeaponRef failed for idx=" .. tostring( weaponItemIndex ) .. " hash=" .. tostring( weaponHash ) .. " type=" .. type( weaponHash ), "Attachments" )
	end
	return nil
end

local function GetSavedAttachmentCsv( weaponRef )
	if not weaponRef then
		return nil
	end
	local cached = CoD.EnhArmoryCache[weaponRef]
	if type( cached ) == "string" and cached ~= "" then
		return cached
	end
	local dvarVal = Engine[@"getdvarstring"]( "shield_enh_att_" .. weaponRef )
	if type( dvarVal ) == "string" and dvarVal ~= "" then
		CoD.EnhArmoryCache[weaponRef] = dvarVal
		return dvarVal
	end
	return nil
end

local function EnsureArmorySlots( menu )
	if not menu or not menu._armoryAttachmentTable then
		return
	end
	local tbl = menu._armoryAttachmentTable
	while #tbl < CoD.EnhMaxArmorySlots do
		table.insert( tbl, {
			itemIndex = CoD.CACUtility.EmptyItemIndex,
			isOptic = false,
			isUberAttachment = false
		} )
	end
end

local function SaveArmoryAttachments( menu, controller )
	if not IsAttachmentLimitRemoved() then
		return
	end
	if not menu or not menu._armoryAttachmentTable or not menu._weaponItemIndex then
		return
	end
	local sessionMode = CoD.BaseUtility.GetMenuSessionMode( menu )
	local weaponRef = GetWeaponRef( menu._weaponItemIndex, sessionMode )
	if not weaponRef then
		return
	end

	local opticRefs = {}
	local otherRefs = {}
	local seen = {}

	for _, slot in ipairs( menu._armoryAttachmentTable ) do
		if slot.itemIndex and slot.itemIndex > CoD.CACUtility.EmptyItemIndex then
			local attRef = Engine[@"getattachmentref"]( menu._weaponItemIndex, slot.itemIndex, sessionMode )
			if type( attRef ) == "string" and attRef ~= "" and attRef ~= "none" and attRef ~= "null" and not seen[attRef] then
				seen[attRef] = true
				if slot.isOptic then
					table.insert( opticRefs, attRef )
				else
					table.insert( otherRefs, attRef )
				end
			end
		end
	end

	local allRefs = {}
	for _, r in ipairs( opticRefs ) do
		table.insert( allRefs, r )
	end
	for _, r in ipairs( otherRefs ) do
		table.insert( allRefs, r )
	end

	local csv = ( #allRefs > 0 ) and table.concat( allRefs, "," ) or "empty"
	CoD.EnhArmoryCache[weaponRef] = csv
	Engine[@"setdvar"]( "shield_enh_att_" .. weaponRef, csv )

	local ctrl = controller or Engine[@"getprimarycontroller"]()
	Engine[@"exec"]( ctrl, 'writejson "" $.type array string ' .. JSON_PATH )
	Engine[@"exec"]( ctrl, ( 'writejson "" #%s %s string %s' ):format( weaponRef, csv, JSON_PATH ) )
	if CoD.EnhModPrintInfo then
		CoD.EnhModPrintInfo( "Saved " .. weaponRef .. " (" .. tostring( #allRefs ) .. "): " .. csv, "Attachments" )
	end
end

-- External weak-keyed table to track restored _armoryAttachmentTable instances without mutating them
local RESTORED_TABLES = setmetatable( {}, { __mode = "k" } )

local function IsMenuWithAttachmentTable( obj )
	local t = type( obj )
	if t ~= "table" and t ~= "userdata" then
		return false
	end
	local ok, tbl = pcall( function ()
		return obj._armoryAttachmentTable
	end )
	return ok and type( tbl ) == "table"
end

local function RestoreArmoryAttachments( menu, weaponItemIndex, sessionMode, sourceTag )
	if not IsAttachmentLimitRemoved() then
		return false
	end
	if not menu or not IsMenuWithAttachmentTable( menu ) or not weaponItemIndex then
		return false
	end

	local tbl = menu._armoryAttachmentTable
	if RESTORED_TABLES[tbl] then
		return false
	end
	RESTORED_TABLES[tbl] = true

	EnsureArmorySlots( menu )

	local weaponRef = GetWeaponRef( weaponItemIndex, sessionMode )
	if not weaponRef then
		return false
	end

	local csv = GetSavedAttachmentCsv( weaponRef )
	if not csv or csv == "" then
		return false
	end

	local refToIndex = {}
	for idx = 1, 63 do
		local attRef = Engine[@"getattachmentref"]( weaponItemIndex, idx, sessionMode )
		if type( attRef ) == "string" and attRef ~= "" and attRef ~= "none" and attRef ~= "null" and not refToIndex[attRef] then
			refToIndex[attRef] = idx
		end
	end

	for i = 1, #tbl do
		local slot = tbl[i]
		if type( slot ) == "table" then
			slot.itemIndex = CoD.CACUtility.EmptyItemIndex
			slot.isUberAttachment = false
		end
	end

	if csv == "empty" then
		if CoD.EnhModPrintInfo then
			CoD.EnhModPrintInfo( "Restored " .. weaponRef .. " (0/" .. tostring( #tbl ) .. ") via " .. tostring( sourceTag ) .. ": empty", "Attachments" )
		end
		return true
	end

	local restored = 0
	for attRef in string.gmatch( csv, "([^,]+)" ) do
		local attIdx = refToIndex[attRef]
		if attIdx and attIdx > CoD.CACUtility.EmptyItemIndex then
			local isOptic = ( CoD.CACUtility.IsAttachmentOptic( weaponItemIndex, attIdx, sessionMode ) == true )
			local isUber = ( attRef == "uber" or attRef == "dw" )
			for i = 1, #tbl do
				local slot = tbl[i]
				if type( slot ) == "table" and slot.itemIndex == CoD.CACUtility.EmptyItemIndex and ( slot.isOptic == true ) == isOptic then
					tbl[i] = {
						itemIndex = attIdx,
						isOptic = isOptic,
						isUberAttachment = isUber
					}
					restored = restored + 1
					break
				end
			end
		end
	end
	if CoD.EnhModPrintInfo then
		CoD.EnhModPrintInfo( "Restored " .. weaponRef .. " (" .. tostring( restored ) .. "/" .. tostring( #tbl ) .. ") via " .. tostring( sourceTag ) .. ": " .. csv, "Attachments" )
	end
	return restored > 0
end

-- Build up to CoD.EnhPreviewWeaponSlots (5) attachment refs for frontend clip calculation / preview,
-- prioritizing clip/mag attachments first so MAGS and ROUNDS/MAG stay accurate without overflowing
-- the frontend weapon buffer.
local CLIP_PREVIEW_PRIORITY = {
	extclip = 1,
	extclip2 = 2,
	mixclip = 3,
	supply = 4
}

local function SelectPreviewAttachments( allRefs )
	local limit = CoD.EnhPreviewWeaponSlots or 5
	if #allRefs <= limit then
		return allRefs
	end

	local clipRefs = {}
	local otherRefs = {}
	for _, ref in ipairs( allRefs ) do
		if CLIP_PREVIEW_PRIORITY[ref] then
			table.insert( clipRefs, ref )
		elseif ref ~= "uber" and ref ~= "dw" then
			table.insert( otherRefs, ref )
		end
	end

	table.sort( clipRefs, function ( a, b )
		return ( CLIP_PREVIEW_PRIORITY[a] or 99 ) < ( CLIP_PREVIEW_PRIORITY[b] or 99 )
	end )

	local preview = {}
	for _, ref in ipairs( clipRefs ) do
		if #preview < limit then
			table.insert( preview, ref )
		end
	end
	for _, ref in ipairs( otherRefs ) do
		if #preview < limit then
			table.insert( preview, ref )
		end
	end
	return preview
end

------------------------

-- "or" guards prevent infinite recursion if this file is ever reloaded
CoD.ZMLoadoutUtility.UpdateEquippedWeaponAttachmentAttributesOriginal = CoD.ZMLoadoutUtility.UpdateEquippedWeaponAttachmentAttributesOriginal or CoD.ZMLoadoutUtility.UpdateEquippedWeaponAttachmentAttributes

CoD.ZMLoadoutUtility.UpdateEquippedWeaponAttachmentAttributes = function ( f35_arg0, f35_arg1, f35_arg2 )
	if not IsAttachmentLimitRemoved() then
		return CoD.ZMLoadoutUtility.UpdateEquippedWeaponAttachmentAttributesOriginal( f35_arg0, f35_arg1, f35_arg2 )
	end

	local didRestore = RestoreArmoryAttachments( f35_arg0, f35_arg1, f35_arg2, "UpdateAttributes" )

	local refColumn = Enum[@"weaponattributescolumn"][@"weaponattributes_reference"]
	local weaponNameColumn = Enum[@"weaponattributescolumn"][@"weaponattributes_weapon_name"]
	local damageColumn = Enum[@"weaponattributescolumn"][@"weaponattributes_damage"]
	local rangeColumn = Enum[@"weaponattributescolumn"][@"weaponattributes_range"]
	local fireRateColumn = Enum[@"weaponattributescolumn"][@"weaponattributes_fire_rate"]
	local accuracyColumn = Enum[@"weaponattributescolumn"][@"weaponattributes_accuracy"]
	local weaponName = Engine[@"hash_7B98952F69D937F9"]( f35_arg1, Enum[@"statindexoffset"][@"hash_6569E84652131CD7"], f35_arg2 )

	local attributes = {
		damage = 0,
		range = 0,
		fireRate = 0,
		accuracy = 0,
		magCount = 0,
		magSize = 0
	}
	local allRefs = {}
	local seen = {}

	local lookup = function ( column, attachmentRef )
		return tonumber( Engine[@"tablelookup"]( CoD.weaponAttributes, column, refColumn, attachmentRef, weaponNameColumn, weaponName ) ) or 0
	end

	if f35_arg0 and f35_arg0._armoryAttachmentTable then
		for _, slot in ipairs( f35_arg0._armoryAttachmentTable ) do
			if slot.itemIndex and slot.itemIndex > CoD.CACUtility.EmptyItemIndex then
				local attachmentRef = Engine[@"getattachmentref"]( f35_arg1, slot.itemIndex, f35_arg2 )
				if type( attachmentRef ) == "string" and attachmentRef ~= "" and not seen[attachmentRef] then
					seen[attachmentRef] = true
					table.insert( allRefs, attachmentRef )
					attributes.damage = attributes.damage + lookup( damageColumn, attachmentRef )
					attributes.range = attributes.range + lookup( rangeColumn, attachmentRef )
					attributes.fireRate = attributes.fireRate + lookup( fireRateColumn, attachmentRef )
					attributes.accuracy = attributes.accuracy + lookup( accuracyColumn, attachmentRef )
				end
			end
		end
	end

	-- Cap refs passed to clip calculation / preview at CoD.EnhPreviewWeaponSlots (5) to prevent frontend crashes
	local previewRefs = SelectPreviewAttachments( allRefs )
	attributes.magCount, attributes.magSize = CoD.WeaponAttachmentsUtility.GetClipCountAndSizeForWeapon( weaponName, previewRefs )
	return previewRefs, attributes
end

CoD.ZMLoadoutUtility.EquipArmoryAttachmentOriginal = CoD.ZMLoadoutUtility.EquipArmoryAttachmentOriginal or CoD.ZMLoadoutUtility.EquipArmoryAttachment

CoD.ZMLoadoutUtility.EquipArmoryAttachment = function ( f11_arg0, f11_arg1, f11_arg2, f11_arg3 )
	if not IsAttachmentLimitRemoved() and CoD.ZMLoadoutUtility.EquipArmoryAttachmentOriginal then
		return CoD.ZMLoadoutUtility.EquipArmoryAttachmentOriginal( f11_arg0, f11_arg1, f11_arg2, f11_arg3 )
	end

	local f11_local0 = CoD.BaseUtility.GetMenuSessionMode( f11_arg0 )
	RestoreArmoryAttachments( f11_arg0, f11_arg0._weaponItemIndex, f11_local0, "EquipArmory" )
	EnsureArmorySlots( f11_arg0 )

	local f11_local1 = ( CoD.CACUtility.IsAttachmentOptic( f11_arg0._weaponItemIndex, f11_arg2, f11_local0 ) == true )
	f11_arg0._isEditing = true
	for f11_local2 = 1, #f11_arg0._armoryAttachmentTable, 1 do
		if f11_arg0._armoryAttachmentTable[f11_local2].itemIndex == CoD.CACUtility.EmptyItemIndex and ( f11_arg0._armoryAttachmentTable[f11_local2].isOptic == true ) == f11_local1 then
			local f11_local5 = CoD.ZMLoadoutUtility.GetMutuallyExclusiveArmoryAttachments( f11_arg1, f11_arg0._weaponItemIndex, f11_arg2, f11_local0, true )
			for f11_local6 = 1, #f11_local5, 1 do
				local f11_local9 = f11_local5[f11_local6].attachmentIndex
				if CoD.CACUtility.EmptyItemIndex < f11_local9 then
					CoD.ZMLoadoutUtility.RemoveArmoryAttachment( f11_arg1, f11_arg0, f11_local9 )
				end
			end
			f11_arg0._armoryAttachmentTable[f11_local2] = {
				itemIndex = f11_arg2,
				isOptic = f11_local1,
				isUberAttachment = f11_arg3
			}
			SaveArmoryAttachments( f11_arg0, f11_arg1 )
			return true
		end
	end
	return false
end

if CoD.ZMLoadoutUtility.RemoveArmoryAttachment then
	CoD.ZMLoadoutUtility.RemoveArmoryAttachmentOriginal = CoD.ZMLoadoutUtility.RemoveArmoryAttachmentOriginal or CoD.ZMLoadoutUtility.RemoveArmoryAttachment
	CoD.ZMLoadoutUtility.RemoveArmoryAttachment = function ( controller, menu, attachmentIndex )
		local r1, r2, r3 = CoD.ZMLoadoutUtility.RemoveArmoryAttachmentOriginal( controller, menu, attachmentIndex )
		if IsAttachmentLimitRemoved() then
			SaveArmoryAttachments( menu, controller )
		end
		return r1, r2, r3
	end
end

-- Targeted pre+post hooks on the 7 Armory read/setup functions in CoD.ZMLoadoutUtility.
-- Note: BO4 LUI menus are Havok userdata (not Lua tables), so we check via IsMenuWithAttachmentTable.
local function TryRestoreFromArgs( sourceTag, a1, a2, a3, a4, a5, a6 )
	if not IsAttachmentLimitRemoved() then
		return
	end
	local args = { a1, a2, a3, a4, a5, a6 }
	for i = 1, 6 do
		local arg = args[i]
		if IsMenuWithAttachmentTable( arg ) then
			local okIdx, weaponIdx = pcall( function ()
				return arg._weaponItemIndex
			end )
			if okIdx and weaponIdx and not RESTORED_TABLES[arg._armoryAttachmentTable] then
				RestoreArmoryAttachments( arg, weaponIdx, CoD.BaseUtility.GetMenuSessionMode( arg ), sourceTag )
				return
			end
		end
	end
end

local function TableHasAttachmentIndex( tbl, attIdx )
	if type( tbl ) ~= "table" or type( attIdx ) ~= "number" or attIdx <= CoD.CACUtility.EmptyItemIndex then
		return false
	end
	for i = 1, #tbl do
		local slot = tbl[i]
		if type( slot ) == "table" and slot.itemIndex == attIdx then
			return true
		end
	end
	return false
end

if not CoD.EnhArmoryTargetedHooksInstalled and CoD.ZMLoadoutUtility then
	CoD.EnhArmoryTargetedHooksInstalled = true
	local TARGET_FUNCS = {
		"GetEquippedArmoryAttachments",
		"GetArmoryWeaponAttachmentList",
		"AddArmoryAttachmentModelsAndProperties",
		"IsArmoryAttachmentEquipped",
		"IsArmoryElementAttachmentEquipped",
		"CanEquipArmoryAttachment",
		"GetArmoryAttachmentStringForWeaponIndex"
	}

	for _, keyName in ipairs( TARGET_FUNCS ) do
		if type( CoD.ZMLoadoutUtility[keyName] ) == "function" then
			local origKey = keyName .. "Original"
			CoD.ZMLoadoutUtility[origKey] = CoD.ZMLoadoutUtility[origKey] or CoD.ZMLoadoutUtility[keyName]
			local origFn = CoD.ZMLoadoutUtility[origKey]
			local fnName = keyName

			CoD.ZMLoadoutUtility[fnName] = function ( a1, a2, a3, a4, a5, a6 )
				TryRestoreFromArgs( "Pre:" .. fnName, a1, a2, a3, a4, a5, a6 )
				local r1, r2, r3, r4 = origFn( a1, a2, a3, a4, a5, a6 )
				TryRestoreFromArgs( "Post:" .. fnName, a1, a2, a3, a4, a5, a6 )

				if fnName == "IsArmoryAttachmentEquipped" and IsAttachmentLimitRemoved() and not r1 then
					if IsMenuWithAttachmentTable( a1 ) and type( a2 ) == "number" then
						if TableHasAttachmentIndex( a1._armoryAttachmentTable, a2 ) then
							return true, r2, r3, r4
						end
					elseif IsMenuWithAttachmentTable( a2 ) and type( a1 ) == "number" then
						if TableHasAttachmentIndex( a2._armoryAttachmentTable, a1 ) then
							return true, r2, r3, r4
						end
					end
				end

				return r1, r2, r3, r4
			end
		end
	end
end
