--!strict
-- Tells the Creator Dashboard how far players get. Roblox only accepts events from a published
-- game, so nothing arrives while testing in Studio.
-- Limit: 120 + 20 per player requests a minute for the whole game. Only log things that happen now and then.
local AnalyticsService = game:GetService("AnalyticsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Analytics = {}

local warned = false
-- Counting must never be able to break the game.
local function try(send: () -> ())
	local ok, problem = pcall(send)
	if not ok and not warned then
		warned = true
		warn("Analytics:", problem)
	end
end

-- Onboarding funnel. 0 = joined, then the steps of Config.Tutorial.
function Analytics.tutorial(player: Player, step: number)
	try(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step + 1, if step == 0 then "Joined" else Config.Tutorial[step])
	end)
end

-- "Zones" funnel: the first pixel ever found in each zone.
function Analytics.zone(player: Player, zone: number)
	try(function()
		AnalyticsService:LogFunnelStepEvent(player, "Zones", player.UserId .. "-zones", zone, Config.Zones[zone].name)
	end)
end

-- Custom events. The detail becomes a custom field, so the dashboard can split the chart by it.
function Analytics.event(player: Player, name: string, value: number, detail: string)
	try(function()
		AnalyticsService:LogCustomEvent(player, name, value, { [Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = detail })
	end)
end

return Analytics
