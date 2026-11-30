local addonName, LSaber = ...
LSaber = LSaber or {}
LSaber.AddonName = LSaber.AddonName or addonName or "LightsaberCrit"

-- Client identity ---------------------------------------------------------
local _, _, _, interfaceVersion = GetBuildInfo()
LSaber.InterfaceVersion = tonumber(interfaceVersion) or 0
LSaber.IsForever = LSaber.InterfaceVersion >= 16000 and LSaber.InterfaceVersion < 20000
LSaber.IsClassicEra = LSaber.InterfaceVersion >= 11500 and LSaber.InterfaceVersion < 12000

-- API adapters ------------------------------------------------------------
local function firstAvailable(namespace, name, fallback)
    if namespace and type(namespace[name]) == "function" then
        return namespace[name]
    end
    if type(fallback) == "function" then
        return fallback
    end
    return nil
end

LSaber.GetItemInfo = firstAvailable(C_Item, "GetItemInfo", GetItemInfo)
LSaber.GetItemInfoInstant = firstAvailable(C_Item, "GetItemInfoInstant", GetItemInfoInstant)
LSaber.GetItemClassInfo = firstAvailable(C_Item, "GetItemClassInfo", GetItemClassInfo)

LSaber.GetSpecialization = firstAvailable(C_SpecializationInfo, "GetSpecialization", GetSpecialization)
LSaber.GetSpecializationInfo = firstAvailable(C_SpecializationInfo, "GetSpecializationInfo", GetSpecializationInfo)

LSaber.GetCVar = firstAvailable(C_CVar, "GetCVar", GetCVar)
LSaber.SetCVar = firstAvailable(C_CVar, "SetCVar", SetCVar)
LSaber.PlaySoundFile = firstAvailable(C_Sound, "PlaySoundFile", PlaySoundFile)
LSaber.GetTime = GetTime

local TIMING_GUARD = 0.01

local function publicPositiveNumber(value)
    if type(value) ~= "number" or LSaber.IsSecretValue(value) then
        return nil
    end
    if value <= 0 then
        return nil
    end
    return value
end

function LSaber.GetPlayerAttackInterval()
    if type(UnitAttackSpeed) ~= "function" then
        return nil
    end

    local mainSpeed, offSpeed = UnitAttackSpeed("player")
    mainSpeed = publicPositiveNumber(mainSpeed)
    offSpeed = publicPositiveNumber(offSpeed)

    if mainSpeed and offSpeed then
        return math.min(mainSpeed, offSpeed)
    end
    return mainSpeed or offSpeed
end

function LSaber.GetCombatSoundTiming()
    local delay = tonumber(LightsaberCritDB and LightsaberCritDB.soundDelay) or 0
    local mute = tonumber(LightsaberCritDB and LightsaberCritDB.autoMuteDuration) or 0.25
    if delay < 0 then delay = 0 end
    if mute < 0 then mute = 0 end

    local attackInterval = LSaber.GetPlayerAttackInterval()
    if attackInterval then
        -- Leave a small boundary so timer/event jitter cannot make the next
        -- swing start inside the previous sound/mute timing window.
        local maxDelay = math.max(0, attackInterval - TIMING_GUARD)
        delay = math.min(delay, maxDelay)
        local maxMute = attackInterval - delay - TIMING_GUARD
        -- Avoid leaving a tiny floating-point residue as a mute window.
        if maxMute <= 0.001 then
            maxMute = 0
        end
        mute = math.min(mute, math.max(0, maxMute))
    end

    return delay, mute, attackInterval
end

function LSaber.IsSecretValue(value)
    if type(issecretvalue) == "function" then
        return issecretvalue(value)
    end
    return false
end

-- RegisterEvent throws for unknown events on some modern clients. Keep all
-- registration behind pcall so an optional event cannot abort the addon.
function LSaber.RegisterEvent(frame, eventName)
    if not frame or type(frame.RegisterEvent) ~= "function" then
        return false
    end
    local ok, registered = pcall(frame.RegisterEvent, frame, eventName)
    return ok and registered ~= false
end

function LSaber.RegisterUnitEvent(frame, eventName, unit)
    if not frame then
        return false
    end
    if type(frame.RegisterUnitEvent) == "function" then
        local ok, registered = pcall(frame.RegisterUnitEvent, frame, eventName, unit)
        if ok and registered ~= false then
            return true
        end
    end
    return LSaber.RegisterEvent(frame, eventName)
end

function LSaber.RegisterEventCallback(frame, eventName, callback)
    if not frame or type(frame.RegisterEventCallback) ~= "function" then
        return false
    end
    local ok, registered = pcall(frame.RegisterEventCallback, frame, eventName, callback)
    return ok and registered ~= false
end

if not LSaber.After then
    if C_Timer and C_Timer.After then
        LSaber.After = C_Timer.After
    else
        local timers = {}
        local frame = CreateFrame("Frame")
        frame:SetScript("OnUpdate", function(_, elapsed)
            for i = #timers, 1, -1 do
                local timer = timers[i]
                timer.remaining = timer.remaining - elapsed
                if timer.remaining <= 0 then
                    table.remove(timers, i)
                    timer.func()
                end
            end
        end)
        LSaber.After = function(delay, func)
            if type(func) ~= "function" then return end
            timers[#timers + 1] = { remaining = delay or 0, func = func }
        end
    end
end

if not LSaber.Atan2 then
    function LSaber.Atan2(y, x)
        if type(math.atan2) == "function" then
            return math.atan2(y, x)
        end
        if x == 0 then
            if y > 0 then
                return math.pi / 2
            elseif y < 0 then
                return -math.pi / 2
            end
            return 0
        end
        local angle = math.atan(y / x)
        if x < 0 then
            if y >= 0 then
                angle = angle + math.pi
            else
                angle = angle - math.pi
            end
        end
        return angle
    end
end
