local addonName, LSaber = ...
LSaber = LSaber or {}
LSaber.AddonName = LSaber.AddonName or addonName or "LightsaberCrit"

local SOUND_CRIT = "Interface\\AddOns\\LightsaberCrit\\sounds\\lightsaber_crit.ogg"
local SOUND_PROC = "Interface\\AddOns\\LightsaberCrit\\sounds\\lightsaber_proc.ogg"
local SOUND_SWING1 = "Interface\\AddOns\\LightsaberCrit\\sounds\\lightsaber_swing1.ogg"
local SOUND_SWING2 = "Interface\\AddOns\\LightsaberCrit\\sounds\\lightsaber_swing2.ogg"

local DEFAULT_SOUNDS = {
    crit = SOUND_CRIT,
    proc = SOUND_PROC,
    swing1 = SOUND_SWING1,
    swing2 = SOUND_SWING2,
}

local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
if LSM then
    LSM:Register("sound", "LightsaberCrit - Crit", SOUND_CRIT)
    LSM:Register("sound", "LightsaberCrit - Proc", SOUND_PROC)
    LSM:Register("sound", "LightsaberCrit - Swing 1", SOUND_SWING1)
    LSM:Register("sound", "LightsaberCrit - Swing 2", SOUND_SWING2)
end

local swingFlip = false
local sfxMuteActive = false
local sfxMuteUntil = 0
local prevSFXEnabled = nil
local soundVolumeActive = false
local soundVolumeUntil = 0
local prevChannelVolume = nil
local volumeCVarName = nil

local CHANNEL_VOLUME_CVARS = {
    Master = "Sound_MasterVolume",
    Music = "Sound_MusicVolume",
    SFX = "Sound_SFXVolume",
    Ambience = "Sound_AmbienceVolume",
    Dialog = "Sound_DialogVolume",
    -- The Talking Head channel has no public volume CVar; playback still
    -- honors the channel when selected.
}

local VALID_CHANNELS = {
    Master = true,
    Music = true,
    SFX = true,
    Ambience = true,
    Dialog = true,
    ["Talking Head"] = true,
}

local function getCVar(name)
    if LSaber.GetCVar then
        return LSaber.GetCVar(name)
    end
    if GetCVar then
        return GetCVar(name)
    end
end

local function setCVar(name, value)
    if LSaber.SetCVar then
        return LSaber.SetCVar(name, value)
    end
    if SetCVar then
        return SetCVar(name, value)
    end
end

local function getSoundChannel()
    local channel = LightsaberCritDB and LightsaberCritDB.soundChannel
    if VALID_CHANNELS[channel] then
        return channel
    end
    return "Master"
end

local function restoreSoundVolume()
    if not soundVolumeActive then return end
    if prevChannelVolume ~= nil and volumeCVarName then
        setCVar(volumeCVarName, prevChannelVolume)
    end
    soundVolumeActive = false
    prevChannelVolume = nil
    volumeCVarName = nil
end

local function ensureSoundVolumeWindow()
    if not soundVolumeActive then return end
    local now = (LSaber.GetTime and LSaber.GetTime()) or GetTime()
    if now < soundVolumeUntil then
        local remaining = soundVolumeUntil - now
        if remaining < 0 then remaining = 0 end
        if LSaber.After then
            LSaber.After(remaining, ensureSoundVolumeWindow)
        elseif C_Timer and C_Timer.After then
            C_Timer.After(remaining, ensureSoundVolumeWindow)
        end
        return
    end
    restoreSoundVolume()
end

local function applySoundVolume(duration)
    if not LightsaberCritDB then return end
    local volume = tonumber(LightsaberCritDB.soundVolume)
    if not volume or volume >= 0.99 then return end
    if volume < 0 then volume = 0 end
    if volume > 1 then volume = 1 end

    local channel = getSoundChannel()
    local cvarName = CHANNEL_VOLUME_CVARS[channel]
    if not cvarName then return end

    local now = (LSaber.GetTime and LSaber.GetTime()) or GetTime()
    soundVolumeUntil = math.max(soundVolumeUntil, now + (duration or 0))
    if not soundVolumeActive then
        volumeCVarName = cvarName
        prevChannelVolume = getCVar(cvarName)
        local prev = tonumber(prevChannelVolume) or 1
        local newVolume = prev * volume
        setCVar(cvarName, tostring(newVolume))
        soundVolumeActive = true
        if LSaber.After then
            LSaber.After(duration or 0, ensureSoundVolumeWindow)
        elseif C_Timer and C_Timer.After then
            C_Timer.After(duration or 0, ensureSoundVolumeWindow)
        end
    end
end

local function getSoundDelay(delayOverride)
    local delay = tonumber(delayOverride)
    if delay == nil and LSaber.GetCombatSoundTiming then
        delay = select(1, LSaber.GetCombatSoundTiming())
    end
    if delay == nil then
        delay = tonumber(LightsaberCritDB and LightsaberCritDB.soundDelay) or 0
    end
    if delay < 0 then
        return 0
    end
    if delay > 1 then
        return 1
    end
    return delay
