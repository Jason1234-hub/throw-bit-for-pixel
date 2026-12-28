--!strict
-- World positions shared by server and client. Players throw toward +Z.
local Layout = {}

Layout.PLOTS = 6
Layout.PLOT_WIDTH = 60
Layout.PLOT_DEPTH = 64
Layout.FENCE_Z = -1 -- the throwing line; players stay behind it

function Layout.laneX(plot: number): number
	return (plot - (Layout.PLOTS + 1) / 2) * Layout.PLOT_WIDTH
end

function Layout.throwOrigin(plot: number): Vector3
	return Vector3.new(Layout.laneX(plot), 5, -4)
end

function Layout.landing(plot: number, studs: number, sideways: number): Vector3
	return Vector3.new(Layout.laneX(plot) + sideways, 0, studs)
end

function Layout.spawnCFrame(plot: number): CFrame
	local at = Vector3.new(Layout.laneX(plot), 4, -10)
	return CFrame.lookAt(at, at + Vector3.zAxis)
end

function Layout.trainPad(plot: number): Vector3
	return Vector3.new(Layout.laneX(plot) + 21, 0, -14)
end

function Layout.chest(plot: number): Vector3
	return Vector3.new(Layout.laneX(plot) - 22, 0, -5.5)
end

-- Pixel size for a hero in the rack; detail is Sprites.PIXEL of its bit depth. Small ones look small, big ones still fit their slot.
function Layout.rackPixel(columns: number, detail: number): number
	return math.min(0.65 * detail, 8.4 / columns)
end

-- Pen slots: two rows of six behind the player, facing the field.
function Layout.slotCFrame(plot: number, slot: number): CFrame
	local col = (slot - 1) % 6
	local row = math.floor((slot - 1) / 6)
	local at = Vector3.new(Layout.laneX(plot) + (col - 2.5) * 9, 1 + row * 3, -34 - row * 14)
	return CFrame.lookAt(at, at + Vector3.zAxis)
end

return Layout
