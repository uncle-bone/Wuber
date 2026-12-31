-- Clickers board restored (31 Dec): the Clickers tab lists every Warlock asking for clickers and lets anyone offer
-- to click without first joining the available list. Loaded by tests/run.lua with its helper table T.
local T = ...
local test, eq, ok = T.test, T.eq, T.ok
local ANA, BEA, CAL, DAN = "Ana Smith", "Bea Jones", "Cal Brown", "Dan Clicker"
local SPOT = "Undercity"

local function key(name) return (name:lower():gsub("[%s%-]+", " ")) end
local function shown(f) return f ~= nil and f:IsVisible() == true end

local function verbs(w, from, verb, chat)
	local n = 0
	for _, e in ipairs(T.msgs(w, "H", from, chat or "CHANNEL")) do
		if (chat == "WHISPER" or e.target == nil or type(e.target) == "number") and T.fields(e)[3] == verb then n = n + 1 end
	end
	return n
end

-- A short-crewed Warlock who asks for clickers, and a Mage who has not pressed "I can click".
local function setup()
	local w = T.newWorld()
	local crew = { { name = BEA, role = "helper", app = false }, { name = CAL, role = "helper", app = false } }
	local chars = { [key(ANA)] = { captain = "", wizard = true, crew = crew } }
	local a = w:addClient(ANA, { spot = SPOT, class = "WARLOCK", saved = { Wuber = { chars = chars } } })
	a.crewRule = true
	local d = w:addClient(DAN, { spot = "Orgrimmar", class = "MAGE" })
	for _, n in ipairs({ BEA, CAL }) do w:addBot(n, { spot = SPOT, class = "MAGE" }) end
	T.settle(w)
	w:group({ ANA, BEA })
	w:advance(2)
	return w, a, d
end

local function boardTab(c)
	for _, tab in ipairs(c.W.UI.state.tabs) do
		if tab.name == "Clickers" then return tab end
	end
end

local function openBoard(w, c)
	c.W.UI.Toggle(true)
	w:advance(3)
	local tab = boardTab(c)
	ok(shown(tab and tab.button), "the Clickers tab is in the tab bar")
	c:clickOn(tab.button)
	w:advance(1)
	eq(c.W.UI.state.tab, "Clickers", "a press opens the Clickers tab")
	return c.W.Mod("UI.Clickers").view
end

