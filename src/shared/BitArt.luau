--!strict
-- 8x8 art and trail style for each throwable Bit, in the same order as Config.Bits.
local Sprites = require("./Sprites")

local BitArt = {}

export type Art = {
	shape: string,
	rows: { string },
	palette: { [string]: { number } },
	glow: string, -- palette letters that are neon
	trail: { { number } }, -- colours from front to back
	trailWidth: number,
	trailTime: number,
	sparks: number, -- voxels thrown off per second
	effect: string, -- "", "zigzag", "orbit" or "rainbow"
}

BitArt.List = {
	{
		shape = "Floppy Disk", glow = "", effect = "",
		rows = { "#######.", "#gwwkg##", "#gwwkgg#", "#gggggg#", "#gLLLLg#", "#gLddLg#", "#gLLLLg#", "########" },
		palette = { ["#"] = { 45, 48, 60 }, g = { 120, 124, 140 }, w = { 205, 208, 215 }, k = { 60, 62, 75 }, L = { 235, 230, 215 }, d = { 150, 145, 135 } },
		trail = { { 160, 160, 160 } }, trailWidth = 1, trailTime = 0.35, sparks = 0,
	},
	{
		shape = "Coin", glow = "", effect = "",
		rows = { "..####..", ".#cccc#.", "#cwccdc#", "#cwcddc#", "#cwcddc#", "#ccccdc#", ".#cccc#.", "..####.." },
		palette = { ["#"] = { 105, 50, 20 }, c = { 215, 125, 65 }, w = { 255, 205, 160 }, d = { 160, 82, 38 } },
		trail = { { 255, 170, 110 }, { 160, 82, 38 } }, trailWidth = 1.2, trailTime = 0.45, sparks = 5,
	},
	{
		shape = "Game Cartridge", glow = "", effect = "",
		rows = { ".######.", "#ssssss#", "#sbbbbs#", "#sbywbs#", "#sbbybs#", "#ssssss#", "#skskss#", ".#y#y##." },
		palette = { ["#"] = { 60, 66, 82 }, s = { 200, 208, 220 }, b = { 60, 110, 210 }, y = { 255, 215, 70 }, w = { 255, 255, 255 }, k = { 140, 148, 165 } },
		trail = { { 255, 255, 255 }, { 120, 160, 220 } }, trailWidth = 1.4, trailTime = 0.5, sparks = 8,
	},
	{
		shape = "Star", glow = "y", effect = "",
		rows = { "...##...", "..#wy#..", "###yy###", "#yyyyyy#", ".#yyyo#.", ".#yyyo#.", "#yo##yo#", "###..###" },
		palette = { ["#"] = { 130, 75, 10 }, y = { 255, 205, 40 }, w = { 255, 255, 225 }, o = { 240, 150, 25 } },
		trail = { { 255, 255, 210 }, { 255, 205, 40 }, { 240, 120, 20 } }, trailWidth = 1.7, trailTime = 0.6, sparks = 16,
	},
	{
		shape = "Gem", glow = "rp", effect = "",
		rows = { "........", ".######.", "#pwprrr#", "########", "#rpprrd#", ".#rprd#.", "..#rd#..", "...##..." },
		palette = { ["#"] = { 95, 5, 35 }, r = { 255, 45, 80 }, p = { 255, 130, 155 }, w = { 255, 255, 255 }, d = { 185, 15, 60 } },
		trail = { { 255, 170, 190 }, { 255, 45, 80 }, { 120, 0, 60 } }, trailWidth = 1.9, trailTime = 0.7, sparks = 22,
	},
	{
		shape = "Lightning Bolt", glow = "gw", effect = "zigzag",
		rows = { "...####.", "..#wg#..", ".#wg#...", "#wggg##.", ".##wgg#.", "..#wg#..", ".#wg#...", ".###...." },
		palette = { ["#"] = { 5, 80, 50 }, g = { 60, 255, 150 }, w = { 225, 255, 235 } },
		trail = { { 255, 255, 255 }, { 60, 255, 150 }, { 0, 150, 255 } }, trailWidth = 2, trailTime = 0.7, sparks = 34,
	},
	{
		shape = "Atom", glow = "bcw", effect = "orbit",
		rows = { ".bb..bb.", "b..bb..b", "b.bccb.b", ".bcwwcb.", ".bcwwcb.", "b.bccb.b", "b..bb..b", ".bb..bb." },
		palette = { b = { 80, 110, 255 }, c = { 120, 225, 255 }, w = { 255, 255, 255 } },
		trail = { { 200, 245, 255 }, { 80, 110, 255 }, { 120, 40, 220 } }, trailWidth = 2.2, trailTime = 0.8, sparks = 26,
	},
	{
		shape = "Infinity", glow = "i", effect = "rainbow",
		rows = { "........", ".ii..ii.", "iwwiiwwi", "iw.ww.wi", "iw.ww.wi", "iwwiiwwi", ".ii..ii.", "........" },
		palette = { i = { 255, 90, 255 }, w = { 255, 255, 255 } },
		trail = { { 255, 80, 80 }, { 255, 220, 60 }, { 80, 255, 120 }, { 70, 170, 255 }, { 200, 80, 255 } }, trailWidth = 2.8, trailTime = 1.1, sparks = 45,
	},
} :: { Art }

function BitArt.cells(bit: number): { Sprites.Cell }
	local art = BitArt.List[bit]
	return Sprites.scan(art.rows, true, function(ch)
		return art.palette[ch], string.find(art.glow, ch, 1, true) ~= nil
	end)
end

return BitArt
