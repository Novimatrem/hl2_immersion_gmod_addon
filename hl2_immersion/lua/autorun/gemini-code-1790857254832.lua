--[[
    Addon: True Half-Life 2 Experience
    File: lua/autorun/sh_hl2_mode.lua
    Description: Aggressively converts Garry's Mod back into standard Half-Life 2. 
    Strips all Sandbox tools, enforces HL2 movement/damage, and hides GMod UI.
]]--

if SERVER then
    -- 1. Realistic Engine Parameters
    -- Enforces true HL2 fall damage (10 damage per ~100 units fallen, instead of flat 10)
    RunConsoleCommand("mp_falldamage", "1")
    -- Sets weapon deploy speed to normal HL2 speed rather than GMod's fast deploy
    RunConsoleCommand("sv_defaultdeployspeed", "1")

    -- 2. Disable All Sandbox Spawning
    local function BlockSandbox() return false end
    
    local blockHooks = {
        "PlayerSpawnObject", "PlayerSpawnNPC", "PlayerSpawnVehicle",
        "PlayerSpawnSWEP", "PlayerSpawnSENT", "PlayerSpawnProp",
        "PlayerSpawnRagdoll", "PlayerSpawnEffect", "PlayerGiveSWEP"
    }
    
    for _, hookName in ipairs(blockHooks) do
        hook.Add(hookName, "HL2Mode_Block_" .. hookName, BlockSandbox)
    end

    -- 3. Disable Noclip
    hook.Add("PlayerNoClip", "HL2Mode_DisableNoclip", BlockSandbox)

    -- 4. Authentic Loadout
    hook.Add("PlayerLoadout", "HL2Mode_StrictLoadout", function(ply)
        -- Returning 'true' overrides the GMod sandbox default loadout.
        -- Players will no longer spawn with the Physgun, Toolgun, or Camera.
        -- Instead, they will only get weapons given to them by the map itself 
        -- (via game_player_equip or item_suit entities), just like in HL2.
        return true 
    end)

    -- 5. Authentic Movement & Player State
    hook.Add("PlayerSpawn", "HL2Mode_PlayerSpawn", function(ply)
        -- Exact Half-Life 2 movement speeds
        ply:SetWalkSpeed(150)
        ply:SetRunSpeed(320)
        ply:SetJumpPower(160)
        
        ply:SetMaxHealth(100)
        ply:AllowFlashlight(true)
        
        -- Gordon Freeman does not have a native player model. 
        -- We assign a standard HL2 rebel so player shadows and reflections look immersive.
        ply:SetModel("models/player/group01/male_07.mdl")
        ply:SetupHands()
    end)

    -- 6. Disable multiplayer player-collision (HL2 maps aren't built for player blocking)
    hook.Add("ShouldCollide", "HL2Mode_PlayerCollision", function(ent1, ent2)
        if ent1:IsPlayer() and ent2:IsPlayer() then
            return false
        end
    end)
end

if CLIENT then
    -- 1. Block GMod Menus
    -- Completely disables the 'Q' (Spawn) and 'C' (Context) menus.
    hook.Add("OnSpawnMenuOpen", "HL2Mode_BlockSpawnMenu", function() return false end)
    hook.Add("OnContextMenuOpen", "HL2Mode_BlockContextMenu", function() return false end)

    -- 2. Hide GMod-specific HUD Elements
    local hiddenHUD = {
        ["CHudGMod"] = true,               -- Sandbox UI hints (bottom right)
        ["CHudHintDisplay"] = true,        -- Tool/Map hints
        ["CHudCamera"] = true,             -- Gmod camera overlay
    }
    
    hook.Add("HUDShouldDraw", "HL2Mode_HideHUD", function(name)
        if hiddenHUD[name] then return false end
    end)

    -- 3. Disable Multiplayer Killfeed
    -- Half-Life 2 does not have a top-right killfeed when things die.
    hook.Add("DrawDeathNotice", "HL2Mode_HideKillfeed", function()
        return false
    end)

    -- 4. Disable Player Hover Names
    -- Removes the green player names that appear on your crosshair when looking at someone.
    hook.Add("HUDDrawTargetID", "HL2Mode_HideTargetID", function()
        return false
    end)
end