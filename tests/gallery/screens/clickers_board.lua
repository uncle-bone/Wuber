-- Rider or driver: the Clickers tab (UI/Clickers.lua), where every Warlock asking for clickers is listed, nearest first,
-- with Offer to click. Two states: nobody asking, and three Warlocks with the count, age and split lines.
local function key(name) return (name:lower():gsub("[%s%-]+", " ")) end
local HEAD = "Clickers wanted"
local INTRO = "Warlocks who need people to click their summoning portal. Offer to click and they can invite you to their crew."
local EMPTY = "No Warlock is asking for clickers right now."
local NOTE = "These Warlocks can't summon yet. To book a ride, use the Ride tab."
local SOME = {
	{ "Bea Jones", "Undercity", 1, 0, true, { rule = "clicks", caster = 40 } },
	{ "Cal Brown", "Stratholme", 2, 120, false, { rule = "equal" } },
	{ "Dan Moor", "Gadgetzan", 1, 300, false },
}
return {
	id = "clickers_board",
	title = "Clickers wanted",
	side = "driver",
	class = "MAGE",
	files = { "UI/Clickers.lua" },
	parent = "window",
	views = { "folded" },
	words = { folded = 110 },
	-- d: rows = { { name, place, need, age, offered, split } }
	data = function(g)
		local d, W = g.data or {}, g.W
		W.SetAdvanced(false)
		W.Clickers.List = function()
			local out = {}
			for i, r in ipairs(d.rows or {}) do
				out[i] = { key = key(r[1]), name = r[1], place = W.PlaceLabel(r[2]), mapID = 0,
					need = r[3] or 1, age = r[4] or 0, offered = r[5] == true, split = r[6] }
			end
			return out
		end
	end,
	open = function(g)
		g.UI.SelectTab("Clickers")
		g.wait(1)
	end,
	frame = function(g) return g.W.Mod("UI.Clickers").view.frame end,
	states = {
		{ id = "empty", title = "nobody is asking", data = { rows = {} }, shows = { HEAD, EMPTY } },
		{ id = "some", title = "three are asking, one was offered to", data = { rows = SOME },
			shows = { HEAD, INTRO, NOTE, "Bea Jones", "Cal Brown", "Dan Moor", "Offer to click", "Offered" } },
	},
	allow = {
		{ kind = "clipped", state = "some", locale = "esES,esMX", words = { NOTE },
			reason = "the note under the three rows reaches the bottom edge of the scroll view in Spanish; whole once scrolled" },
	},
}
