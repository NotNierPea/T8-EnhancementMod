--[[
      .\hksc.exe '.\Scripts\DirectedMode.Lua' -o 'c:\Program Files (x86)\Call of Duty Black Ops 4\project-bo4\mods\EnhancementModT8\Lua\DirectedMode.luac'
]]

------------------------

if CoD.isFrontend or CoD.isMultiplayer or CoD.isWarzone then
	return
end

CoD.InitEnhLuaFile()

------------------------

-- bo7 directed mode hud
local BO7_FONT = "enh_bo7_hyperspace_bold"
local BO7_FONT_BLACK = "enh_bo7_hyperspace_heavy"

-- splash types
local BO7_SPLASH = {
      start = { label = "NEW OBJECTIVE", icon = @"enh_bo7dm_icon_objective", frame = @"enh_bo7dm_quest_frame", sound = "enh_bo7dm_obj_start", tint = 0xFFB58D, fadein = 1000 },
      update = { label = "OBJECTIVE UPDATED", icon = @"enh_bo7dm_icon_update", frame = @"enh_bo7dm_quest_frame", sound = "enh_bo7dm_obj_update", tint = 0xFFB58D, fadein = 1000 },
      complete = { label = "OBJECTIVE COMPLETE", icon = @"enh_bo7dm_icon_checkmark", frame = @"enh_bo7dm_quest_frame", sound = "enh_bo7dm_obj_complete", tint = 0xFFD27A, fadein = 750 },
      failed = { label = "OBJECTIVE FAILED", icon = @"enh_bo7dm_icon_fail", frame = @"enh_bo7dm_quest_frame_fail", sound = "enh_bo7dm_obj_fail", tint = 0xFF5A4D, fadein = 1000 },
}

-- hud scale and offset
local BO7_SCALE = 0.85
local BO7_X = 36

local function BO7X( v )
      return BO7_X + v * BO7_SCALE
end

local function BO7Y( v )
      return v * BO7_SCALE
end

local function BO7RGB( element, hex )
      element:setRGB( math.floor( hex / 65536 ) % 256 / 255, math.floor( hex / 256 ) % 256 / 255, hex % 256 / 255 )
end

-- image
local function BO7Image( parent, image, l, r, t, b, hex, alpha, add )
      local img = LUI.UIImage.new( 0, 0, BO7X( l ), BO7X( r ), 0, 0, BO7Y( t ), BO7Y( b ) )
      if image then
            img:setImage( RegisterImage( image ) )
      end
      if add then
            img:setMaterial( LUI.UIImage.GetCachedMaterial( @"ui_add" ) )
      end
      BO7RGB( img, hex or 0xFFFFFF )
      img:setAlpha( alpha or 1 )
      parent:addElement( img )
      return img
end

local function BO7Text( parent, l, r, t, b, align, hex, spacing )
      local text = LUI.UIText.new( 0, 0, BO7X( l ), BO7X( r ), 0, 0, BO7Y( t ), BO7Y( b ) )
      text:setTTF( BO7_FONT )
      text:setAlignment( Enum[@"luialignment"][align] )
      text:setAlignment( Enum[@"luialignment"][@"lui_alignment_top"] )
      if spacing and text.setLetterSpacing then
            text:setLetterSpacing( spacing * BO7_SCALE )
      end
      BO7RGB( text, hex or 0xFFFFFF )
      text:setText( "" )
      parent:addElement( text )
      return text
end

-- text with shadow
local function BO7ShadowText( parent, l, r, t, b, align, hex, spacing, shadow_hex )
      local shadow = BO7Text( parent, l + 1.5, r + 1.5, t, b, align, shadow_hex or 0x000000, spacing )
      shadow:setAlpha( shadow_hex and 0.45 or 0.5 )
      local text = BO7Text( parent, l, r, t, b, align, hex, spacing )
      text.Shadow = shadow
      return text
end

local function BO7SetText( text, value )
      text:setText( value )
      if text.Shadow then
            text.Shadow:setText( value )
      end
end

-- wipe fill
local function BO7Wipe( img )
      img:setMaterial( LUI.UIImage.GetCachedMaterial( @"uie_wipe_normal" ) )
      img:setShaderVector( 1, 0, 0, 0, 0 )
      img:setShaderVector( 2, 1, 0, 0, 0 )
      img:setShaderVector( 3, 0, 0, 0, 0 )
      img:setShaderVector( 4, 0, 0, 0, 0 )
      img:setShaderVector( 0, 0, 0, 0, 0 )
end

-- tween
local function BO7Tween( element, steps, done )
      local i = 0
      local function step()
            i = i + 1
            if i > #steps then
                  if done then
                        done()
                  end
                  return
            end
            local s = steps[i]
            element:beginAnimation( math.max( 1, s[1] ) )
            local p = s[2]
            if p.alpha then
                  element:setAlpha( p.alpha )
            end
            if p.scale then
                  element:setScale( p.scale, p.scale )
            end
      end
      element:registerEventHandler( "transition_complete_keyframe", function ( self, event )
            if not event.interrupted then
                  step()
            end
      end )
      step()
end

-- hyperspace widths for wrapping
local BO7_ADV = {
      [32] = 0.291, [33] = 0.271, [34] = 0.382, [35] = 0.657, [36] = 0.506, [37] = 0.988, [38] = 0.622, [39] = 0.214, [40] = 0.319, [41] = 0.319,
      [42] = 0.454, [43] = 0.546, [44] = 0.233, [45] = 0.388, [46] = 0.243, [47] = 0.532, [48] = 0.572, [49] = 0.325, [50] = 0.566, [51] = 0.556,
      [52] = 0.594, [53] = 0.559, [54] = 0.572, [55] = 0.528, [56] = 0.576, [57] = 0.572, [58] = 0.243, [59] = 0.253, [60] = 0.475, [61] = 0.527,
      [62] = 0.475, [63] = 0.557, [64] = 0.639, [65] = 0.619, [66] = 0.582, [67] = 0.511, [68] = 0.582, [69] = 0.537, [70] = 0.534, [71] = 0.57,
      [72] = 0.578, [73] = 0.247, [74] = 0.464, [75] = 0.579, [76] = 0.532, [77] = 0.739, [78] = 0.606, [79] = 0.572, [80] = 0.582, [81] = 0.572,
      [82] = 0.582, [83] = 0.571, [84] = 0.535, [85] = 0.592, [86] = 0.619, [87] = 0.952, [88] = 0.598, [89] = 0.6, [90] = 0.559, [91] = 0.317,
      [92] = 0.532, [93] = 0.317, [94] = 0.404, [95] = 0.527, [96] = 0.348, [97] = 0.518, [98] = 0.528, [99] = 0.47, [100] = 0.528, [101] = 0.518,
      [102] = 0.479, [103] = 0.529, [104] = 0.527, [105] = 0.234, [106] = 0.238, [107] = 0.508, [108] = 0.234, [109] = 0.737, [110] = 0.527, [111] = 0.518,
      [112] = 0.528, [113] = 0.528, [114] = 0.459, [115] = 0.506, [116] = 0.47, [117] = 0.528, [118] = 0.546, [119] = 0.789, [120] = 0.539, [121] = 0.565,
      [122] = 0.484, [123] = 0.372, [124] = 0.247, [125] = 0.372, [126] = 0.647,
}
local BO7_LINE = 21
local BO7_LINES = 6
local BO7_WRAP = 340

local function BO7TextWidth( str, size )
      local w = 0
      for i = 1, string.len( str ) do
            w = w + ( BO7_ADV[string.byte( str, i )] or 0.55 ) * size
      end
      return w
end

-- wrap text
local function BO7Wrap( str, size, width )
      local lines, cur = {}, ""
      for word in string.gmatch( str, "%S+" ) do
            local try = cur == "" and word or ( cur .. " " .. word )
            if cur ~= "" and #lines < BO7_LINES - 1 and BO7TextWidth( try, size ) > width then
                  table.insert( lines, cur )
                  cur = word
            else
                  cur = try
            end
      end
      if cur ~= "" then
            table.insert( lines, cur )
      end
      return lines
end

-- group
local function BO7Group( parent, alpha )
      local group = LUI.UIElement.new( 0, 1, 0, 0, 0, 1, 0, 0 )
      group:setAlpha( alpha or 1 )
      parent:addElement( group )
      return group
end

