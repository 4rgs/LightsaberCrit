local addonName, LSaber = ...
LSaber = LSaber or {}
LSaber.AddonName = LSaber.AddonName or addonName or "LightsaberCrit"

local f = CreateFrame("Frame")
local registerEvent = LSaber.RegisterEvent or function(frame, eventName)
    return pcall(frame.RegisterEvent, frame, eventName)
end
local registerUnitEvent = LSaber.RegisterUnitEvent or function(frame, eventName, unit)
    if frame.RegisterUnitEvent then
        return pcall(frame.RegisterUnitEvent, frame, eventName, unit)
    end
    return registerEvent(frame, eventName)
end

registerEvent(f, "PLAYER_LOGIN")
registerEvent(f, "ADDON_LOADED")
registerEvent(f, "UNIT_INVENTORY_CHANGED")
registerEvent(f, "PLAYER_LOGOUT")
registerUnitEvent(f, "PLAYER_SPECIALIZATION_CHANGED", "player")
registerEvent(f, "ACTIVE_PLAYER_SPECIALIZATION_CHANGED")
registerEvent(f, "ACTIVE_TALENT_GROUP_CHANGED")
registerEvent(f, "PLAYER_TALENT_UPDATE")
registerEvent(f, "PLAYER_ROLES_ASSIGNED")

local getCombatLogEventInfo
local combatLogEvent = "COMBAT_LOG_EVENT_UNFILTERED"
local combatLogCallback = false
local useUnitCombatFallback = false
local useInternalCombatLog = false
local internalGetCombatLogEventInfo

-- Classic Era exposes the public combat-log function/event. Forever exposes
-- the callback-only internal combat event instead; RegisterEvent would fail.
if LSaber.IsForever
    and C_CombatLogInternal
    and type(C_CombatLogInternal.GetCurrentEventInfo) == "function"
    and type(f.RegisterEventCallback) == "function" then
    useInternalCombatLog = true
    internalGetCombatLogEventInfo = C_CombatLogInternal.GetCurrentEventInfo
    combatLogEvent = "COMBAT_LOG_EVENT_INTERNAL_UNFILTERED"
elseif type(CombatLogGetCurrentEventInfo) == "function" then
    getCombatLogEventInfo = CombatLogGetCurrentEventInfo
    registerEvent(f, combatLogEvent)
elseif not LSaber.IsForever then
    -- Older Classic clients can pass the combat payload directly to OnEvent.
    registerEvent(f, combatLogEvent)
end

-- === Saved Variables ===
local DEFAULT_DB = {
    hookEnabled = false,
    autoMute = true,      -- targeted block of default melee SFX around our swings/crits
    autoMuteDuration = 0.25, -- seconds for the auto-mute window
    combatOnly = false,   -- if true, only play sounds while in combat
    learn = false,        -- if true, print when auto-mute triggers
    swingEnabled = true,
    soundTest = "crit",
    soundChannel = "Master",
    soundVolume = 1.0,
    soundDelay = 0.0,
    combatSoundScope = "player",
    soundOverrides = {},
    profileMode = "global",
    manualProfileKey = "global",
    activeProfile = "global",
    profiles = {},
    minimap = {
        hide = false,
        angle = 90,
        minimapPos = 90,
    },
}

local function ApplyDefaults(target, defaults)
    for key, value in pairs(defaults) do
        if type(value) == "table" then
            if type(target[key]) ~= "table" then
                target[key] = {}
            end
            ApplyDefaults(target[key], value)
        elseif target[key] == nil then
            target[key] = value
        end
    end
end

-- === Config ===
local DEBUG = false

LSaber.Debug = function(...)
    if DEBUG then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff88[LSaber]|r "..table.concat({tostringall(...)}, " "))
    end
end

LSaber.Defaults = DEFAULT_DB

-- Extra-attack procs (SpellIDs)
local EXTRA_ATTACK_SPELLS = {
    [16459] = true,  -- Sword Specialization
    [15600] = true,  -- Hand of Justice
    [21919] = true,  -- Thrash Blade
    -- Windfury ranks
    [8232]  = true,
    [8235]  = true,
    [10486] = true,
    [25505] = true,
}

-- State
local dualWield = false

local function debug(...)
    if LSaber.Debug then
        LSaber.Debug(...)
    end
end

