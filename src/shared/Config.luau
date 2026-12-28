--!strict
-- Every balance number lives here. Change values, press Play, done.
local Config = {}

export type Reward = { cash: number, power: number, lucky: number }
export type Zone = { name: string, ground: { number }, accent: { number }, base: number }
export type Tier = { name: string, weight: number, mult: number, color: { number } }
export type Bit = { name: string, cost: number, luck: number, color: { number } }
export type Trainer = { name: string, cost: number, gain: number }

Config.ZONE_LENGTH = 200 -- studs; only changes how big the map is, not the power needed
Config.START_POWER = 10
Config.START_SLOTS = 4
Config.MAX_SLOTS = 12
Config.SELL_SECONDS = 30 -- selling pays this many seconds of the pixel's income
Config.OFFLINE_RATE = 0.5
Config.OFFLINE_MAX_SECONDS = 8 * 3600
Config.PERFECT = 0.93 -- accuracy at or above this is a PERFECT throw
Config.PERFECT_BONUS = 1.25
Config.REVEAL_SECONDS = 2.2 -- shortest reveal; see Logic.revealTime
Config.WINDUP_SECONDS = 0.8 -- the throwing animation before the Bit leaves the hand
-- How often each creature in a zone appears, common first. Zones with fewer creatures share the rest.
Config.SPECIES_CHANCE = { 34, 26, 18, 12, 7, 3 }
Config.FIRST_THROW_TIER = 4 -- the first ever throw is at least this tier

-- The tutorial, in order. Logic.tutorial says when each is done; these names show in the analytics.
Config.Tutorial = { "First throw", "Overclocked", "Bought Desk Fan", "Overclocked again", "Second throw" }
Config.TUTORIAL_POWER = { 15, 30 } -- Power that finishes the two Overclock steps; 30 is enough for the second zone

-- How good a throw is, from the bottom of the meter to the top. luck multiplies the chance of rare pixels.
Config.Grades = {
	{ name = "BAD", from = 0, luck = 1, color = { 220, 60, 70 } },
	{ name = "GOOD", from = 0.45, luck = 1.1, color = { 255, 210, 60 } },
	{ name = "GREAT", from = 0.75, luck = 1.25, color = { 150, 225, 60 } },
	{ name = "PERFECT", from = Config.PERFECT, luck = 1.5, color = { 80, 220, 110 } },
}
Config.ZONE_LUCK = 0.06 -- extra luck for every zone the Bit flies past
Config.LUCK_TIER = 4 -- luck makes this bit depth and better (and all mutations) more likely

-- Mutations: a pixel can be bigger, have a special finish, or both.
export type Mutation = { name: string, chance: number, mult: number, scale: number, color: { number }, storm: boolean? }
Config.Sizes = {
	{ name = "KILO", chance = 0.1, mult = 1.5, scale = 1.2, color = { 255, 235, 170 } },
	{ name = "MEGA", chance = 0.03, mult = 2.5, scale = 1.5, color = { 255, 190, 80 } },
	{ name = "GIGA", chance = 0.006, mult = 5, scale = 1.9, color = { 255, 120, 60 } },
	{ name = "TERA", chance = 0.0008, mult = 10, scale = 2.5, color = { 255, 60, 90 } },
} :: { Mutation }
Config.Finishes = {
	{ name = "GOLD", chance = 0.05, mult = 1.5, scale = 1, color = { 255, 200, 40 } },
	{ name = "EMERALD", chance = 0.015, mult = 2.5, scale = 1, color = { 40, 215, 110 } },
	{ name = "RUBY", chance = 0.004, mult = 4, scale = 1, color = { 240, 40, 80 } },
	{ name = "PRISM", chance = 0.0006, mult = 8, scale = 1, color = { 255, 120, 255 } },
	{ name = "STORM", chance = 0.01, mult = 6, scale = 1, color = { 60, 220, 255 }, storm = true }, -- only during a Luck Storm
} :: { Mutation }