-- main objectives, round cap is in the round container widget.
CoD.DirectedModeObjective = InheritFrom( LUI.UIElement )
CoD.DirectedModeObjective.__defaultWidth = 1920
CoD.DirectedModeObjective.__defaultHeight = 1080
CoD.DirectedModeObjective.new = function ( f1_arg0, f1_arg1, f1_arg2, f1_arg3, f1_arg4, f1_arg5, f1_arg6, f1_arg7, f1_arg8, f1_arg9 )
      local self = LUI.UIElement.new( f1_arg2, f1_arg3, f1_arg4, f1_arg5, f1_arg6, f1_arg7, f1_arg8, f1_arg9 )
	self:setClass( CoD.DirectedModeObjective )
	self.id = "DirectedModeObjective"
	self.soundSet = "FriendsMenu"
	self.anyChildUsesUpdateState = true
	f1_arg0:addElementToPendingUpdateStateList( self )

      -------------------------------------

      local Objectives_Table = {}
      if CoD.BO4GetMap() == "IX" then
            Objectives_Table = {
                  [0] = {Title = "", Desc = ""},
                  
                  -- PAP
                  [1] = {Title = "Pack-a-Punch", Desc = "Locate the four Encounters and get the Heads. (%d/4)"},
                  [2] = {Title = "Pack-a-Punch", Desc = "Place the four Heads in the Pack-a-Punch machine to turn it on."},

                  -- WONDER WEAPON
                  [3] = {Title = "Wonder Weapon", Desc = "Shoot the Cauldron that is marked with a weapon."},
                  [4] = {Title = "Wonder Weapon", Desc = "Pick up the Marked Stone Head."},
                  [5] = {Title = "Acid Trap", Desc = "Build the Acid Trap by Collecting Parts and Completing Three Challenges, Start a challenge by knifing any of the Marked Flags (%d/3)"},
                  [6] = {Title = "Acid Trap", Desc = "Build the Acid Trap in either of the four marked locations on the map."},
                  [7] = {Title = "Acid Trap", Desc = "Place the head in the trap and activate the trap to melt it."},
                  [8] = {Title = "Acid Trap", Desc = "Pick up the Scorpion Key."},
                  [9] = {Title = "Golden Vase", Desc = "Maintain a positive crowd affinity for about two rounds to earn the Golden Vase."},
                  [10] = {Title = "Golden Vase", Desc = "Pick up the Golden Vase"},
                  [11] = {Title = "Wonder Weapon", Desc = "Go to the marked Tree location and knife the tree to place the Scorpion Key and interact to place the Golden Vase."},
                  [12] = {Title = "Wonder Weapon", Desc = "Wait a Round to pick up the Golden Vase."},
                  [13] = {Title = "Wonder Weapon", Desc = "Go to the Mystery Box location and poison the box to get the Wonder Weapon."},

                  -- SHIELD PARTS
                  [14] = {Title = "Shield", Desc = "Locate and collect all the marked shield parts to build the shield. (%d/3)"},

                  -- MAIN QUEST
                  -- DANU TOWER
                  [15] = {Title = "Skull Head", Desc = "Locate the marked Skull Head, and use the specialist (or melee it) while looking at it, then pick it up."},
                  [16] = {Title = "Grinder", Desc = "Locate the marked Grinder, Place the Skull inside it."},
                  [17] = {Title = "Grinder", Desc = "Use the Wonder Weapon to full charge shoot it three times, then pick up the remainings of the Skull. (%d/3)"},

                  [18] = {Title = "Dung", Desc = "Maintain a negative crowd affinity to collect the Dung. (Tip: use the fire traps to lose crowd affinity faster)"},
                  [19] = {Title = "Dung", Desc = "Collect the Dung."},

                  [21] = {Title = "Wood", Desc = "Wait for a Gladiator to spawn."},
                  [22] = {Title = "Wood", Desc = "Make the Gladiator throw his axe on either marked towers to get the Wood."},
                  [23] = {Title = "Wood", Desc = "Pick up the fallen Wood."}, 
                  [24] = {Title = "Wood", Desc = "Place the Wood in marked location."}, 
                  [25] = {Title = "Wood", Desc = "Wait a round to get the Wood."},
                  [26] = {Title = "Wood", Desc = "Pick up the marked Wood."},

                  [20] = {Title = "Dung", Desc = "Place the Dung in the marked location."},
                  [27] = {Title = "Dung", Desc = "Wait a full round to get the Dung."},
                  [28] = {Title = "Dung", Desc = "Pick up the marked Dung."},

                  [29] = {Title = "Fertilizer", Desc = "Place the Fertilizer in the marked location."},
                  [30] = {Title = "Fertilizer", Desc = "Wait full 3 rounds (%d/3)."},
                  [31] = {Title = "Fertilizer", Desc = "Get Fire Bomb (AAT) on your Weapon then shoot a Zombie near it to activate Fire Bomb on the Fertilizer."},
                  
                  [32] = {Title = "Starting Danu's Challenge", Desc = "Stand near the Fertilizer area for 13+ seconds to start Danu's Challenge. (%d/13)"},   
                  [33] = {Title = "Danu's Challenge", Desc = "Destroy and damage the three marked Blight Blisters (%d/3)"}, 
                  
                  -- RA TOWER
                  [34] = {Title = "Bull Heads", Desc = "Locate and shoot the marked Bull Heads with your Shield, and kill its Gladiator. (%d/4)"},

                  [35] = {Title = "Starting RA's Challenge", Desc = "Go to the marked location and interact with the Piller to start RA's Challenge."},
                  [36] = {Title = "RA's Challenge", Desc = "Kill the Special Zombies in the order shown by the Piller, or The Marked Special Zombies. (%d/4)"},
                  [37] = {Title = "RA's Challenge Failed", Desc = "You have failed RA's Challenge, wait a full round to begin again."},

                  -- ZEUS's TOWER
                  [38] = {Title = "The Storm", Desc = "Interact with the marked small Piller."},
                  [39] = {Title = "The Storm", Desc = "Shoot the Screws with your Shield. (%d/4)"},

                  [40] = {Title = "The Storm", Desc = "Kill Specials or Zombies inside the Electric Marked Circles with Kilowatt Activation. (%d/4)"},

                  [41] = {Title = "Starting Zeus's Challenge", Desc = "Interact with any of the marked Blue Balls."},
                  [42] = {Title = "Zeus's Challenge", Desc = "Survive the challenge against the enemies. (%d remaining)"},

                  -- ODIN's TOWER
                  [43] = {Title = "Light Symbols", Desc = "Shoot each of the 3 grouped marked Light Symbols with the Wonder Weapon (aligned shot)."},
                  [44] = {Title = "Starting Odin's Challenge", Desc = "Stand on the marked pressure plate for about 6 seconds to start Odin's Challenge. (%d/6)"},
                  [45] = {Title = "Odin's Challenge", Desc = "Survive the challenge against the enemies. (%d remaining)"},
                  [46] = {Title = "Odin's Challenge", Desc = "Pick up the marked Key."},

                  -- BOSS FIGHT
                  [47] = {Title = "The Most Venerated Warrior", Desc = "Get ready for the final boss fight, when you are, Go to the marked Portal and Interact with it."},
                  [48] = {Title = "The Most Venerated Warrior", Desc = "Survive the lockdown."},
                  [49] = {Title = "The Most Venerated Warrior", Desc = "Defeat The Most Venerated Opponent."}, -- elephant boss fight
                  
                  -- NOTIFY
                  [999] = {Title = "Directed Mode Completed!", Desc = "Congratulations on completing Directed Mode!"},
            }
      end

      if CoD.BO4GetMap() == "Voyage" then
            Objectives_Table = {
                  [0] = {Title = "", Desc = ""},

                  -- POWER
                  [1] = {Title = "Power", Desc = "Turn on the Power by interacting with the marked The Sentinel Artifact."},

                  -- PAP
                  [2] = {Title = "Pack-a-Punch", Desc = "Interact with the four marked PAPs. (%d/4)"},

                  -- SHIELD PARTS
                  [3] = {Title = "Shield", Desc = "Locate and collect all the marked shield parts to build the shield. (%d/3)"},

                  -- WONDER WEAPON
                  [4] = {Title = "Wonder Weapon", Desc = "Kill the marked Stoker with a normal weapon to get his key."},
                  [5] = {Title = "Wonder Weapon", Desc = "Locate the marked Box, and use the key on it."},
                  [6] = {Title = "Wonder Weapon", Desc = "Charge the first marked Box with Zombie Souls. (%d/10)"},
                  [7] = {Title = "Wonder Weapon", Desc = "Charge the second marked Box with Zombie Souls. (%d/20)"},
                  [8] = {Title = "Wonder Weapon", Desc = "Charge the final marked Box with Zombie Souls. (%d/30)"},

                  [9] = {Title = "Wonder Weapon", Desc = "Go to the marked location to get the Wonder Weapon."},

                  -- KIT PARTS
                  [10] = {Title = "Upgrade Station", Desc = "Locate and collect all the marked Parts to build the Wonder Weapon's Upgrade Station. (%d/3)"},
                  
                  -- MAIN QUEST
                  -- CLOCKS
                  [11] = {Title = "The Clocks", Desc = "Locate all the marked Turnable Dials and interact with them to set the correct time. (%d/8)"},

                  -- OUTLETS
                  [12] = {Title = "The Outlets", Desc = "Locate the marked outlet and kill the zombie catalyst corresponding to the outlet."},
                  [13] = {Title = "The Outlets", Desc = "Hold interact to enter the marked Portal."},
                  [14] = {Title = "Lockdown", Desc = "Survive the lockdown against the zombies."},
                  [15] = {Title = "Lockdown", Desc = "Pick up the marked Sentinel Artifact."},
                  
                  -- PIPES
                  [16] = {Title = "Pipes", Desc = "Shoot with the marked pipes with the Poison Kraken. (%d/9)"},
                  [17] = {Title = "Pipes", Desc = "Kill a Poison Zombie with the Wonder Weapon to get the Poison Kraken."},
                  [18] = {Title = "Pipes", Desc = "Use the Upgrade Station to get the Poison Kraken."},
                  [19] = {Title = "Sentinel Artifact", Desc = "Wait for Pack-a-Punch to move to the Engine Room."},
                  [20] = {Title = "Sentinel Artifact", Desc = "Upgrade the Sentinel Artifact using the marked Pack-a-Punch."},
                  
                  -- PLANETS
                  [21] = {Title = "The Planets", Desc = "Interact with each of the marked Planets Symbols. (%d/9)"},
                  [22] = {Title = "The Planets", Desc = "Interact with marked Valve to drain the water in Cargo Hold."},
                  [23] = {Title = "The Planets", Desc = "Interact with the marked Solar System Model in Cargo Hold."},
                  [24] = {Title = "The Planets", Desc = "Shoot the Planets in the order that Solar System Model indicates (or marked planets in-order). (%d/9)"},
                  [25] = {Title = "The Orb", Desc = "Get the marked orb that the Planet dropped. (%d/9)"},
                  
                  [26] = {Title = "The Planets", Desc = "You failed the Planets Challenge, wait for the next round to try again."},
                  
                  -- ICEBERG
                  [31] = {Title = "Ice Blocks Challenge", Desc = "Interact with the Orb again to start The Ice Blocks Challenge."},
                  [27] = {Title = "Ice Blocks Challenge", Desc = "Choose a Path and Destroy Ice Blocks with Powerful Weapons on your way to the Marked Poop Deck. (Time Remaining: %d seconds)"},
                  [28] = {Title = "Ice Blocks Challenge Failed", Desc = "You failed the Ice Blocks Challenge, wait for the next round to try again."},

                  -- BOSS INTRO
                  [29] = {Title = "Forget What You Know", Desc = "Get ready for the final boss fight, when you are, Go to the Marked Portal and Interact with it."},
                  [30] = {Title = "Forget What You Know", Desc = "Interact with the Marked Tree."},
                  [31] = {Title = "Forget What You Know", Desc = "..."},

                  -- BOSS FIGHT
                  [32] = {Title = "Eye of Malice and Despair", Desc = "Defeat The Eye of Malice and Despair."},

                  -- NOTIFY
                  [999] = {Title = "Directed Mode Completed!", Desc = "Congratulations on completing Directed Mode!"},
            }
      end

      if CoD.BO4GetMap() == "Blood" then
            Objectives_Table = {
                  [0] = {Title = "", Desc = ""},

                  -- POWER/DOORS
                  [1] = {Title = "Power", Desc = "Turn on the first Power by interacting with the marked The Power Switch."},
                  [2] = {Title = "Catwalk", Desc = "Interact with the marked Gate to get to the second Power Switch."},
                  [3] = {Title = "Catwalk", Desc = "Survive the Catwalk."},
                  [4] = {Title = "Power", Desc = "Turn on the second Power by interacting with the marked The Power Switch."},

                  -- SHIELD PARTS
                  [5] = {Title = "Shield", Desc = "Locate the marked Brutus and kill him to get the Key."},
                  [6] = {Title = "Shield", Desc = "Locate and collect all the marked shield parts to build the shield. (%d/3)"},
                  [7] = {Title = "Shield", Desc = "Build the Shield in any of the three marked crafting tables."},

                  -- PAP
                  [8] = {Title = "Pack-a-Punch", Desc = "Drain enough souls with your Shield and blast the marked Voltage Meater."},

                  -- HELL RETRIEVER
                  [9] = {Title = "Hell Retriever", Desc = "Feed the three marked Dogs with Zombies."},
                  [10] = {Title = "Hell Retriever", Desc = "Pick up the marked Hell Retriever using the Fast Travel."},

                  -- SPOON
                  [11] = {Title = "Spoon", Desc = "Locate the three marked numbers on the wall and use your Shield to see them, then input them on the marked Panel."},
                  [12] = {Title = "Spoon", Desc = "Drain enough souls with your Shield and blast the marked Voltage Meater."},
                  [13] = {Title = "Spoon", Desc = "Throw the Hell Retriever at the marked target."},
                  [14] = {Title = "Spoon", Desc = "Pick up the marked Spoon."},

                  -- WONDER WEAPON
                  [15] = {Title = "Wonder Weapon", Desc = "Collect the marked Skulls with your Hell Retriever. (%d/5)"},
                  [16] = {Title = "Wonder Weapon", Desc = "Go in the Warden's Office to get the Wonder Weapon."},
                  [17] = {Title = "Wonder Weapon Upgrade", Desc = "Place your Blundergat in the marked location."},
                  [18] = {Title = "Wonder Weapon Upgrade", Desc = "Kill zombies and collect their orbs. (%d/15)"},
                  [19] = {Title = "Wonder Weapon Upgrade", Desc = "Pick up the marked Blundergat."},
                  [20] = {Title = "Wonder Weapon Upgrade", Desc = "Run back to New Industries while keeping your Blundergat on the blue fire and interacting with the marked Barrels. (%d remaining)"},
                  [21] = {Title = "Wonder Weapon Upgrade", Desc = "Pick up the Magmagat."},
                  [32] = {Title = "Wonder Weapon Upgrade", Desc = "Your Blundergat ran out of blue fire!"},
                        
                  -- MAIN QUEST
                  -- WALL STEP
                  [22] = {Title = "Secret Room", Desc = "Knife the marked Wall with your Spoon."},
                  [23] = {Title = "Secret Room", Desc = "Make Brutus do the Slam Attack near the marked Damaged Wall."},
                  [24] = {Title = "Secret Room", Desc = "Pick up the marked Orb and interact with the marked Power Switch."},
                  
                  -- BIRD
                  [25] = {Title = "Kronorium", Desc = "Place the orb in the marked Map."},
                  [26] = {Title = "Kronorium", Desc = "Interact with the Kronorium Book."},

                  [27] = {Title = "The Bird", Desc = "Find the Bird in the marked area and use your Shield to see him and blast him. (%d/3)"},
                  [28] = {Title = "The Bird", Desc = "Get the dropped Zombie Blood Power-up, and use it to see the bird, then use the Hell Retriever to get the Kronorium Book."},
                  [29] = {Title = "The Bird", Desc = "End the current round."},   
                  [30] = {Title = "The Bird", Desc = "Pick up the marked Kronorium Book."},
                  [31] = {Title = "The Bird", Desc = "You blasted/looked at the bird for too long, wait for current round to end."},
                  [33] = {Title = "The Bird", Desc = "Place the book at the marked location."},

                  -- CHALLENGES
                  -- STARTING
                  [34] = {Title = "The Challenges", Desc = "Start a challenge by interacting with the marked Book."},
                  [35] = {Title = "The Challenges", Desc = "Use the Shield to see the given code, and input it on the marked Panel."},
                  [36] = {Title = "The Challenge", Desc = "Blast the marked Orb using your Shield to start the Challenge."},
                  [37] = {Title = "The Challenge", Desc = "You took too long to blast the marked Orb, wait for a new round to start over."},
                  [41] = {Title = "The Challenge", Desc = "You failed the Challenge, wait for a new round to start again."},
                  [42] = {Title = "The Challenge", Desc = "Pick up the marked Red Orb."},

                  -- NEW INDUSTRIES CHALLENGE
                  [38] = {Title = "New Industries Challenge", Desc = "Kill a zombie near the marked Area."},
                  [39] = {Title = "New Industries Challenge", Desc = "Blast the marked Ghost for him to show up, then keep draining him with your Shield. (%d/%d)"},
                  [40] = {Title = "New Industries Challenge", Desc = "Kill the Ghost using the Marked New Industries Trap."},

                  -- SHOWERS CHALLENGE
                  [43] = {Title = "Showers Challenge", Desc = "Interact with the Ghost."},
                  [44] = {Title = "Showers Challenge", Desc = "Go inside the marked blue circle and kill zombies while being inside it. (%d/%d)"},

                  -- CELLBLOCK CHALLENGE
                  [45] = {Title = "Cellblock Challenge", Desc = "Kill a zombie near the marked Area."},
                  [46] = {Title = "Cellblock Challenge", Desc = "Blast the hidden Ghost with your Shield."},
                  [47] = {Title = "Cellblock Challenge", Desc = "Protect the marked Ghost from the Zombies. (%d health remaining)"},

                  -- DOCKS CHALLENGE
                  [48] = {Title = "Docks Challenge", Desc = "Input the given code in the marked Panel. (dash is hold, dot is tap!)"},
                  [49] = {Title = "Docks Challenge", Desc = "Kill a zombie near the marked Area."},   
                  [50] = {Title = "Docks Challenge", Desc = "Blast the hidden Ghost with your Shield and interact with him."},  
                  [51] = {Title = "Docks Challenge", Desc = "Charge the marked Ghost with Zombie kills near him, take him to the marked Docks area. (%d remaining)"},   

                  -- POWER CHALLENGE
                  [52] = {Title = "Power Plant Challenge", Desc = "Interact with the marked Generator to start The Simon Says Challenge."},
                  [53] = {Title = "Power Plant Challenge", Desc = "Interact with each marked Panels in-order."},
                  [54] = {Title = "Power Plant Challenge", Desc = "Pick up the marked Punch Card."},
                  [55] = {Title = "Power Plant Challenge", Desc = "Place the Punch Card in the marked Slot."},
                  [56] = {Title = "Power Plant Challenge", Desc = "Blast the Ghost when he is about to approach the marked Switches."},

                  -- PRE-BOSS
                  [57] = {Title = "The Summoning Key", Desc = "Interact to place all the collected orbs in the marked Map."},
                  [58] = {Title = "The Summoning Key", Desc = "Place the Summoning Key in the marked Skull Body."},

                  -- PRE-BRUTUS
                  [59] = {Title = "Locked out", Desc = "Survive..."},
                  [60] = {Title = "Locked out", Desc = "Interact with the marked Bag to retrieve your weapons."},
                  [61] = {Title = "Locked out", Desc = "Follow the Bird and Survive."},
                  [62] = {Title = "Locked out", Desc = "Pick up the marked Orb."},
                  [63] = {Title = "Locked out", Desc = "Place the last Orb in the marked Map."},
                  
                  -- BOSS FIGHT
                  [64] = {Title = "Final Showdown", Desc = "Get ready for the final boss fight, when you are, hold interact with the Marked Door."},
                  [65] = {Title = "Final Showdown", Desc = "Defeat Brutus."},

                  -- NOTIFY
                  [999] = {Title = "Directed Mode Completed!", Desc = "Congratulations on completing Directed Mode!"},
            }
      end

      if CoD.BO4GetMap() == "AE" then
            Objectives_Table = {
                  [0] = {Title = "", Desc = ""},

                  -- POWER / PACK-A-PUNCH
                  [1] = {Title = "Power", Desc = "Use the glowing Artifact in the Amphitheater, then survive the lockdown."},
                  [2] = {Title = "Pack-a-Punch", Desc = "Pick up the marked Golden Bridle."},
                  [3] = {Title = "Pack-a-Punch", Desc = "Kill the marked Gegenees."},
                  [4] = {Title = "Pack-a-Punch", Desc = "Wait for Pegasus to land, then interact with it."},
                  [5] = {Title = "Pack-a-Punch", Desc = "Interact with the marked rune to ride Pegasus."},
                  [6] = {Title = "Pack-a-Punch", Desc = "Shoot the marked cage in Python Pass until it falls."},
                  [7] = {Title = "Pack-a-Punch", Desc = "Hit the marked cage locks with your Specialist weapon."},
                  [8] = {Title = "Pack-a-Punch", Desc = "Kill the cage's defenders to free the eagle."},
                  [9] = {Title = "Pack-a-Punch", Desc = "Go to the Center of the World and survive until the egg is free."},

                  -- SHIELD
                  [10] = {Title = "Apollo's Will", Desc = "Collect the marked shield parts. (%d/3)"},
                  [11] = {Title = "Apollo's Will", Desc = "Build Apollo's Will at the marked workbench."},

                  -- MAIN QUEST START
                  [12] = {Title = "The Oracle", Desc = "Give the Oracle tributes to fill the marked bowl's fire. (%d/5)"},
                  [37] = {Title = "The Oracle", Desc = "Buy a challenge at the marked Oracle (points). Fire: %d/5"},
                  [38] = {Title = "The Oracle", Desc = "Complete the Oracle's challenge to earn a tribute. Fire: %d/5"},
                  [39] = {Title = "The Oracle", Desc = "Turn your tribute in at your marked bowl to feed the fire. Fire: %d/5"},
                  [13] = {Title = "Blue Fire", Desc = "Melee the marked blue flame with the spear to light it."},
                  [14] = {Title = "Blue Fire", Desc = "Melee or throw the lit spear at the marked oil stains. (%d/3)"},

                  -- GOD HANDS
                  [15] = {Title = "Dormant Hand", Desc = "Melee the marked vases and mounds to find a Dormant Hand, then pick it up."},
                  [16] = {Title = "Hand of Charon", Desc = "Bring the Dormant Hand to the marked Charon altar and survive."},
                  [17] = {Title = "Hand of Charon", Desc = "Take the Fallen Hand of Charon from the marked altar."},
                  [18] = {Title = "Hand of Charon", Desc = "Kill zombies with the Hand in the River of Sorrow until it turns red."},
                  [19] = {Title = "Hand of Charon", Desc = "Drink from the marked river, then pick up the marked real coins. (%d/3)"},
                  [20] = {Title = "Hand of Charon", Desc = "Bring the coins to the marked Charon altar."},
                  [21] = {Title = "Hand of Charon", Desc = "Use the marked altar to enter the portal and survive to redeem the Hand."},
                  [22] = {Title = "Hand of Gaia", Desc = "Bring the Dormant Hand to the marked Gaia altar and survive."},
                  [23] = {Title = "Hand of Gaia", Desc = "Take the Fallen Hand of Gaia from the marked altar."},
                  [24] = {Title = "Hand of Gaia", Desc = "Shoot a plant's marked crystals with the Hand, then take its seedling. (%d/3)"},
                  [25] = {Title = "Hand of Gaia", Desc = "Bring the seedling to the marked Gaia altar. (%d/3)"},
                  [26] = {Title = "Hand of Gaia", Desc = "Use the marked altar to enter the portal and survive to redeem the Hand."},
                  [27] = {Title = "Hand of Hemera", Desc = "Bring the Dormant Hand to the marked Hemera altar and survive."},
                  [28] = {Title = "Hand of Hemera", Desc = "Take the Fallen Hand of Hemera from the marked altar."},
                  [29] = {Title = "Hand of Hemera", Desc = "Shoot a mirror as many times as its marker says, then hit it with the Hand. (%d/%d)"},
                  [30] = {Title = "Hand of Hemera", Desc = "Hurry: melee the marked Hemera altar with the Fallen Hand. (%d/%d)"},
                  [31] = {Title = "Hand of Hemera", Desc = "Melee a marked lit brazier with the Fallen Hand to take its light. (%d/%d)"},
                  [36] = {Title = "Hand of Hemera", Desc = "Use the marked altar to enter the portal and survive to redeem the Hand."},
                  [32] = {Title = "Hand of Ouranos", Desc = "Bring the Dormant Hand to the marked Ouranos altar and survive."},
                  [33] = {Title = "Hand of Ouranos", Desc = "Take the Fallen Hand of Ouranos from the marked altar."},
                  [34] = {Title = "Hand of Ouranos", Desc = "Blast a zombie by a marked giant arrow with the Hand, aiming toward the arrow, to free its feather. (%d/3)"},
                  [35] = {Title = "Hand of Ouranos", Desc = "Use the marked Ouranos altar to enter the portal and survive."},

                  -- MAIN QUEST
                  [40] = {Title = "Glowing Eyes", Desc = "With the Hand of Charon (marked altar if needed), stand in the spot, fire, shoot the glowing statue."},
                  [41] = {Title = "Cogs", Desc = "Shoot the marked walls to break them open (any weapon). (%d/3)"},
                  [42] = {Title = "Cogs", Desc = "Throw the spear at the marked small gear when the big gear lines up. (%d/3)"},
                  [43] = {Title = "Cogs", Desc = "Throw the spear at the marked gear when a Stoa statue faces the crystal."},
                  [44] = {Title = "Prophecy", Desc = "Shoot the marked roots with the Hand of Gaia (marked altar if needed), all within a few seconds."},
                  [45] = {Title = "Prophecy", Desc = "Kill the marked Gegenees."},
                  [46] = {Title = "Prophecy", Desc = "Pick up the marked golden spear."},
                  [47] = {Title = "Prophecy", Desc = "Place the spear in the marked sundial."},
                  [48] = {Title = "Prophecy", Desc = "Kill an electric zombie by the sundial, then use it when the marker says NOW."},
                  [50] = {Title = "Light of Ra", Desc = "Get a Gegenees to fire its shield blast at the marked red crystal."},
                  [51] = {Title = "Light of Ra", Desc = "Take the Ankh from the marked crystal."},
                  [52] = {Title = "Light of Ra", Desc = "Give the Ankh to the marked Ra statue in the Bathhouse."},
                  [53] = {Title = "Light of Ra", Desc = "Use the marked Ra statue while holding the Hand of Hemera (marked altar if needed)."},
                  [54] = {Title = "Light of Ra", Desc = "Defend Ra: kill the marked skeletons before they reach the oil."},
                  [55] = {Title = "Light of Ra", Desc = "Take the Scepter of Ra from the marked secret room."},
                  [56] = {Title = "Light of Ra", Desc = "Give the Scepter to the marked Ra statue."},
                  [57] = {Title = "Hit Your Marks", Desc = "Players with Redeemed Hands stand on their marked Amphitheater spot."},
                  [58] = {Title = "Hit Your Marks", Desc = "Run to your marked spot and kill zombies there with your Hand."},
                  [59] = {Title = "The Door", Desc = "Shoot the marked symbol on the River of Sorrow door. (%d/6)"},
                  [60] = {Title = "The Door", Desc = "Shaw and Bruno stand at the marked door, then one of them uses it."},
                  [61] = {Title = "The Door", Desc = "Watch the cutscene."},
                  [63] = {Title = "Ballista", Desc = "Throw the Pegasus Strike on the marked glowing symbol."},
                  [64] = {Title = "Ballista", Desc = "Hold CHARGED Ouranos shots at the ballista from its right side, x4 (Hand: marked altar)."},
                  [65] = {Title = "Ballista", Desc = "Keep the spear lit and turn on the marked poison trap in Python Pass."},
                  [75] = {Title = "Ballista", Desc = "SPRINT or SLIDE through the marked poison spray with the lit spear out."},
                  [66] = {Title = "Ballista", Desc = "Stand on the marked spot by the marked ballista and melee it with the poisoned spear."},
                  [67] = {Title = "Mount Olympus", Desc = "Get ready, then everyone use the marked egg in the Center of the World."},
                  [68] = {Title = "Boss", Desc = "Shoot Pegasus down while he's over your island, then use Specialists."},
                  [69] = {Title = "Boss", Desc = "Defeat Perseus."},
                  [76] = {Title = "Boss", Desc = "Kill the giant miniboss guarding the Columns."},
                  [70] = {Title = "Pegasus Strike", Desc = "Collect the marked Pegasus Strike parts. (%d/3)"},
                  [71] = {Title = "Pegasus Strike", Desc = "Build the Pegasus Strike at the marked workbench."},
                  [72] = {Title = "God Hand", Desc = "Survive the challenge inside the portal to redeem the Hand."},
                  [74] = {Title = "Hand of Ouranos", Desc = "Shoot the marked feather with the Hand each time it drifts down, until it lands in the statue. (%d/3)"},
                  [73] = {Title = "Dormant Hand", Desc = "You can carry one Hand: put yours back on its marked altar, then take a marked Dormant Hand."},
                  [77] = {Title = "Apollo's Will", Desc = "Collect the marked shield parts. The last part drops when a marked Gegenees dies. (%d/3)"},

                  -- NOTIFY
                  [999] = {Title = "Directed Mode Completed!", Desc = "Congratulations on completing Directed Mode!"},
            }
      end

      if CoD.BO4GetMap() == "AO" then
            Objectives_Table = {
                  [0] = {Title = "", Desc = ""},

                  -- POWER / PACK-A-PUNCH
                  [1] = {Title = "Power", Desc = "Turn on the power at the marked switch."},
                  [2] = {Title = "Pack-a-Punch", Desc = "Hold use at each marked vent until it's repaired. (%d/4)"},
                  [28] = {Title = "Pack-a-Punch", Desc = "Use the marked ventilation switch in the Generators room."},
                  [30] = {Title = "Rushmore", Desc = "Step done! Let Rushmore finish talking, then use the marked computer."},
                  [32] = {Title = "Telepads", Desc = "The server run needs the telepads: collect the marked amplifier parts. (%d/3)"},
                  [33] = {Title = "Telepads", Desc = "Build the telepad amplifiers at the marked workbench."},
                  [34] = {Title = "Telepads", Desc = "Take the amplifiers from the marked workbench."},
                  [35] = {Title = "Telepads", Desc = "Place an amplifier on each marked telepad (take one back from another pad if needed)."},
                  [29] = {Title = "Pack-a-Punch", Desc = "Survive the Nova gas lockdown in the Generators room."},
                  [3] = {Title = "Rushmore", Desc = "Survive until next round, when Rushmore's quest begins."},
                  [4] = {Title = "Rushmore", Desc = "Use the marked Rushmore computer in Operations."},

                  -- CLOCKS
                  [5] = {Title = "Clocks", Desc = "Buy the Galvaknuckles (marked wall buy), kill a zombie with them by the marked TV, then use the TV."},
                  [6] = {Title = "Clocks", Desc = "Set the marked clock to its time: hold use for +15 min, melee for +1 hour."},
                  [7] = {Title = "Clocks", Desc = "Use the marked clock to reveal the Rushmore code."},
                  [8] = {Title = "Clocks", Desc = "Type the code (on the marker and in chat) on Rushmore's marked keypad this round."},

                  -- CRAWLER / CANISTER
                  [9] = {Title = "Nova 6 Crawler", Desc = "The red Nova 6 crawler comes out at the marked spot in the bunker shortly. Be there."},
                  [10] = {Title = "Nova 6 Crawler", Desc = "Stay close so the crawler follows you, lead it to the marked exit and keep it alive."},
                  [11] = {Title = "A.D.A.M.", Desc = "Use A.D.A.M. (marked) in the storage room to release him."},
                  [31] = {Title = "A.D.A.M.", Desc = "Unlock A.D.A.M.: type the code on the marked keypad, then the next before its timer ends. (%d/4)"},
                  [12] = {Title = "A.D.A.M.", Desc = "Lead A.D.A.M. to the marked spot by Marlton's door."},
                  [13] = {Title = "Marlton", Desc = "Melee the marked door to get Marlton's attention."},
                  [14] = {Title = "Marlton", Desc = "Take the 115 canister from Marlton and put it on the marked shelf."},

                  -- SERVER / PAINTINGS
                  [15] = {Title = "Server", Desc = "Let a marked spitting Nova crawler hit the marked server (stand near it so it aims there)."},
                  [16] = {Title = "Server", Desc = "Take the server from the marked spot."},
                  [17] = {Title = "Server", Desc = "Run the server to the marked slot before it overloads (12 s)."},
                  [18] = {Title = "Paintings", Desc = "Lead a Brain Rot zombie to the marked paintings to knock them down; each fallen painting's code goes to chat. (%d/3)"},
                  [19] = {Title = "Paintings", Desc = "Type the painting codes from chat on Rushmore's marked keypad in time. (%d/3)"},

                  -- SWITCHES
                  [20] = {Title = "Breakers", Desc = "Flip the marked breaker switches until all six lights are green."},
                  [21] = {Title = "Breakers", Desc = "Pull the marked power lever."},

                  -- MANNEQUINS
                  [22] = {Title = "Mannequins", Desc = "Use the marked sparking mannequin, fill it with souls, take its part. Others spark after. (%d/3)"},
                  [23] = {Title = "Mannequins", Desc = "Put the parts on the marked mannequin in APD Interrogation."},
                  [24] = {Title = "The Orb", Desc = "Escort the blue orb to the marked mannequin in APD Interrogation."},
                  [36] = {Title = "The Orb", Desc = "Stand in the marked spot to start the blue orb's escort."},
                  [37] = {Title = "The Orb", Desc = "Escort failed: the orb comes back next round. Then stand in the marked spot to start again."},
                  [43] = {Title = "The Orb", Desc = "Let Rushmore finish talking: the blue orb appears after."},
                  [44] = {Title = "Nova 6 Crawler", Desc = "Let Rushmore finish talking: the red Nova 6 crawler's spawn spot is marked after."},
                  [45] = {Title = "Paintings", Desc = "Let Rushmore finish talking: Brain Rot zombies then have to tear down the paintings."},

                  -- BOSS
                  [25] = {Title = "APD - Be Ready", Desc = "Using the marked console locks you in for the boss fight: get your loadout, perks and equipment ready first. Then hold use at it (all players together)."},
                  [38] = {Title = "APD", Desc = "Kill the rushing mannequins near the marked canister to fill it."},
                  [26] = {Title = "Avogadro", Desc = "Use one of the marked soul canisters to start filling it (Beds opens after the other 3). (%d/%d)"},
                  [39] = {Title = "Avogadro", Desc = "Kill zombies at the marked canister to fill it, dodge Avogadro and stay near it. (%d/%d)"},
                  [40] = {Title = "Avogadro", Desc = "Avogadro is trapped! Watch what happens next."},
                  [41] = {Title = "Avogadro", Desc = "All canisters charged! Lure Avogadro into the marked APD to trap him."},
                  [42] = {Title = "Avogadro", Desc = "Use the marked APD console when it lights up."},
                  [27] = {Title = "Avogadro", Desc = "Take the marked Elemental Shard."},

                  -- FREE RAY GUN MK II
                  [46] = {Title = "Ray Gun Mk II", Desc = "Use the marked TV to start collecting zombie souls. (%d/4)"},
                  [47] = {Title = "Ray Gun Mk II", Desc = "Kill zombies near the marked TV to reveal the code digit. (%d/%d)"},
                  [48] = {Title = "Ray Gun Mk II", Desc = "Type the Ray Gun Mk II code (on the marker and in chat) on Rushmore's marked keypad to unlock the frames."},

                  -- NOTIFY
                  [999] = {Title = "Directed Mode Completed!", Desc = "Congratulations on completing Directed Mode!"},
            }
      end

      if CoD.BO4GetMap() == "Tag" then
            Objectives_Table = {
                  [0] = {Title = "", Desc = ""},

                  -- START
                  [1] = {Title = "Challenge Totems", Desc = "Use the marked totems and finish their Hermit challenges. (%d/2)"},
                  [2] = {Title = "Pack-a-Punch", Desc = "Shoot the marked glowing rock, then pick up the Blue Rock."},
                  [3] = {Title = "Pack-a-Punch", Desc = "Bring the Blue Rock to the marked spot at the top of the Lighthouse."},

                  -- DIALS / OFFERINGS
                  [4] = {Title = "Dials", Desc = "Take the dials from the Hermit's marked dumbwaiter at the Lighthouse top."},
                  [5] = {Title = "Dials", Desc = "Place each marked dial, then use the side its marker shows, that many times."},
                  [6] = {Title = "Offerings", Desc = "Pick up the marked bone or meat offering. (%d/3)"},
                  [7] = {Title = "Seal of Duality", Desc = "Melee the marked cover to uncover the safe."},

                  -- BLOOD / CAMPFIRE
                  [8] = {Title = "Apothicon Blood", Desc = "Place or take back the item under the marked blood in Artifact Storage."},
                  [9] = {Title = "Apothicon Blood", Desc = "Shoot the red orb; snowball the marked yellow orbs, then shoot them back."},
                  [10] = {Title = "Campfire", Desc = "Put the item in the marked campfire on the Sunken Path."},

                  -- SOAPSTONES / FUSE
                  [11] = {Title = "Soapstones", Desc = "Take the soapstones from the Hermit's marked lift."},
                  [12] = {Title = "Soapstones", Desc = "Heat one in the fire trap, chill one in the freeze trap, put both in the slots."},
                  [13] = {Title = "Soapstones", Desc = "Take the marked fuse from the device in Human Infusion."},
                  [14] = {Title = "Fuse", Desc = "Put the fuse in the marked box by the Lighthouse Station door."},
                  [15] = {Title = "Fuse", Desc = "Shoot the marked transformers with the Wunderwaffe DG. (%d/2)"},
                  [16] = {Title = "Fuse", Desc = "Kill a marked electric zombie inside each marked generator area. (%d/3)"},
                  [17] = {Title = "Elemental Shard", Desc = "Take the marked Elemental Shard."},

                  -- DEVICE / FINALE
                  [18] = {Title = "Agarthan Device", Desc = "All players go to the Hermit's marked lift at the Lighthouse top and give him the device."},
                  [19] = {Title = "Agarthan Device", Desc = "Put the device in the marked active Pack-a-Punch. (%d/4)"},
                  [20] = {Title = "Golden Island - Be Ready", Desc = "The boss fight follows this step: get your loadout, perks and equipment ready. Then launch from the Sun Deck to the marked golden Pack-a-Punch, use the device, kill zombies."},
                  [21] = {Title = "Escort", Desc = "Stay by the marked device to escort it; kill zombies when it stops. Avoid lava."},
                  [22] = {Title = "Send-off", Desc = "Give the device to the Hermit's marked lift."},
                  [23] = {Title = "The End", Desc = "Watch the ending."},
                  [24] = {Title = "Power", Desc = "Turn on the marked power switches. (%d/3)"},
                  [25] = {Title = "Power", Desc = "Turn on the power at the marked switch on the Docks: Pack-a-Punch needs it."},
                  [26] = {Title = "SOS", Desc = "Hit the marked hidden SOS spots with snowballs. (%d/3 messages)"},
                  [27] = {Title = "Soup", Desc = "Pick up the marked ingredients. (%d/3)"},
                  [28] = {Title = "Soup", Desc = "Put the ingredients in at the marked spot."},
                  [29] = {Title = "Soup", Desc = "Hit the marked soup pot with a snowball."},
                  [30] = {Title = "Bells", Desc = "Listen to the Hermit's tune."},
                  [31] = {Title = "Bells", Desc = "Hit the marked bell, following the tune (a wrong bell starts over). (%d/%d)"},
                  [32] = {Title = "Bottles", Desc = "Pick up a bottle at the marked spot. (%d/%d)"},
                  [33] = {Title = "Bottles", Desc = "Walk the bottle into the marked beach water: no jumping, sprinting or sliding. (%d/%d)"},
                  [34] = {Title = "Targets", Desc = "Hit the marked start target with a snowball. (%d/3)"},
                  [35] = {Title = "Targets", Desc = "Snowball the marked targets before they drop. (%d/3)"},
                  [36] = {Title = "Brains", Desc = "Headshot zombies, then pick up the marked brains. (%d/%d)"},
                  [37] = {Title = "Offerings", Desc = "Listen to the Apothicon Blood: the next offering appears after it speaks. (%d/3)"},
                  [38] = {Title = "Dynamite", Desc = "Kill the marked dynamite zombie with snowballs, then pick up its dynamite. (%d/3)"},
                  [39] = {Title = "Dynamite", Desc = "Build the dynamite at a marked workbench and take it."},
                  [40] = {Title = "Seal of Duality", Desc = "Place the dynamite at the marked safe."},
                  [41] = {Title = "Seal of Duality", Desc = "Take the Seal of Duality from the blown safe."},
                  [42] = {Title = "Apothicon Blood", Desc = "Find the marked blood orbs: freeze one with a snowball, then shoot it. Do it twice to send it into the vessel. (%d/3)"},
                  [44] = {Title = "Ziplines", Desc = "Pick up the marked zipline cranks. (%d/2)"},
                  [45] = {Title = "Ziplines", Desc = "Put the crank on the marked zipline post."},
                  [46] = {Title = "Ziplines", Desc = "Hold use on the marked crank until the line is tight."},
                  [47] = {Title = "Ziplines", Desc = "Take the zipline handle from the Hermit's marked lift."},
                  [48] = {Title = "Power", Desc = "Ride the zipline up to the mountain base and turn on the marked power in Human Infusion. (3/3)"},
                  [49] = {Title = "Campfire", Desc = "Throw Samantha's Box into the marked campfire."},
                  [50] = {Title = "Campfire", Desc = "Listen to the story at the campfire."},
                  [51] = {Title = "Campfire", Desc = "Take the item back from the marked campfire."},
                  [52] = {Title = "Samantha's Box", Desc = "You need Samantha's Box: pick up the marked keycards. (%d/2)"},
                  [53] = {Title = "Samantha's Box", Desc = "Put the keycards in the marked machine in the Security Lobby."},
                  [54] = {Title = "Samantha's Box", Desc = "Wait for the marked keycard machine, then take the keycards back."},
                  [55] = {Title = "Samantha's Box", Desc = "Put the keycards in the marked vault slots in Human Infusion."},
                  [56] = {Title = "Samantha's Box", Desc = "Use the marked vault to start its lockdown (not during a special round)."},
                  [57] = {Title = "Samantha's Box", Desc = "Survive the vault lockdown."},
                  [58] = {Title = "Samantha's Box", Desc = "Take Samantha's Box from the marked vault."},
                  [59] = {Title = "Soapstones", Desc = "First the fire: place the soapstones at a marked spot, then use the marked lighthouse trap switch so its beam burns them."},
                  [60] = {Title = "Soapstones", Desc = "Then the ice: place the soapstones at the marked spot in Decontamination and run the freeze trap (marked switch) to the end."},
                  [61] = {Title = "Soapstones", Desc = "Pick the marked soapstones back up."},
                  [62] = {Title = "Soapstones", Desc = "Put the charged soapstones in an empty marked slot in Human Infusion. (%d/2)"},
                  [63] = {Title = "Fuse", Desc = "Get the Wunderwaffe DG from the marked Mystery Box."},
                  [64] = {Title = "Agarthan Device", Desc = "Survive the lighthouse lockdown, then take the device back from the Hermit's marked lift."},
                  [65] = {Title = "Agarthan Device", Desc = "Kill zombies near the device in the Pack-a-Punch until it's full, then take it back. (%d/4)"},
                  [66] = {Title = "Elemental Shard", Desc = "Use the marked fuse box to open the Lighthouse Station door."},
                  [67] = {Title = "Wunderwaffe DG", Desc = "The transformers need the Wunderwaffe DG: shoot down the marked icicle, then pick it up."},
                  [68] = {Title = "Wunderwaffe DG", Desc = "Put the icicle in the marked pot to melt it (not during the soup challenge)."},
                  [69] = {Title = "Wunderwaffe DG", Desc = "Take the key from the marked pot."},
                  [70] = {Title = "Wunderwaffe DG", Desc = "Open the marked safe with the key."},
                  [71] = {Title = "Wunderwaffe DG", Desc = "Kill zombies near the marked device to charge it. (%d/%d)"},
                  [72] = {Title = "Wunderwaffe DG", Desc = "Take the charged device from the marked safe."},
                  [73] = {Title = "Wunderwaffe DG", Desc = "Give the device to the Hermit's marked lift."},
                  [74] = {Title = "Wunderwaffe DG", Desc = "Take it back from the Hermit's marked lift."},
                  [75] = {Title = "Wunderwaffe DG", Desc = "Open the marked crate."},
                  [76] = {Title = "Wunderwaffe DG", Desc = "Take the Wunderwaffe DG from the marked crate."},
                  [77] = {Title = "Agarthan Device", Desc = "Wait for the lighthouse to move Pack-a-Punch to a spot that isn't charged yet. (%d/4)"},
                  [78] = {Title = "Send-off", Desc = "Go up to the Sun Deck on the ship: the Hermit rises, then a light carries the device away."},
                  [79] = {Title = "Send-off", Desc = "Take the marked device."},

                  -- NOTIFY
                  [999] = {Title = "Directed Mode Completed!", Desc = "Congratulations on completing Directed Mode!"},
            }
      end

      if CoD.BO4GetMap() == "Dead" then
            Objectives_Table = {
                  [0] = {Title = "", Desc = ""},

                  -- POWER
                  [1] = {Title = "Power", Desc = "Turn on the Power with the marked Sentinel Artifact on the Grand Staircase."},

                  -- SHIELD
                  [2] = {Title = "Shield", Desc = "Locate and collect all the marked shield parts to build the shield. (%d/%d)"},
                  [3] = {Title = "Shield", Desc = "Build the Shield at the marked crafting table."},

                  -- PAP
                  [4] = {Title = "Pack-a-Punch", Desc = "Break the jar on each marked Gazing Stone, then kill zombies near it. (%d/%d charged)"},
                  [5] = {Title = "Pack-a-Punch", Desc = "Gaze into the marked charged Gazing Stone to see a vision."},
                  [6] = {Title = "Vision: Nosferatu", Desc = "Kill the Nosferatu that appear in the marked area. Their key drops after."},
                  [7] = {Title = "Vision: Painting", Desc = "Interact under the marked Painting, then follow the ghost into its portal."},
                  [8] = {Title = "Vision: Clock", Desc = "Interact with the marked Clock, then survive in its area until the key appears."},
                  [9] = {Title = "Vision: Trophy", Desc = "Interact with the marked Trophy, then follow the ghost into its portal."},
                  [10] = {Title = "Pack-a-Punch", Desc = "Pick up the marked key."},
                  [11] = {Title = "Pack-a-Punch", Desc = "Place your keys in the marked Forest gate. (%d/%d placed)"},

                  -- ALISTAIR'S FOLLY
                  [13] = {Title = "Alistair's Folly", Desc = "Turn each Library case lock to match its marked symbol, then use the case. (%d/%d right)"},
                  [14] = {Title = "Alistair's Folly", Desc = "Take Alistair's Folly from the marked case."},

                  -- SILVER BULLETS
                  [15] = {Title = "Silver Bullets", Desc = "Collect the marked silver parts. (%d/%d)"},
                  [16] = {Title = "Silver Bullets", Desc = "Melt the silver at the marked workbench."},
                  [17] = {Title = "Silver Bullets", Desc = "Collect the marked parts for the bullets. (%d/%d)"},
                  [18] = {Title = "Silver Bullets", Desc = "Craft the Silver Bullets at the marked workbench."},
                  [19] = {Title = "Silver Bullets", Desc = "Load Silver Bullets into one of your weapons at the marked bench."},

                  -- WEREWOLF
                  [20] = {Title = "Werewolf", Desc = "Kill a marked Werewolf with a Silver Bullets weapon."},
                  [21] = {Title = "Werewolf", Desc = "Pick up the marked Werewolf Chaos Material."},
                  [22] = {Title = "Prima Materia", Desc = "Put the Chaos Material in the marked machine in the Greenhouse Lab."},
                  [23] = {Title = "Prima Materia", Desc = "Wait for the machine, then pick up the marked Prima Materia."},

                  -- CHAOS THEORY
                  [24] = {Title = "Chaos Theory", Desc = "Shield bash the marked bookcase in the Library."},
                  [25] = {Title = "Chaos Theory", Desc = "Pick up the marked weapon frame."},
                  [26] = {Title = "Chaos Theory", Desc = "Craft Chaos Theory at the marked workbench while you hold Alistair's Folly."},

                  -- ANNIHILATOR
                  [27] = {Title = "The Bat", Desc = "Shoot the marked lit lantern with Chaos Theory, then each next one before it goes out."},
                  [28] = {Title = "The Bat", Desc = "Shoot down the marked Bat with Chaos Theory."},
                  [29] = {Title = "The Bat", Desc = "Pick up the marked Bat Chaos Material."},
                  [30] = {Title = "The Crimson Nosferatu", Desc = "Kill Nosferatu with CHARGED Chaos Theory shots, collect the marked Bile. (%d/%d)"},
                  [31] = {Title = "The Crimson Nosferatu", Desc = "Interact with the marked glowing grave to summon the Crimson Nosferatu."},
                  [32] = {Title = "The Crimson Nosferatu", Desc = "Kill the marked Crimson Nosferatu and survive its horde."},
                  [33] = {Title = "The Crimson Nosferatu", Desc = "Pick up the marked Nosferatu Chaos Material."},
                  [34] = {Title = "Prima Materia", Desc = "Put each Chaos Material in the marked machine, take its Prima Materia. (%d/%d)"},
                  [35] = {Title = "Annihilator", Desc = "In the Forest, hit a zombie with a CHARGED Chaos Theory shot near the marked dirt pile."},
                  [36] = {Title = "Annihilator", Desc = "Pick up the marked part."},
                  [37] = {Title = "Annihilator", Desc = "Craft the Annihilator at the marked workbench while you hold Chaos Theory."},

                  -- MAIN QUEST
                  -- THE EFFIGY (CEMETERY STONE)
                  [38] = {Title = "The Effigy", Desc = "Gaze into the marked Gazing Stone in the Wine Cellar."},
                  [39] = {Title = "The Effigy", Desc = "Shoot the marked branches, then hold interact on each fallen one. (%d/%d)"},
                  [40] = {Title = "The Effigy", Desc = "The chosen player interacts with their marked grave (1912)."},
                  [41] = {Title = "The Effigy", Desc = "Fire a CHARGED Annihilator shot (forced to the FIRE element now) at the marked spot; the chosen player uses the Scarecrow."},
                  [42] = {Title = "The Effigy", Desc = "Fire a CHARGED FIRE Annihilator shot at the marked spot now. (Solo: wait a moment.)"},
                  [43] = {Title = "The Effigy", Desc = "Spirit world: the ghost waits at one of the marked spots. Go there."},
                  [66] = {Title = "The Effigy", Desc = "Follow the marked ghost, then interact with the marked Stone where she stops."},
                  [75] = {Title = "The Effigy", Desc = "The spirit player interacts with the marked Stone where the ghost vanished."},
                  [44] = {Title = "The Effigy", Desc = "When ready, all players hold interact on the marked Stone to start the defence."},
                  [45] = {Title = "The Effigy", Desc = "Survive the Cemetery defence."},
                  [46] = {Title = "The Effigy", Desc = "Pick up the marked Stone."},

                  -- THE TELESCOPE (GREENHOUSE STONE)
                  [47] = {Title = "The Telescope", Desc = "Gaze into the marked Gazing Stone in the Library."},
                  [48] = {Title = "The Telescope", Desc = "All players shoot the marked Mausoleum device at once with Silver Bullets."},
                  [49] = {Title = "The Telescope", Desc = "Turn the marked ring wheels until the light passes the crystal. (%d/%d aligned)"},
                  [67] = {Title = "The Telescope", Desc = "Aim at the RIGHT side of the marked wheel and use it %d more time(s)."},
                  [68] = {Title = "The Telescope", Desc = "Aim at the LEFT side of the marked wheel and use it %d more time(s)."},
                  [50] = {Title = "The Telescope", Desc = "Dial the marked signs into the marked wheel in their number order (code in chat - knife to enter a symbol)."},
                  [51] = {Title = "The Telescope", Desc = "Hold interact on the marked crank until the dome opens, then shield bash the lock."},
                  [52] = {Title = "The Telescope", Desc = "Charge your Shield in the marked Werewolfer trap, then all bash the marked telescope."},
                  [53] = {Title = "The Telescope", Desc = "Walk under the telescope, then all players hold interact on the marked Stone."},
                  [54] = {Title = "The Telescope", Desc = "Survive the Greenhouse defence."},
                  [55] = {Title = "The Telescope", Desc = "Pick up the marked Stone."},

                  -- THE KNIGHTS (FOREST STONE)
                  [56] = {Title = "The Knights", Desc = "Gaze into the marked Gazing Stone in the Main Hall."},
                  [57] = {Title = "The Knights", Desc = "With blue fire on your Shield, bash the marked fireplace. (%d/%d sets)"},
                  [69] = {Title = "The Knights", Desc = "Pick up a marked Energy Core for a Fire Trap."},
                  [70] = {Title = "The Knights", Desc = "Place the Energy Core in the marked Fire Trap."},
                  [71] = {Title = "The Knights", Desc = "Turn on the marked Fire Trap."},
                  [72] = {Title = "The Knights", Desc = "Hit the burning Fire Trap with a CHARGED Annihilator shot, then walk through it with your Shield."},
                  [73] = {Title = "Final Showdown", Desc = "Survive until the Werewolf comes back. (Phase 2/3)"},
                  [74] = {Title = "The Knights", Desc = "Pick up the marked gem."},
                  [58] = {Title = "The Knights", Desc = "Use the marked knight statues, then lead each spirit to its marked spot. (%d/%d)"},
                  [59] = {Title = "The Knights", Desc = "Kill zombies near the marked knights until all are linked. (%d/%d)"},
                  [60] = {Title = "The Knights", Desc = "Kill a marked Werewolf inside the triangle formed by the knights."},
                  [61] = {Title = "The Knights", Desc = "When ready, all players hold interact on the marked Stone to start the defence."},
                  [62] = {Title = "The Knights", Desc = "Survive the Forest defence."},
                  [63] = {Title = "The Knights", Desc = "Pick up the marked Stone."},

                  -- BOSS FIGHT
                  [64] = {Title = "Final Showdown", Desc = "When ready for the boss, all players hold interact on the marked Forest door."},
                  [65] = {Title = "Final Showdown", Desc = "Use the marked statues (number = uses) to face the green sigil, hit the Werewolf on it. (Phase %d/%d)"},

                  -- NOTIFY
                  [999] = {Title = "Directed Mode Completed!", Desc = "Congratulations on completing Directed Mode!"},
            }
      end

      -- bo7 quest tracker and splash
      local BY = -70
      local SY = BY - 185

      local Root = BO7Group( self )
      self.BO7Root = Root

      local Tracker = BO7Group( Root, 0 )
      self.Tracker = Tracker
      local t = {}
      self.TrackerParts = t
      local NY = BY - 24
      -- crescent centre
      local CY = NY
      local TY = CY + 8
      t.shade = BO7Image( Tracker, @"enh_bo7dm_quest_shade", 18, 450, NY, NY + 175, 0x000000, 0.55 )
      t.crescent = BO7Image( Tracker, @"enh_bo7dm_quest_crescent", -25, 61, NY - 43, NY + 43 )
      t.backer = BO7Image( Tracker, @"enh_bo7dm_quest_backer", 18, 450, NY, NY + 175, 0xFFFFFF, 0.75, true )
      t.backerglow = BO7Image( Tracker, @"enh_bo7dm_quest_backer", 18, 450, NY, NY + 175, 0xFFFFFF, 0.25, true )
      t.icon = BO7Image( Tracker, @"enh_bo7dm_quest_icon", -18.55, 54.55, NY - 36.55, NY + 36.55 )
      t.content = BO7Group( Tracker )
      -- step lines
      t.lines = {}
      for i = 1, BO7_LINES do
            local top = TY + ( i - 1 ) * BO7_LINE
            t.lines[i] = BO7ShadowText( t.content, 72, 440, top, top + BO7_LINE, @"lui_alignment_left", 0xE6E6E6 )
            t.lines[i]:setTTF( BO7_FONT_BLACK )
            t.lines[i].Shadow:setTTF( BO7_FONT_BLACK )
      end
      -- progress row
      t.progress = BO7Group( t.content, 0 )
      t.label = BO7ShadowText( t.progress, 72, 300, TY, TY + BO7_LINE, @"lui_alignment_left", 0xFFFFFF )
      t.count = BO7ShadowText( t.progress, 300, 380, TY, TY + BO7_LINE, @"lui_alignment_right", 0xFFFFFF )
      t.track = BO7Image( t.progress, nil, 72, 380, TY + 26, TY + 33, 0xFFFFFF, 0.25 )
      t.fill = BO7Image( t.progress, @"enh_bo7dm_progress_fill", 72, 380, TY + 26, TY + 33, 0xFFFFFF, 1 )
      BO7Wipe( t.fill )
      for _, el in ipairs( { t.label, t.count } ) do
            el:setTTF( BO7_FONT_BLACK )
            el.Shadow:setTTF( BO7_FONT_BLACK )
      end
      BO7SetText( t.label, "Progress:" )
      -- header
      t.header = BO7Image( Tracker, @"enh_bo7dm_quest_header", 19.5, 498.5, CY - 47, CY + 1 )
      t.namebox = BO7Group( Tracker )
      -- name
      t.name = BO7ShadowText( t.namebox, 72, 440, CY - 34.5, CY - 13.5, @"lui_alignment_left", 0xFFFFFF, 3.5 )
      t.name:setTTF( BO7_FONT_BLACK )
      t.name.Shadow:setTTF( BO7_FONT_BLACK )

      -- splash
      local Splash = BO7Group( Root, 0 )
      local s = {}
      self.SplashParts = s
      s.bar = BO7Group( Splash, 0 )
      s.glow = BO7Image( s.bar, @"enh_bo7dm_splash_glow", 30, 448, SY + 30, SY + 100, 0xFFB58D, 0.35, true )
      s.backer = BO7Image( s.bar, @"enh_bo7dm_splash_backer", 38, 440, SY + 39, SY + 91, 0x1A1412, 0.85 )
      s.border = BO7Image( s.bar, @"enh_bo7dm_splash_border", 38, 440, SY + 39, SY + 91, 0xFFB58D, 0.7, true )
      s.label = BO7ShadowText( s.bar, 81, 440, SY + 51, SY + 77, @"lui_alignment_left", 0xFFFFFF, 1.5, 0xFFB58D )
      s.label:setTTF( BO7_FONT_BLACK )
      s.label.Shadow:setTTF( BO7_FONT_BLACK )
      s.frame = BO7Image( Splash, @"enh_bo7dm_quest_frame", -8, 72, SY + 24, SY + 104 )
      s.icon = BO7Image( Splash, @"enh_bo7dm_icon_objective", -8, 72, SY + 24, SY + 104 )

      -- splash queue
      local queue = {}
      local playing = false
      local function NextSplash()
            local kind = table.remove( queue, 1 )
            if not kind then
                  playing = false
                  return
            end
            playing = true
            local k = BO7_SPLASH[kind]
            s.frame:setImage( RegisterImage( k.frame ) )
            s.icon:setImage( RegisterImage( k.icon ) )
            BO7SetText( s.label, k.label )
            BO7RGB( s.border, k.tint )
            BO7RGB( s.glow, k.tint )
            BO7RGB( s.label.Shadow, k.tint )
            Engine[@"playsound"]( k.sound )
            for _, el in ipairs( { s.frame, s.icon } ) do
                  el:setScale( 0.4, 0.4 )
                  BO7Tween( el, { { 250, { scale = 1.12 } }, { 150, { scale = 1 } } } )
            end
            s.bar:setAlpha( 0 )
            BO7Tween( s.bar, { { 200, { alpha = 0 } }, { 400, { alpha = 1 } } } )
            -- splash in the tracker's place
            local dy = BO7Y( 117 )
            Splash:setTopBottom( 0, 1, dy, dy )
            BO7Tween( Tracker, { { 250, { alpha = 0 } } } )
            Splash:setAlpha( 0 )
            BO7Tween( Splash, { { 250, { alpha = 1 } }, { k.fadein + 1900, { alpha = 1 } }, { 700, { alpha = 0 } } }, function ()
                  if #queue == 0 and self.IsShowingDirectedObjective then
                        BO7Tween( Tracker, { { 500, { alpha = 1 } } } )
                  end
                  NextSplash()
            end )
      end
      local function QueueSplash( kind )
            if queue[#queue] == kind then
                  return
            end
            table.insert( queue, kind )
            while #queue > 3 do
                  table.remove( queue, 1 )
            end
            if not playing then
                  NextSplash()
            end
      end

      local function ShowTracker( on )
            if self.IsShowingDirectedObjective == on then
                  return
            end
            self.IsShowingDirectedObjective = on
            BO7Tween( Tracker, { { 500, { alpha = on and 1 or 0 } } } )
      end

      -- step shown
      local function SetProgress( num, max )
            if max and max > 0 then
                  BO7SetText( t.count, ( num or 0 ) .. " / " .. max )
                  t.fill:beginAnimation( 400 )
                  t.fill:setShaderVector( 0, math.max( 0, math.min( 1, ( num or 0 ) / max ) ), 0, 0, 0 )
                  t.progress:setAlpha( 1 )
            else
                  t.progress:setAlpha( 0 )
            end
      end
      -- step lines, progress under them
      local function SetDesc( desc )
            local lines = BO7Wrap( desc or "", BO7_LINE, BO7_WRAP )
            for i = 1, BO7_LINES do
                  BO7SetText( t.lines[i], lines[i] or "" )
            end
            local dy = math.max( 1, #lines ) * BO7_LINE + 4
            t.progress:setTopBottom( 0, 1, BO7Y( dy ), BO7Y( dy ) )
      end
      local function ApplyText()
            BO7SetText( t.name, string.upper( self.ShownTitle or "" ) )
            SetDesc( self.ShownDesc )
            SetProgress( self.ShownNum, self.ShownMax )
      end
      local function SetStep( title, desc, num, max, fade )
            self.ShownTitle, self.ShownDesc, self.ShownNum, self.ShownMax = title, desc, num, max
            if not fade then
                  ApplyText()
                  return
            end
            for _, el in ipairs( { t.content, t.namebox } ) do
                  BO7Tween( el, { { 150, { alpha = 0 } } }, function ()
                        ApplyText()
                        BO7Tween( el, { { 350, { alpha = 1 } } } )
                  end )
            end
      end

      local function StepText( id, num, max )
            local entry = Objectives_Table[id] or {}
            local titleText = entry.Title or ""
            local descText = entry.Desc or ""
            -- Replace %d with the counts if it has them
            if string.find( descText, "%%d" ) then
                  descText = string.format( descText, num or 0, max or 0 )
            end
            -- count goes on the progress row
            local a, b = string.match( descText, "%((%d+)/(%d+)%)%s*$" )
            if a then
                  descText = string.gsub( descText, "%s*%(%d+/%d+%)%s*$", "" )
                  if not max or max == 0 then
                        num, max = tonumber( a ), tonumber( b )
                  end
            end
            return titleText, descText, num, max
      end

      self.IsShowingDirectedObjective = false
      self.SeenObjective = {}
      self:subscribeToGlobalModel( f1_arg1, "PerController", "scriptNotify", function ( model )
            if CoD.ModelUtility.IsParamModelEqualToHashString( model, @"enhancement_directed_objective" ) then
                  local scriptData = CoD.GetScriptNotifyData( model )
                  local ObjectiveID = scriptData[1]
                  local now = Engine[@"milliseconds"]()

                  if ObjectiveID == 1000 then
                        if CoD.ZmNotifBGBContainerFactory ~= nil then
                              CoD.ZmNotifBGBContainerFactory:appendNotification( {
                                    clip = "TextandImageBGB",
                                    title = Engine[@"hash_4F9F1239CFD921FE"]( @"shield/directed_mode_ingame" ),
                                    description = Engine[@"hash_4F9F1239CFD921FE"]( @"shield/directed_mode_desc_ingame" ),
                                    bgbImage = RegisterImage( @"directed_image" )
                              } )
                        end

                        self.CurrentObjective = 1000
                        SetStep( "Directed Mode", "Complete the objectives shown on the screen to progress through the main quest.", nil, nil, false )
                        ShowTracker( true )
                        return
                  end

                  if ObjectiveID == 1001 then
                        ShowTracker( false )
                        return
                  end

                  local num, max = scriptData[2], scriptData[3]
                  local titleText, descText, shownNum, shownMax = StepText( ObjectiveID, num, max )
                  local prev = self.CurrentObjective

                  if num == nil then
                        -- new step
                        if ObjectiveID == prev then
                              return
                        end
                        self.CurrentObjective = ObjectiveID
                        self.ObjectiveSince = now
                        local seen = self.SeenObjective[ObjectiveID]
                        self.SeenObjective[ObjectiveID] = now
                        SetStep( titleText, descText, shownNum, shownMax, prev ~= nil )
                        ShowTracker( true )
                        -- new objective splash only
                        if ObjectiveID ~= 999 and ( seen == nil or now - seen >= 20000 ) then
                              QueueSplash( "start" )
                        end
                        return
                  end

                  -- count update
                  self.CurrentObjective = ObjectiveID
                  self.ShownTitle, self.ShownDesc, self.ShownNum, self.ShownMax = titleText, descText, shownNum, shownMax
                  SetDesc( descText )
                  SetProgress( shownNum, shownMax )
                  ShowTracker( true )
            end
      end )

      -------------------------------------

      self:mergeStateConditions( {
		{
			stateName = "Hidden",
			condition = function ( menu, element, event )
				local f12_local0 = Engine[@"isvisibilitybitset"]( f1_arg1, Enum[@"uivisibilitybit"][@"bit_demo_all_game_hud_hidden"] )
				if not f12_local0 then
					f12_local0 = Engine[@"isvisibilitybitset"]( f1_arg1, Enum[@"uivisibilitybit"][@"bit_demo_camera_mode_moviecam"] )
					if not f12_local0 then
						f12_local0 = Engine[@"isvisibilitybitset"]( f1_arg1, Enum[@"uivisibilitybit"][@"bit_emp_active"] )
						if not f12_local0 then
							f12_local0 = Engine[@"isvisibilitybitset"]( f1_arg1, Enum[@"uivisibilitybit"][@"bit_game_ended"] )
							if not f12_local0 then
								if Engine[@"isvisibilitybitset"]( f1_arg1, Enum[@"uivisibilitybit"][@"bit_hud_visible"] ) then
									f12_local0 = Engine[@"isvisibilitybitset"]( f1_arg1, Enum[@"uivisibilitybit"][@"bit_in_guided_missile"] )
									if not f12_local0 then
										f12_local0 = Engine[@"isvisibilitybitset"]( f1_arg1, Enum[@"uivisibilitybit"][@"bit_in_remote_killstreak_static"] )
										if not f12_local0 then
											f12_local0 = Engine[@"isvisibilitybitset"]( f1_arg1, Enum[@"uivisibilitybit"][@"bit_in_vehicle"] )
											if not f12_local0 then
												f12_local0 = Engine[@"isvisibilitybitset"]( f1_arg1, Enum[@"uivisibilitybit"][@"bit_is_flash_banged"] )
												if not f12_local0 then
													f12_local0 = Engine[@"isvisibilitybitset"]( f1_arg1, Enum[@"uivisibilitybit"][@"bit_is_scoped"] )
													if not f12_local0 then
														f12_local0 = Engine[@"isvisibilitybitset"]( f1_arg1, Enum[@"uivisibilitybit"][@"bit_scoreboard_open"] )
														if not f12_local0 then
															f12_local0 = Engine[@"isvisibilitybitset"]( f1_arg1, Enum[@"uivisibilitybit"][@"bit_ui_active"] )
														end
													end
												end
											end
										end
									end
								else
									f12_local0 = true
								end
							end
						end
					end
				end
				return f12_local0
			end
		}
	} )
      
      local f1_local12 = self
	local f1_local13 = self.subscribeToModel
	local f1_local14 = Engine[@"getmodelforcontroller"]( f1_arg1 )
	f1_local13( f1_local12, f1_local14["UIVisibilityBit." .. Enum[@"uivisibilitybit"][@"bit_demo_all_game_hud_hidden"]], function ( f13_arg0 )
		f1_arg0:updateElementState( self, {
			name = "model_validation",
			menu = f1_arg0,
			controller = f1_arg1,
			modelValue = f13_arg0:get(),
			modelName = "UIVisibilityBit." .. Enum[@"uivisibilitybit"][@"bit_demo_all_game_hud_hidden"]
		} )
	end, false )
	f1_local12 = self
	f1_local13 = self.subscribeToModel
	f1_local14 = Engine[@"getmodelforcontroller"]( f1_arg1 )
	f1_local13( f1_local12, f1_local14["UIVisibilityBit." .. Enum[@"uivisibilitybit"][@"bit_demo_camera_mode_moviecam"]], function ( f14_arg0 )
		f1_arg0:updateElementState( self, {
			name = "model_validation",
			menu = f1_arg0,
			controller = f1_arg1,
			modelValue = f14_arg0:get(),
			modelName = "UIVisibilityBit." .. Enum[@"uivisibilitybit"][@"bit_demo_camera_mode_moviecam"]
		} )
	end, false )
	f1_local12 = self
	f1_local13 = self.subscribeToModel
	f1_local14 = Engine[@"getmodelforcontroller"]( f1_arg1 )
	f1_local13( f1_local12, f1_local14["UIVisibilityBit." .. Enum[@"uivisibilitybit"][@"bit_emp_active"]], function ( f15_arg0 )
		f1_arg0:updateElementState( self, {
			name = "model_validation",
			menu = f1_arg0,
			controller = f1_arg1,
			modelValue = f15_arg0:get(),
			modelName = "UIVisibilityBit." .. Enum[@"uivisibilitybit"][@"bit_emp_active"]
		} )
	end, false )
	f1_local12 = self
	f1_local13 = self.subscribeToModel
	f1_local14 = Engine[@"getmodelforcontroller"]( f1_arg1 )
	f1_local13( f1_local12, f1_local14["UIVisibilityBit." .. Enum[@"uivisibilitybit"][@"bit_game_ended"]], function ( f16_arg0 )
		f1_arg0:updateElementState( self, {
			name = "model_validation",
			menu = f1_arg0,
			controller = f1_arg1,
			modelValue = f16_arg0:get(),
			modelName = "UIVisibilityBit." .. Enum[@"uivisibilitybit"][@"bit_game_ended"]
		} )
	end, false )
	f1_local12 = self
	f1_local13 = self.subscribeToModel
	f1_local14 = Engine[@"getmodelforcontroller"]( f1_arg1 )
	f1_local13( f1_local12, f1_local14["UIVisibilityBit." .. Enum[@"uivisibilitybit"][@"bit_hud_visible"]], function ( f17_arg0 )
		f1_arg0:updateElementState( self, {
			name = "model_validation",
			menu = f1_arg0,
			controller = f1_arg1,
			modelValue = f17_arg0:get(),
			modelName = "UIVisibilityBit." .. Enum[@"uivisibilitybit"][@"bit_hud_visible"]
		} )
	end, false )
	f1_local12 = self
	f1_local13 = self.subscribeToModel
	f1_local14 = Engine[@"getmodelforcontroller"]( f1_arg1 )
	f1_local13( f1_local12, f1_local14["UIVisibilityBit." .. Enum[@"uivisibilitybit"][@"bit_in_guided_missile"]], function ( f18_arg0 )
		f1_arg0:updateElementState( self, {
			name = "model_validation",
			menu = f1_arg0,
			controller = f1_arg1,
			modelValue = f18_arg0:get(),
			modelName = "UIVisibilityBit." .. Enum[@"uivisibilitybit"][@"bit_in_guided_missile"]
		} )
	end, false )
	f1_local12 = self
	f1_local13 = self.subscribeToModel
	f1_local14 = Engine[@"getmodelforcontroller"]( f1_arg1 )
	f1_local13( f1_local12, f1_local14["UIVisibilityBit." .. Enum[@"uivisibilitybit"][@"bit_in_remote_killstreak_static"]], function ( f19_arg0 )
		f1_arg0:updateElementState( self, {
			name = "model_validation",
			menu = f1_arg0,
			controller = f1_arg1,
			modelValue = f19_arg0:get(),
			modelName = "UIVisibilityBit." .. Enum[@"uivisibilitybit"][@"bit_in_remote_killstreak_static"]
		} )
	end, false )
	f1_local12 = self
	f1_local13 = self.subscribeToModel
	f1_local14 = Engine[@"getmodelforcontroller"]( f1_arg1 )
	f1_local13( f1_local12, f1_local14["UIVisibilityBit." .. Enum[@"uivisibilitybit"][@"bit_in_vehicle"]], function ( f20_arg0 )
		f1_arg0:updateElementState( self, {
			name = "model_validation",
			menu = f1_arg0,
			controller = f1_arg1,
			modelValue = f20_arg0:get(),
			modelName = "UIVisibilityBit." .. Enum[@"uivisibilitybit"][@"bit_in_vehicle"]
		} )
	end, false )
	f1_local12 = self
	f1_local13 = self.subscribeToModel
	f1_local14 = Engine[@"getmodelforcontroller"]( f1_arg1 )
	f1_local13( f1_local12, f1_local14["UIVisibilityBit." .. Enum[@"uivisibilitybit"][@"bit_is_flash_banged"]], function ( f21_arg0 )
		f1_arg0:updateElementState( self, {
			name = "model_validation",
			menu = f1_arg0,
			controller = f1_arg1,
			modelValue = f21_arg0:get(),
			modelName = "UIVisibilityBit." .. Enum[@"uivisibilitybit"][@"bit_is_flash_banged"]
		} )
	end, false )
	f1_local12 = self
	f1_local13 = self.subscribeToModel
	f1_local14 = Engine[@"getmodelforcontroller"]( f1_arg1 )
	f1_local13( f1_local12, f1_local14["UIVisibilityBit." .. Enum[@"uivisibilitybit"][@"bit_is_scoped"]], function ( f22_arg0 )
		f1_arg0:updateElementState( self, {
			name = "model_validation",
			menu = f1_arg0,
			controller = f1_arg1,
			modelValue = f22_arg0:get(),
			modelName = "UIVisibilityBit." .. Enum[@"uivisibilitybit"][@"bit_is_scoped"]
		} )
	end, false )
	f1_local12 = self
	f1_local13 = self.subscribeToModel
	f1_local14 = Engine[@"getmodelforcontroller"]( f1_arg1 )
	f1_local13( f1_local12, f1_local14["UIVisibilityBit." .. Enum[@"uivisibilitybit"][@"bit_scoreboard_open"]], function ( f23_arg0 )
		f1_arg0:updateElementState( self, {
			name = "model_validation",
			menu = f1_arg0,
			controller = f1_arg1,
			modelValue = f23_arg0:get(),
			modelName = "UIVisibilityBit." .. Enum[@"uivisibilitybit"][@"bit_scoreboard_open"]
		} )
	end, false )
	f1_local12 = self
	f1_local13 = self.subscribeToModel
	f1_local14 = Engine[@"getmodelforcontroller"]( f1_arg1 )
	f1_local13( f1_local12, f1_local14["UIVisibilityBit." .. Enum[@"uivisibilitybit"][@"bit_ui_active"]], function ( f24_arg0 )
		f1_arg0:updateElementState( self, {
			name = "model_validation",
			menu = f1_arg0,
			controller = f1_arg1,
			modelValue = f24_arg0:get(),
			modelName = "UIVisibilityBit." .. Enum[@"uivisibilitybit"][@"bit_ui_active"]
		} )
	end, false )

      LUI.OverrideFunction_CallOriginalSecond( self, "close", self.__onClose )

      if PostLoadFunc then
		PostLoadFunc( self, f1_arg1, f1_arg0 )
	end
	
	return self
end

CoD.DirectedModeObjective.__resetProperties = function ( f16_arg0 )
      f16_arg0.BO7Root:setAlpha( 1 )
end

CoD.DirectedModeObjective.__clipsPerState = {

	DefaultState = {
		DefaultClip = function ( f17_arg0, f17_arg1 )
			f17_arg0:__resetProperties()
			f17_arg0:setupElementClipCounter( 0 )
		end,

            Hidden = function ( f18_arg0, f18_arg1 )
			f18_arg0:__resetProperties()
			f18_arg0:setupElementClipCounter( 1 )
			f18_arg0.BO7Root:setAlpha( 0 )
		end
	},

	Hidden = {
		DefaultClip = function ( f18_arg0, f18_arg1 )
			f18_arg0:__resetProperties()
			f18_arg0:setupElementClipCounter( 1 )
			f18_arg0.BO7Root:setAlpha( 0 )
		end
	}

}

CoD.DirectedModeObjective.__onClose = function ( f19_arg0 )
	f19_arg0.BO7Root:close()
end
