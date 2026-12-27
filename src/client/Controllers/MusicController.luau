--!strict
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local New = require(script.Parent.Parent.Ui.New)
local Songs = require(script.Parent.Parent.Songs)

local FADE_SECONDS = 0.8
local FADE = TweenInfo.new(FADE_SECONDS, Enum.EasingStyle.Linear)
local LOAD_TIMEOUT_SECONDS = 10

local output: AudioDeviceOutput = New("AudioDeviceOutput", { Name = "MusicOutput", Parent = SoundService })
local audio: AudioPlayer = New("AudioPlayer", { Name = "Music", Parent = SoundService })
New("Wire", { Parent = audio, SourceInstance = audio, TargetInstance = output })

local changed: BindableEvent = Instance.new("BindableEvent")
local songIndex = 1
local isPlaying = true
local playback: thread? = nil

local MusicController = {}

-- Fires with the song's name and whether music plays.
MusicController.Changed = changed.Event

function MusicController.current(): (string, boolean)
	return Songs[songIndex].name, isPlaying
end

local function announce()
	changed:Fire(MusicController.current())
end

local function advance()
	songIndex = songIndex % #Songs + 1
end

local function fadeTo(volume: number)
	TweenService:Create(audio, FADE, { Volume = volume }):Play()
	task.wait(FADE_SECONDS)
end

local function fadeOut()
	if audio.IsPlaying then
		fadeTo(0)
		audio:Stop()
	end
end

-- Yields until the song can play. Returns false when Roblox doesn't deliver it in time.
local function load(song: Songs.Song): boolean
	local asset = `rbxassetid://{song.assetId}`
	if audio.Asset ~= asset then
		fadeOut()
		audio.Volume = 0
		audio.Asset = asset
		audio.TimePosition = 0
	end
	local deadline = os.clock() + LOAD_TIMEOUT_SECONDS
	while not audio.IsReady and os.clock() < deadline do
		task.wait()
	end
	return audio.IsReady
end

local function playSongs()
	local failures = 0
	while failures < #Songs do
		announce()
		local song = Songs[songIndex]
		if load(song) then
			failures = 0
			audio:Play()
			fadeTo(song.volume)
			task.wait(audio.TimeLength - audio.TimePosition - FADE_SECONDS)
		else
			failures += 1
			-- Assigning the same asset again wouldn't retry it.
			audio.Asset = ""
		end
		advance()
	end
	isPlaying = false
	announce()
end

local function switchTo(step: () -> ())
	if playback then
		task.cancel(playback)
	end
	playback = task.spawn(step)
end

function MusicController.toggle()
	isPlaying = not isPlaying
	if isPlaying then
		switchTo(playSongs)
	else
		switchTo(fadeOut)
		announce()
	end
end

function MusicController.skip()
	advance()
	isPlaying = true
	switchTo(playSongs)
end

function MusicController.start()
	switchTo(playSongs)
end

return MusicController