Config.FUSE_COUNT = 3 -- this many equal pixels become one of the next bit depth

-- Index: every new entry can be claimed once for cash, worth this many seconds of that pixel's income.
Config.INDEX_CASH_SECONDS = 60
Config.FINISH_CASH_SECONDS = 240 -- the same for the first GOLD, EMERALD... of a creature, counted as a 4-Bit one
Config.FINISH_POWER = 0.01 -- and each of those also gives +1% Power from Overclock, forever
Config.LUCKY_CATCH = 1 / 10000 -- catches this unlikely are shown to the whole server

Config.FRIEND_BONUS = 0.1 -- +10% cash for every friend in the same server
Config.FRIEND_MAX = 5

-- Luck Storm: the same moment on every server.
Config.EVENT_EVERY = 1800
Config.EVENT_SECONDS = 180

---------------------------------------------------------------- Robux store
-- Create these on the Creator Dashboard and paste the ids. 0 = hidden, so nothing shows until you want it to.
-- random = true: it is, or changes, a paid random item. Roblox restricts those for some players, and the
-- game hides them for those players. Cash is on that list because cash buys luck.
export type Pass = { key: string, id: number, name: string, text: string, color: { number }, random: boolean? }
Config.Passes = {
	{ key = "auto", id = 0, name = "AUTO THROW", text = "Throws for you, and every throw is PERFECT", color = { 40, 130, 240 }, random = true },
	{ key = "double", id = 0, name = "DOUBLE THROW", text = "Catch 2 pixels in one throw", color = { 210, 60, 170 }, random = true },
	{ key = "fast", id = 0, name = "FASTER THROW", text = "Your Bits fly 25% faster", color = { 225, 70, 70 } },
	{ key = "cash2", id = 0, name = "2x CASH", text = "Double cash from every pixel", color = { 40, 110, 230 } },
	{ key = "power2", id = 0, name = "2x POWER", text = "Double Power from Overclock", color = { 120, 60, 230 } },
	{ key = "luck15", id = 0, name = "+0.5 LUCK", text = "Adds 0.5 to your luck on every throw", color = { 50, 175, 90 }, random = true },
	{ key = "luck3", id = 0, name = "+2 LUCK", text = "Adds 2 to your luck on every throw", color = { 215, 170, 30 }, random = true },
	{ key = "vip", id = 0, name = "VIP", text = "1.5x cash, +0.5 luck, a crown and a chat tag", color = { 235, 150, 30 }, random = true },
} :: { Pass }
Config.AUTO_ACCURACY = 1
Config.FAST_THROW = 1.25