test("restored clickers board: the Clickers tab lists every Warlock asking and sends one offer without joining the list", function()
	local w, a, d = setup()
	a.W.Clickers.Ask(true)
	w:advance(2)
	local v = openBoard(w, d)
	ok(shown(v and v.frame), "the board page is shown")
	eq(#v.data.rows, 1, "one Warlock is asking")
	eq(v.data.rows[1].name, ANA, "the asking Warlock is listed")
	eq(v.data.rows[1].title, ANA, "by name")
	ok(tostring(v.data.rows[1].sub):find(SPOT, 1, true), "with their zone: " .. tostring(v.data.rows[1].sub))
	ok(tostring(v.data.rows[1].sub):find("needs 1 clicker", 1, true), "and how many clickers they need: " .. tostring(v.data.rows[1].sub))
	eq(d.W.Clickers.IsAvailable(), false, "the viewer did not have to join the available list")
	eq(verbs(w, DAN, "V"), 0, "and nothing says that they can click")
	local row = v.rows:Row(key(ANA))
	ok(row and shown(row.btn) and row.btn.label:GetText() == "Offer to click", "the row has Offer to click")
	d:clickOn(row.btn)
	w:advance(2)
	eq(verbs(w, DAN, "O", "WHISPER"), 1, "a click sends one offer by whisper")
	eq(#a.W.Clickers.Offers(), 1, "the Warlock hears the offer")
	eq(row.btn.label:GetText(), "Offered", "and the row says so")
	d:clickOn(row.btn)
	w:advance(2)
	eq(verbs(w, DAN, "O", "WHISPER"), 1, "a second click sends nothing")
	a.W.Clickers.Ask(false)
	w:advance(3)
	eq(#v.data.rows, 0, "a Warlock who stops asking leaves the board")
	ok(not shown(v.rows) and shown(v.empty), "the empty state comes back")
	T.clean(w)
end)

test("restored clickers board: the tab says nobody is asking, and fills when a Warlock starts asking", function()
	local w, a, d = setup()
	local v = openBoard(w, d)
	eq(#v.data.rows, 0, "nobody is on the board")
	ok(shown(v.empty) and v.empty:GetText() == "No Warlock is asking for clickers right now.", "the empty state says so")
	a.W.Clickers.Ask(true)
	w:advance(2)
	eq(#v.data.rows, 1, "the asking Warlock appears")
	eq(v.data.rows[1].name, ANA, "the Warlock")
	ok(not shown(v.empty), "the empty state goes")
	T.clean(w)
end)

test("restored clickers board: rows are nearest first, skip blocked and ignored players, show plural and split text, and offers expire", function()
	local w, _, d = setup()
	local W = d.W
	local Net = W.Mod("Net.Clickers")
	local here = d.env.C_Map.GetBestMapForUnit("player")
	local world = { [here] = { 1, 0, 0 }, [9001] = { 1, 500, 0 }, [9004] = { 1, 1000, 0 }, [9005] = { 1, 1500, 0 },
		[9002] = { 1, 4000, 0 }, [9003] = { 0, 10, 0 } }
	W.WorldPos = function(map) local p = world[map] if p then return p[1], p[2], p[3] end end
	local function hear(name, place, map, need, split)
		Net.heard(name .. "-Realm", name, key(name), { "A", place, tostring(map), tostring(need or 1), W.Faction(), "30", split }, "CHANNEL")
	end
	hear("Far Off", "Gadgetzan", 9002)
	hear("Other Land", "Stratholme", 9003)
	hear("Close By", "Ratchet", 9001)
	hear("Need Two", "Ratchet", 9004, 2, "c40")
	hear("Equal Split", "Ratchet", 9005, 1, "e")
	hear("Right Here", "Orgrimmar", here)
	hear("Bloc Ked", "Orgrimmar", here)
	hear("Ig Nored", "Orgrimmar", here)
	W.Drive.db.blocklist[key("Bloc Ked")] = { name = "Bloc Ked" }
	d.env.C_FriendList = d.env.C_FriendList or {}
	d.env.C_FriendList.IsIgnored = function(name) return name == "Ig Nored" end
	local v = openBoard(w, d)
	local names = {}
	for i, r in ipairs(v.data.rows) do names[i] = r.name end
	eq(table.concat(names, ", "), "Right Here, Close By, Need Two, Equal Split, Far Off, Other Land",
		"nearest first, with the blocked and the game-ignored left out")
	local sub = v.data.rows[3].sub
	ok(sub:find("needs 2 clickers", 1, true), "the plural count: " .. tostring(sub))
	ok(sub:find("just now", 1, true), "the age: " .. tostring(sub))
	ok(sub:find("suggested split: clickers share 60%", 1, true), "the clickers' split: " .. tostring(sub))
	ok(v.data.rows[4].sub:find("suggested split: equal shares", 1, true), "the equal split: " .. tostring(v.data.rows[4].sub))
	local row = v.rows:Row(key("Right Here"))
	ok(row and shown(row), "the nearest Warlock has a row")
	d:clickOn(row.btn)
	w:advance(2)
	eq(row.btn.label:GetText(), "Offered", "the button says Offered")
	w:advance(63)
	eq(row.btn.label:GetText(), "Offer to click", "after a minute the button is back")
	T.clean(w)
end)

test("restored clickers board: Streaming hide names calls askers Clickers, and the split shows the clickers' share", function()
	local w, _, d = setup()
	local W = d.W
	W.db.streamHide = true
	local Net = W.Mod("Net.Clickers")
	local function hear(name, split)
		Net.heard(name .. "-Realm", name, key(name), { "A", SPOT, "0", "1", W.Faction(), "30", split }, "CHANNEL")
	end
	hear("Hundred Caster", "c100")
	hear("Zero Caster", "c0")
	local v = openBoard(w, d)
	eq(#v.data.rows, 2, "two Warlocks are asking")
	local byName = {}
	for _, r in ipairs(v.data.rows) do byName[r.name] = r end
	local h, z = byName["Hundred Caster"], byName["Zero Caster"]
	ok(h and z, "both are listed")
	ok(tostring(h.title) ~= "Hundred Caster" and tostring(h.title):find("^Clicker %d+$"),
		"a hidden name is Clicker N, not a driver: " .. tostring(h.title))
	eq(W.streamAlias.count.clicker, 2, "both are counted as clickers")
	ok(tostring(h.sub):find("clickers share 0%", 1, true), "a 100% caster share leaves the clickers 0%: " .. tostring(h.sub))
	ok(tostring(z.sub):find("clickers share 100%", 1, true), "a 0% caster share leaves the clickers 100%: " .. tostring(z.sub))
	T.clean(w)
end)