-- Helper: check if offhand is a weapon
local function UpdateDualWieldState()
    local offhandItemID = GetInventoryItemID("player", 17) -- Offhand slot
    if not offhandItemID then
        dualWield = false
        return
    end

    local itemName, itemClass
    if LSaber.GetItemInfoInstant then
        local _, _, _, _, _, instantClass = LSaber.GetItemInfoInstant(offhandItemID)
        itemClass = instantClass
        dualWield = itemClass == 2
    elseif LSaber.GetItemInfo then
        itemName, _, _, _, _, itemClass = LSaber.GetItemInfo(offhandItemID)
        if type(itemClass) == "number" then
            dualWield = itemClass == 2
        else
            dualWield = itemClass == (LSaber.GetItemClassInfo and LSaber.GetItemClassInfo(2) or "Weapon")
        end
    end
    debug("Dual wield:", dualWield and "ON" or "OFF", "(", itemName or "?", ")")
end

local function isPlayerGUID(guid)
    if LSaber.IsSecretValue and LSaber.IsSecretValue(guid) then
        return false
    end
    return guid == UnitGUID("player")
end

local function isPlayerInCombat()
    if UnitAffectingCombat then
        return UnitAffectingCombat("player")
    end
    if InCombatLockdown then
        return InCombatLockdown()
    end
    return false
end

local function getCombatSoundTiming()
    if LSaber.GetCombatSoundTiming then
        return LSaber.GetCombatSoundTiming()
    end
    local delay = tonumber(LightsaberCritDB and LightsaberCritDB.soundDelay) or 0
    local muteDuration = tonumber(LightsaberCritDB and LightsaberCritDB.autoMuteDuration) or 0.25
    return math.max(0, delay), math.max(0, muteDuration)
end

local function getCombatSoundScope()
    local scope = LightsaberCritDB and LightsaberCritDB.combatSoundScope
    if scope == "player" or scope == "nearby" or scope == "none" then
        return scope
    end
    return "player"
end

local function playWithCombatTiming(playFunction)
    local soundDelay = select(1, getCombatSoundTiming())
    if playFunction then
        playFunction(soundDelay)
    end
end

local function muteAndPlay(playFunction, shouldMute)
    local soundDelay, muteDuration = getCombatSoundTiming()
    if shouldMute and LSaber.MuteSFXFor then
        LSaber.MuteSFXFor(muteDuration)
    end
    if playFunction then
        playFunction(soundDelay)
    end
end

handleCombatLog = function(...)
    local timestamp, subEvent, hideCaster,
          srcGUID, srcName, srcFlags, srcRaidFlags,
          dstGUID, dstName, dstFlags, dstRaidFlags,
          arg12, arg13, arg14, arg15, arg16, arg17, arg18, arg19, arg20, arg21, arg22, arg23

    if getCombatLogEventInfo then
        timestamp, subEvent, hideCaster,
            srcGUID, srcName, srcFlags, srcRaidFlags,
            dstGUID, dstName, dstFlags, dstRaidFlags,
            arg12, arg13, arg14, arg15, arg16, arg17, arg18, arg19, arg20, arg21, arg22, arg23
            = getCombatLogEventInfo()
    else
        timestamp, subEvent, hideCaster,
            srcGUID, srcName, srcFlags, srcRaidFlags,
            dstGUID, dstName, dstFlags, dstRaidFlags,
            arg12, arg13, arg14, arg15, arg16, arg17, arg18, arg19, arg20, arg21, arg22, arg23
            = ...
    end

    if not subEvent or not LightsaberCritDB then return end

    local combatSoundScope = getCombatSoundScope()
    if combatSoundScope == "none" then return end

    local sourceIsPlayer = isPlayerGUID(srcGUID)
    if combatSoundScope == "player" and not sourceIsPlayer then return end
    if LightsaberCritDB.combatOnly and not isPlayerInCombat() then return end

    -- Auto-attack swings
    if subEvent == "SWING_DAMAGE" then
        local amount, overkill, school, resisted, blocked, absorbed, critical, glancing, crushing =
            arg12, arg13, arg14, arg15, arg16, arg17, arg18, arg19, arg20

        if critical then
            muteAndPlay(LSaber.PlayCrit, sourceIsPlayer)
            debug("SWING_DAMAGE crit", amount)
        elseif LightsaberCritDB.swingEnabled then
            muteAndPlay(function(soundDelay)
                if LSaber.PlaySwing then
                    LSaber.PlaySwing(dualWield, soundDelay)
                end
            end, sourceIsPlayer)
        end
        return
    end

    -- Melee ability damage (e.g., Sinister Strike, Heroic Strike)
    if subEvent == "SPELL_DAMAGE" then
        local spellId, spellName, spellSchool, amount, overkill, school, resisted, blocked, absorbed, critical, glancing, crushing =
            arg12, arg13, arg14, arg15, arg16, arg17, arg18, arg19, arg20, arg21, arg22, arg23
        if critical then
            muteAndPlay(LSaber.PlayCrit, sourceIsPlayer)
            debug("SPELL_DAMAGE crit:", spellName, amount)
        elseif LightsaberCritDB.swingEnabled and (spellSchool == 1 or spellName == "Attack") then
            muteAndPlay(function(soundDelay)
                if LSaber.PlaySwing then
                    LSaber.PlaySwing(dualWield, soundDelay)
                end
            end, sourceIsPlayer)
        end
        return
    end

    -- Extra attacks
    if subEvent == "SPELL_EXTRA_ATTACKS" then
        local spellId, spellName, amount = arg12, arg13, arg15
        if LSaber.PlayProc then
            playWithCombatTiming(LSaber.PlayProc)
        end
        debug("EXTRA_ATTACKS:", spellName, "x"..tostring(amount or "?"))
        return
    end

    -- Some servers show an aura when granting extra swings
    if subEvent == "SPELL_AURA_APPLIED" then
        local spellId, spellName, spellSchool, auraType, amount = arg12, arg13, arg14, arg15, arg16
        if EXTRA_ATTACK_SPELLS[spellId] or (spellName and spellName:find("Thrash")) then
            if LSaber.PlayProc then
                playWithCombatTiming(LSaber.PlayProc)
            end
            debug("AURA_APPLIED:", spellName, "(", auraType or "aura", ")")
        end
        return
    end