-- Packs are worth minutes of the player's own income or training, so they fit every stage.
export type Product = {
	key: string, id: number, name: string, text: string, color: { number }, random: boolean?,
	reward: Reward?, minutes: number?, egg: string?, count: number?,
}
Config.Products = {
	{ key = "luck10", id = 0, name = "SERVER LUCK 10 MIN", text = "+1 luck for everyone here", color = { 50, 175, 90 }, random = true, minutes = 10 },
	{ key = "luck30", id = 0, name = "SERVER LUCK 30 MIN", text = "+1 luck for everyone here", color = { 50, 175, 90 }, random = true, minutes = 30 },
	{ key = "luck60", id = 0, name = "SERVER LUCK 60 MIN", text = "+1 luck for everyone here", color = { 50, 175, 90 }, random = true, minutes = 60 },
	{ key = "power1", id = 0, name = "SMALL POWER PACK", text = "10 minutes of Overclock", color = { 200, 50, 70 }, reward = { cash = 0, power = 10, lucky = 0 } },
	{ key = "power2", id = 0, name = "POWER PACK", text = "30 minutes of Overclock", color = { 200, 50, 70 }, reward = { cash = 0, power = 30, lucky = 0 } },
	{ key = "power3", id = 0, name = "BIG POWER PACK", text = "75 minutes of Overclock", color = { 200, 50, 70 }, reward = { cash = 0, power = 75, lucky = 0 } },
	{ key = "cash1", id = 0, name = "SMALL CASH PACK", text = "30 minutes of your income", color = { 30, 150, 70 }, random = true, reward = { cash = 30, power = 0, lucky = 0 } },
	{ key = "cash2", id = 0, name = "CASH PACK", text = "2 hours of your income", color = { 30, 150, 70 }, random = true, reward = { cash = 120, power = 0, lucky = 0 } },
	{ key = "cash3", id = 0, name = "BIG CASH PACK", text = "8 hours of your income", color = { 30, 150, 70 }, random = true, reward = { cash = 480, power = 0, lucky = 0 } },
	{ key = "pixel1", id = 0, name = "PIXEL EGG", text = "8-Bit or better", color = { 110, 60, 230 }, random = true, egg = "pixel", count = 1 },
	{ key = "pixel3", id = 0, name = "3 PIXEL EGGS", text = "8-Bit or better", color = { 110, 60, 230 }, random = true, egg = "pixel", count = 3 },
	{ key = "prism1", id = 0, name = "PRISM EGG", text = "Always a PRISM pixel (8x cash)", color = { 220, 70, 200 }, random = true, egg = "prism", count = 1 },
	{ key = "prism3", id = 0, name = "3 PRISM EGGS", text = "Always a PRISM pixel (8x cash)", color = { 220, 70, 200 }, random = true, egg = "prism", count = 3 },
	{ key = "reroll", id = 0, name = "RE-ROLL MUTATION", text = "", color = { 120, 60, 230 }, random = true },
} :: { Product }
-- Chance of each bit depth in an egg (index = tier). Creatures come from every zone the player has reached, all equally likely.
Config.Eggs = {
	pixel = { finish = 0, odds = { 0, 0, 0, 0.8, 0.17, 0.027, 0.003 } },
	prism = { finish = 4, odds = { 0, 0, 0.7, 0.25, 0.045, 0.005, 0 } },
} :: { [string]: { finish: number, odds: { number } } }

-- Each zone needs about 10x the Throw Power of the previous one.
Config.Zones = {
	{ name = "Grass Grid", ground = { 88, 162, 60 }, accent = { 55, 148, 110 }, base = 1 },
	{ name = "Sandy Sectors", ground = { 216, 172, 112 }, accent = { 217, 160, 102 }, base = 6 },
	{ name = "Frozen Cache", ground = { 196, 216, 244 }, accent = { 99, 155, 255 }, base = 36 },
	{ name = "Lava Kernel", ground = { 58, 36, 42 }, accent = { 255, 106, 38 }, base = 216 },
	{ name = "Neon Arcade", ground = { 45, 35, 90 }, accent = { 255, 70, 200 }, base = 1300 },
	{ name = "Glitch Swamp", ground = { 50, 70, 45 }, accent = { 120, 255, 80 }, base = 7800 },
	{ name = "Cloud Server", ground = { 212, 228, 248 }, accent = { 120, 200, 255 }, base = 47000 },
	{ name = "Void Buffer", ground = { 18, 14, 32 }, accent = { 150, 80, 255 }, base = 280000 },
} :: { Zone }

-- Rarity IS bit depth: rarer pixels literally have better graphics.
Config.Tiers = {
	{ name = "1-Bit", weight = 600, mult = 1, color = { 235, 235, 235 } },
	{ name = "2-Bit", weight = 250, mult = 2.5, color = { 139, 172, 15 } },
	{ name = "4-Bit", weight = 100, mult = 6, color = { 85, 160, 255 } },
	{ name = "8-Bit", weight = 38, mult = 18, color = { 190, 95, 255 } },
	{ name = "16-Bit", weight = 10, mult = 60, color = { 255, 175, 40 } },
	{ name = "32-Bit", weight = 1.8, mult = 250, color = { 255, 70, 90 } },
	{ name = "64-Bit", weight = 0.2, mult = 1500, color = { 80, 255, 230 } },
} :: { Tier }

