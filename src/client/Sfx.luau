--!strict
-- All audio. Every id belongs to Roblox (creator 1) or APM Music, Roblox's licensed library.
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")

local Sfx = {}

-- id, base volume
local SOUNDS: { [string]: { id: number, volume: number } } = {
	click = { id = 15675059323, volume = 0.5 },
	ping = { id = 12221990, volume = 0.7 }, -- pitched to make every jingle
	whoosh = { id = 15674975792, volume = 0.9 },
	sweep = { id = 15675012262, volume = 0.6 },
	impact = { id = 3149249837, volume = 0.45 },
	pop = { id = 15675055424, volume = 0.5 },
	snap = { id = 12222140, volume = 0.25 },
	bass = { id = 12221944, volume = 0.5 },
	coin = { id = 127645268874265, volume = 0.9 },
	upgrade = { id = 15675043410, volume = 0.9 },
	error = { id = 17208372272, volume = 0.6 },
	victory = { id = 12222253, volume = 0.8 },
}
local MUSIC = { 9048376021, 9048375035, 9048378262 } -- "8 Bit Beats", Jim Condelli
local MUSIC_VOLUME = 0.16

local function group(name: string): SoundGroup
	local g = Instance.new("SoundGroup")
	g.Name = name
	g.Parent = SoundService
	return g
end
local effects = group("Effects")
local musicGroup = group("Music")

local templates: { [string]: Sound } = {}
for name, info in SOUNDS do
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = "rbxassetid://" .. info.id
	s.Volume = info.volume
	s.SoundGroup = effects
	s.Parent = effects
	templates[name] = s
end

-- semitones shifts the pitch. at = play from a place in the world (other players' throws).
function Sfx.play(name: string, semitones: number?, volume: number?, at: BasePart?)
	local s = templates[name]:Clone()
	s.PlaybackSpeed = 2 ^ ((semitones or 0) / 12)
	s.Volume *= volume or 1
	s.RollOffMaxDistance = 220
	s.PlayOnRemove = false
	s.Parent = at or effects
	s.Ended:Once(function()
		s:Destroy()
	end)
	task.delay(6, function() -- in case it never loads
		s:Destroy()
	end)
	s:Play()
end

-- Plays notes one after another, in semitones.
function Sfx.jingle(notes: { number }, gap: number, volume: number?)
	task.spawn(function()
		for _, n in notes do
			Sfx.play("ping", n, volume)
			task.wait(gap)
		end
	end)
end

local MODES = { "SOUND: ON", "SOUND: SFX", "SOUND: OFF" }
local mode = 1
function Sfx.nextMode(): string
	mode = mode % #MODES + 1
	musicGroup.Volume = if mode == 1 then 1 else 0
	effects.Volume = if mode == 3 then 0 else 1
	return MODES[mode]
end

-- Dips the music so big reveals stand out.
function Sfx.duck(seconds: number)
	local music = musicGroup:FindFirstChildOfClass("Sound")
	if music then
		music.Volume = MUSIC_VOLUME * 0.25
		task.delay(seconds, function()
			music.Volume = MUSIC_VOLUME
		end)
	end
end

function Sfx.start()
	task.spawn(function()
		local list: { Instance } = {}
		for _, s in templates do
			table.insert(list, s)
		end
		ContentProvider:PreloadAsync(list)
	end)
	task.spawn(function()
		local music = Instance.new("Sound")
		music.Volume = MUSIC_VOLUME
		music.SoundGroup = musicGroup
		music.Parent = musicGroup
		local track = 0
		while true do
			track = track % #MUSIC + 1
			music.SoundId = "rbxassetid://" .. MUSIC[track]
			music.TimePosition = 0
			music:Play()
			task.wait(5)
			while music.IsPlaying do
				task.wait(1)
			end
		end
	end)
end

return Sfx
