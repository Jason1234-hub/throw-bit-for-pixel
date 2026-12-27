--!strict
-- Hides small scenery that is far from the camera, so phones have less to draw and move.
-- Scenery.luau puts small and medium parts in folders, one of each per 50-stud slice of the map.
-- Large shapes always stay, so the view into the distance keeps its outline.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Detail = {}

-- Studs along the field. Raise the phone numbers if phones cope well.
local PHONE_RANGE = { Small = 120, Medium = 240 }
local PC_RANGE = { Small = 320, Medium = math.huge }
local MARGIN = 15 -- hide a little later than show, so a group at the limit does not flicker

type Group = { kind: string, folder: Instance, home: Instance, z: number, shown: boolean }

-- Phones and tablets. A phone still counts with a keyboard or gamepad paired; a touch laptop does not.
function Detail.isPhone(camera: Camera): boolean
	local screen = camera.ViewportSize
	return UserInputService.TouchEnabled and (not UserInputService.KeyboardEnabled or math.min(screen.X, screen.Y) < 600)
end

function Detail.start()
	if not game:IsLoaded() then
		game.Loaded:Wait() -- the whole map must arrive before any of it is taken out
	end
	local camera = workspace.CurrentCamera
	local groups: { Group } = {}
	for _, folder in CollectionService:GetTagged("SceneryDetail") do
		table.insert(groups, { kind = folder.Name, folder = folder, home = folder.Parent :: Instance, z = folder:GetAttribute("Z") :: number, shown = true })
	end

	RunService.Heartbeat:Connect(function()
		local range = if Detail.isPhone(camera) then PHONE_RANGE else PC_RANGE
		local z = camera.CFrame.Position.Z
		-- At most one group appears and one disappears per frame, nearest first, to keep long throws smooth.
		local show: Group?, hide: Group?
		local nearest, farthest = math.huge, 0
		for _, group in groups do
			local away = math.abs(group.z - z)
			if group.shown then
				if away > range[group.kind] + MARGIN and away > farthest then
					hide, farthest = group, away
				end
			elseif away < range[group.kind] and away < nearest then
				show, nearest = group, away
			end
		end
		if show then
			show.folder.Parent = show.home
			show.shown = true
		end
		if hide then
			hide.folder.Parent = nil
			hide.shown = false
		end
	end)
end

return Detail