Config.Bits = {
	{ name = "Dusty Bit", cost = 0, luck = 1, color = { 160, 160, 160 } },
	{ name = "Copper Bit", cost = 150, luck = 1.12, color = { 205, 120, 60 } },
	{ name = "Silver Bit", cost = 3000, luck = 1.24, color = { 210, 220, 230 } },
	{ name = "Gold Bit", cost = 60000, luck = 1.38, color = { 255, 205, 40 } },
	{ name = "Ruby Bit", cost = 1.2e6, luck = 1.52, color = { 255, 50, 80 } },
	{ name = "Neon Bit", cost = 2.4e7, luck = 1.68, color = { 60, 255, 150 } },
	{ name = "Quantum Bit", cost = 4.8e8, luck = 1.84, color = { 90, 120, 255 } },
	{ name = "Infinity Bit", cost = 1e10, luck = 2, color = { 255, 90, 255 } },
} :: { Bit }

Config.Trainers = {
	{ name = "Rusty Fan", cost = 0, gain = 1 },
	{ name = "Desk Fan", cost = 60, gain = 4 },
	{ name = "Heat Sink", cost = 1500, gain = 14 },
	{ name = "Water Loop", cost = 30000, gain = 45 },
	{ name = "Turbo Core", cost = 6e5, gain = 140 },
	{ name = "Plasma Core", cost = 1.2e7, gain = 450 },
	{ name = "Fusion Core", cost = 2.4e8, gain = 1500 },
	{ name = "Singularity", cost = 5e9, gain = 5000 },
} :: { Trainer }

function Config.slotCost(currentSlots: number): number
	return 100 * 8 ^ (currentSlots - Config.START_SLOTS)
end

-- Reboot: start over for a permanent bonus. Pixels, rack size and the index stay.
Config.REBOOT_POWER = 2e6 -- about when Cloud Server opens, 45 minutes in
Config.REBOOT_POWER_GROWTH = 1.6 -- each one needs this much more than the one before
Config.REBOOT_BONUS = 0.5 -- +50% cash and Power per reboot

Config.INDEX_BONUS = 0.05 -- +5% cash and Power for every zone whose creatures are all in the index

-- Rewards are minutes of the player's own income (cash) and training (power), so they fit every stage.
-- lucky = the next throw is at least this tier.
Config.Daily = { -- one per day in a row; missing a day starts again at the first
	{ cash = 3, power = 1, lucky = 0 }, -- small, so a new player does not skip the first upgrades
	{ cash = 15, power = 1, lucky = 0 },
	{ cash = 20, power = 2, lucky = 4 },
	{ cash = 25, power = 2, lucky = 0 },
	{ cash = 30, power = 3, lucky = 0 },
	{ cash = 40, power = 3, lucky = 0 },
	{ cash = 60, power = 5, lucky = 5 },
} :: { Reward }

-- Three quests a day, the same for everyone: one from each group. They change at midnight UTC.
export type Quest = { kind: string, goal: number, text: string }
Config.Quests = {
	{ { kind = "throw", goal = 15, text = "Throw 15 Bits" }, { kind = "train", goal = 120, text = "Overclock for 120 seconds" } },
	{ { kind = "perfect", goal = 5, text = "Land 5 PERFECT throws" }, { kind = "row", goal = 2, text = "Land 2 PERFECT throws in a row" } },
	{ { kind = "tier4", goal = 1, text = "Find an 8-Bit pixel or better" }, { kind = "tier3", goal = 3, text = "Find 3 pixels of 4-Bit or better" } },
} :: { { Quest } }
Config.QUEST_REWARD = { cash = 10, power = 2, lucky = 0 } :: Reward
Config.CHEST_SECONDS = 1800 -- the free chest refills after this long
Config.CHEST_REWARD = { cash = 5, power = 1, lucky = 0 } :: Reward
Config.QUEST_ALL_LUCKY = 4 -- claiming all three also gives a lucky throw of at least this tier

return Config
