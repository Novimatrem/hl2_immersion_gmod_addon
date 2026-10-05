--[[
    Addon: True Half-Life 2 Experience
    File: lua/autorun/sh_hl2_mode.lua
    Description: Aggressively converts Garry's Mod back into standard Half-Life 2. 
    Strips all Sandbox tools, enforces HL2 movement/damage, and hides GMod UI.
    Now includes a toggle command: 'hl2_mode_enabled 1/0' (Defaults to 0 / Off)
]]--

-- Create a shared ConVar to toggle the mode. 
-- FCVAR_REPLICATED ensures the server tells connected clients whether the mode is on or off.
local hl2_mode = CreateConVar("hl2_mode_enabled", "0", {FCVAR_REPLICATED, FCVAR_ARCHIVE, FCVAR_NOTIFY}, "Toggles True Half-Life 2 Experience (1 = On, 0 = Off)")

if SERVER then
    -- 1. Realistic Engine Parameters
    -- Listen for toggle changes so we can dynamically update global server convars
    cvars.AddChangeCallback("hl2_mode_enabled", function(convar_name, value_old, value_new)
        if tonumber(value_new) >= 1 then
            -- Enforces true HL2 fall damage
            RunConsoleCommand("mp_falldamage", "1")
            -- Sets weapon deploy speed to normal HL2 speed
            RunConsoleCommand("sv_defaultdeployspeed", "1")
        else
            -- Revert to standard GMod defaults
            RunConsoleCommand("mp_falldamage", "0")
            RunConsoleCommand("sv_defaultdeployspeed", "4")
        end
    end)

    -- 2. Disable All Sandbox Spawning
    local function BlockSandbox() 
        if hl2_mode:GetBool() then return false end 
    end
    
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
        if hl2_mode:GetBool() then
            -- Returning 'true' overrides the GMod sandbox default loadout.
            -- Players will no longer spawn with the Physgun, Toolgun, or Camera.
            return true 
        end
    end)

    -- 5. Authentic Movement & Player State
    hook.Add("PlayerSpawn", "HL2Mode_PlayerSpawn", function(ply)
        if not hl2_mode:GetBool() then return end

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
        if hl2_mode:GetBool() and ent1:IsPlayer() and ent2:IsPlayer() then
            return false
        end
    end)
end

if CLIENT then
    -- 1. Block GMod Menus
    -- Completely disables the 'Q' (Spawn) and 'C' (Context) menus.
    hook.Add("OnSpawnMenuOpen", "HL2Mode_BlockSpawnMenu", function() 
        if hl2_mode:GetBool() then return false end 
    end)
    hook.Add("OnContextMenuOpen", "HL2Mode_BlockContextMenu", function() 
        if hl2_mode:GetBool() then return false end 
    end)

    -- 2. Hide GMod-specific HUD Elements
    local hiddenHUD = {
        ["CHudGMod"] = true,               -- Sandbox UI hints (bottom right)
        ["CHudHintDisplay"] = true,        -- Tool/Map hints
        ["CHudCamera"] = true,             -- Gmod camera overlay
    }
    
    hook.Add("HUDShouldDraw", "HL2Mode_HideHUD", function(name)
        if hl2_mode:GetBool() and hiddenHUD[name] then return false end
    end)

    -- 3. Disable Multiplayer Killfeed
    -- Half-Life 2 does not have a top-right killfeed when things die.
    hook.Add("DrawDeathNotice", "HL2Mode_HideKillfeed", function()
        if hl2_mode:GetBool() then return false end
    end)

    -- 4. Disable Player Hover Names
    -- Removes the green player names that appear on your crosshair when looking at someone.
    hook.Add("HUDDrawTargetID", "HL2Mode_HideTargetID", function()
        if hl2_mode:GetBool() then return false end
    end)
end