end

-- Callback events must be registered after the handler exists. If Forever's
-- internal path is unavailable at runtime, fall back to UNIT_COMBAT.
if useInternalCombatLog then
    combatLogCallback = (LSaber.RegisterEventCallback or function(frame, eventName, callback)
        return pcall(frame.RegisterEventCallback, frame, eventName, callback)
    end)(f, combatLogEvent, function()
        handleCombatLog()
    end)
    if combatLogCallback then
        getCombatLogEventInfo = internalGetCombatLogEventInfo
    else
        useUnitCombatFallback = true
    end
elseif not getCombatLogEventInfo then
    useUnitCombatFallback = LSaber.IsForever
end

if useUnitCombatFallback then
    registerUnitEvent(f, "UNIT_COMBAT", "target")
end

local function handleUnitCombat(unitTarget, combatEvent, flagText)
    if not useUnitCombatFallback or unitTarget ~= "target" or not LightsaberCritDB then
        return
    end
    if LightsaberCritDB.combatOnly and not isPlayerInCombat() then
        return
    end

    local combatSoundScope = getCombatSoundScope()
    if combatSoundScope == "none" then return end

    -- UNIT_COMBAT has no source GUID. In nearby mode the target event is the
    -- best available local-combat signal; only player mode may auto-mute.
    local shouldMute = combatSoundScope == "player"
    local critical = flagText and flagText:find("CRITICAL")
    if critical then
        muteAndPlay(LSaber.PlayCrit, shouldMute)
    elseif combatEvent == "WOUND" and LightsaberCritDB.swingEnabled then
        muteAndPlay(function(soundDelay)
            if LSaber.PlaySwing then
                LSaber.PlaySwing(dualWield, soundDelay)
            end
        end, shouldMute)
    end
end

local function RefreshOptionsControls()
    if LSaber.RefreshOptionsControls then
        LSaber.RefreshOptionsControls()
    end
end

local function ShowMinimapIcon(show)
    if LSaber.SetMinimapButtonVisible then
        LSaber.SetMinimapButtonVisible(show)
    end
    if show and LSaber.ForceShowMinimapButton then
        LSaber.ForceShowMinimapButton()
    end
end