end

local function resolveSound(kind)
    local sound = DEFAULT_SOUNDS[kind]
    local overrides = LightsaberCritDB and LightsaberCritDB.soundOverrides
    local override = overrides and overrides[kind]
    if override and override ~= "" then
        if LSM and LSM.Fetch then
            local fetched = LSM:Fetch("sound", override, true)
            if fetched then
                sound = fetched
            elseif override:find("\\") then
                sound = override
            end
        elseif override:find("\\") then
            sound = override
        end
    end
    return sound
end

function LSaber.GetLSMSoundList()
    if not LSM or not LSM.List then return nil end
    local list = LSM:List("sound")
    table.sort(list)
    return list
end

local function debug(...)
    if LSaber.Debug then
        LSaber.Debug(...)
    end
end

local function playSoundNow(soundFile, channel, duration)
    applySoundVolume(duration)
    if LSaber.PlaySoundFile then
        return LSaber.PlaySoundFile(soundFile, channel)
    end
    if PlaySoundFile then
        return PlaySoundFile(soundFile, channel)
    end
end

function LSaber.PreviewSoundFor(kind, soundName)
    local soundFile = resolveSound(kind)
    if soundName and soundName ~= "" then
        if LSM and LSM.Fetch then
            soundFile = LSM:Fetch("sound", soundName, true) or soundName
        else
            soundFile = soundName
        end
    end
    return playSoundNow(soundFile, getSoundChannel(), 0.35)
end

local function playSound(kind, duration, delayOverride)
    local soundFile = resolveSound(kind)
    local channel = getSoundChannel()
    local delay = getSoundDelay(delayOverride)
    if delay > 0 and LSaber.After then
        LSaber.After(delay, function()
            playSoundNow(soundFile, channel, duration)
        end)
        return
    end
    return playSoundNow(soundFile, channel, duration)
end

function LSaber.GetSoundChannel()
    return getSoundChannel()
end

function LSaber.PlayCrit(delayOverride)
    playSound("crit", 0.35, delayOverride)
end

function LSaber.PlayProc(delayOverride)
    playSound("proc", 0.35, delayOverride)
end

function LSaber.PlaySwing1(delayOverride)
    playSound("swing1", 0.25, delayOverride)
end

function LSaber.PlaySwing2(delayOverride)
    playSound("swing2", 0.25, delayOverride)
end

function LSaber.PlaySwing(dualWield, delayOverride)
    if dualWield then
        swingFlip = not swingFlip
        playSound(swingFlip and "swing1" or "swing2", 0.25, delayOverride)
        debug("SWING alt:", swingFlip and "S1" or "S2")
    else
        playSound("swing1", 0.25, delayOverride)
        debug("SWING single")
    end
end

local function restoreSFXMute()
    if not sfxMuteActive then return end
    if prevSFXEnabled ~= nil then
        setCVar("Sound_EnableSFX", prevSFXEnabled)
    end
    sfxMuteActive = false
    prevSFXEnabled = nil
end

local function ensureSFXMuteWindow()
    if not sfxMuteActive then return end
    local now = (LSaber.GetTime and LSaber.GetTime()) or GetTime()
    if now < sfxMuteUntil then
        local remaining = sfxMuteUntil - now
        if remaining < 0 then remaining = 0 end
        if LSaber.After then
            LSaber.After(remaining, ensureSFXMuteWindow)
        elseif C_Timer and C_Timer.After then
            C_Timer.After(remaining, ensureSFXMuteWindow)
        end
        return
    end
    restoreSFXMute()
end

function LSaber.MuteSFXFor(duration)
    if not LightsaberCritDB or not LightsaberCritDB.autoMute then return end
    -- Sound_EnableSFX also mutes PlaySoundFile(..., "SFX"). Keep the
    -- selected addon channel audible rather than muting the user's own cue.
    if getSoundChannel() == "SFX" then return end
    local now = (LSaber.GetTime and LSaber.GetTime()) or GetTime()
    sfxMuteUntil = math.max(sfxMuteUntil, now + duration)
    if not sfxMuteActive then
        prevSFXEnabled = getCVar("Sound_EnableSFX")
        setCVar("Sound_EnableSFX", "0")
        sfxMuteActive = true
        if LightsaberCritDB.learn then
            DEFAULT_CHAT_FRAME:AddMessage("|cff00ff88[LSaber]|r Auto-mute SFX for "..tostring(duration).."s")
        end
        if LSaber.After then
            LSaber.After(duration, ensureSFXMuteWindow)
        elseif C_Timer and C_Timer.After then
            C_Timer.After(duration, ensureSFXMuteWindow)
        end
    end
end

function LSaber.RestoreSFXMute()
    restoreSFXMute()
end

function LSaber.RestoreSoundVolume()
    restoreSoundVolume()
end