-- Slash: /lsaber
SLASH_LIGHTSABER1 = "/lsaber"
SlashCmdList["LIGHTSABER"] = function(msg)
    msg = (msg or ""):lower()
    local cmd, rest = msg:match("^(%S+)%s*(.*)$")
    if cmd == "crit" then
        if LSaber.PlayCrit then
            LSaber.PlayCrit()
        end
        debug("Test: CRIT")
    elseif cmd == "proc" then
        if LSaber.PlayProc then
            LSaber.PlayProc()
        end
        debug("Test: PROC")
    elseif cmd == "s1" then
        if LSaber.PlaySwing1 then
            LSaber.PlaySwing1()
        elseif LSaber.PlaySwing then
            LSaber.PlaySwing(false)
        end
        debug("Test: SWING1")
    elseif cmd == "s2" then
        if LSaber.PlaySwing2 then
            LSaber.PlaySwing2()
        elseif LSaber.PlaySwing then
            LSaber.PlaySwing(true)
        end
        debug("Test: SWING2")
    elseif cmd == "debug" then
        DEBUG = not DEBUG
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff88[LSaber]|r Debug "..(DEBUG and "ON" or "OFF"))
    elseif cmd == "swingon" then
        LightsaberCritDB.swingEnabled = true
        RefreshOptionsControls()
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff88[LSaber]|r Swing sound: ON")
    elseif cmd == "swingoff" then
        LightsaberCritDB.swingEnabled = false
        RefreshOptionsControls()
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff88[LSaber]|r Swing sound: OFF")
    elseif cmd == "muteauto" and (rest == "on" or rest == "off") then
        LightsaberCritDB.autoMute = (rest == "on")
        RefreshOptionsControls()
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff88[LSaber]|r Auto-mute "..(LightsaberCritDB.autoMute and "ON" or "OFF"))
    elseif cmd == "learn" and (rest == "on" or rest == "off") then
        LightsaberCritDB.learn = (rest == "on")
        RefreshOptionsControls()
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff88[LSaber]|r Learn mode "..(LightsaberCritDB.learn and "ON" or "OFF"))
    elseif cmd == "minimap" then
        if LSaber.CreateMinimapButton then
            LSaber.CreateMinimapButton()
        end
        local sub = (rest or ""):lower()
        if sub == "show" then
            LightsaberCritDB.minimap.hide = false
            ShowMinimapIcon(true)
            DEFAULT_CHAT_FRAME:AddMessage("|cff00ff88[LSaber]|r Minimap icon: ON")
        elseif sub == "hide" then
            LightsaberCritDB.minimap.hide = true
            ShowMinimapIcon(false)
            DEFAULT_CHAT_FRAME:AddMessage("|cff00ff88[LSaber]|r Minimap icon: OFF")
        elseif sub == "reset" then
            LightsaberCritDB.minimap.hide = false
            LightsaberCritDB.minimap.angle = 220
            LightsaberCritDB.minimap.minimapPos = 220
            ShowMinimapIcon(true)
            if LSaber.RefreshMinimapIcon then
                LSaber.RefreshMinimapIcon()
            end
            DEFAULT_CHAT_FRAME:AddMessage("|cff00ff88[LSaber]|r Minimap icon: reset position")
        else
            DEFAULT_CHAT_FRAME:AddMessage("|cff00ff88[LSaber]|r /lsaber minimap show | hide | reset")
        end
    elseif cmd == "config" or cmd == "options" or cmd == "gui" then
        if LSaber.OpenConfig then
            LSaber.OpenConfig()
        end
    else
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff88[LSaber]|r /lsaber crit | proc | s1 | s2 | swingon | swingoff | debug | muteauto on|off | learn on|off | minimap show|hide|reset | config")
    end
end

f:SetScript("OnEvent", function(self, event, ...)
    if event == "ADDON_LOADED" then
        local name = ...
        if name == LSaber.AddonName then
            if type(LightsaberCritDB) ~= "table" then
                LightsaberCritDB = {}
            end
            ApplyDefaults(LightsaberCritDB, DEFAULT_DB)
            LSaber.DB = LightsaberCritDB
        end
    elseif event == "PLAYER_LOGIN" then
        if type(LightsaberCritDB) ~= "table" then
            LightsaberCritDB = {}
        end
        ApplyDefaults(LightsaberCritDB, DEFAULT_DB)
        LSaber.DB = LightsaberCritDB
        if LSaber.InitProfiles then
            LSaber.InitProfiles()
        end
        UpdateDualWieldState()
        if LSaber.EnsureOptionsPanel then
            LSaber.EnsureOptionsPanel()
        end
        if LSaber.CreateMinimapButton then
            LSaber.CreateMinimapButton()
        end
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff88[LSaber]|r Loaded. /lsaber config para opciones. Auto-mute default melee SFX is "..(LightsaberCritDB.autoMute and "ON" or "OFF"))
    elseif event == "PLAYER_LOGOUT" then
        if LSaber.RestoreSFXMute then
            LSaber.RestoreSFXMute()
        end
        if LSaber.RestoreSoundVolume then
            LSaber.RestoreSoundVolume()
        end
    elseif event == "UNIT_INVENTORY_CHANGED" then
        local unit = ...
        if unit == "player" then
            UpdateDualWieldState()
        end
    elseif event == combatLogEvent then
        handleCombatLog(...)
    elseif event == "UNIT_COMBAT" then
        handleUnitCombat(...)
    elseif event == "PLAYER_SPECIALIZATION_CHANGED"
        or event == "ACTIVE_PLAYER_SPECIALIZATION_CHANGED"
        or event == "ACTIVE_TALENT_GROUP_CHANGED"
        or event == "PLAYER_TALENT_UPDATE"
        or event == "PLAYER_ROLES_ASSIGNED" then
        if LSaber.ApplyProfile then
            LSaber.ApplyProfile()
        end
    end
end)
