-- Module: UI.Clickers
-- Purpose: what the people who click the portal get beside the crew page: their suggested share so far, in a band under the game's
--   trade window; and the count of their clicks. Also the Clickers tab (restored): every Warlock asking for clickers, the nearest
--   first, each with "Offer to click".
-- API: UI.ClickerNotes (ShareLine, ShareBand), Mod.Data, Mod.Acts (offer), Mod.view
-- Internals: shareLine, showShare, wireShare, countClick; BOARD, needText, splitText, boardData, redraw, paint, buildTab
-- Uses: UI.Kit, UI.Driver.Wizard, UI.Driver.ICanClick
-- Later: Net.Clickers (W.Clickers at run time), UI.Window (UI.Page, UI.Act, UI.Refresh at run time)
-- Events: On TRADE_SHOW, Listen DRIVE_CUT, On TRADE_CLOSED (the share), Listen DRIVE_RITUAL (the count), Listen CLICKERS (the board);
--   fires (none)
-- Standalone: no
-- Test: tests/clickers/i_stay_and_click_test.lua, tests/taxi260/b_share_test.lua, tests/clickers/i_click_count_test.lua,
--   tests/clickers/restored_board_test.lua
-- From: new in Wuber 2.5.0
--
local _, W = ...
local Mod = W.Module("UI.Clickers", { "UI.Kit", "UI.Driver.Wizard", "UI.Driver.ICanClick" })
local WizardMod = W.Mod("UI.Driver.Wizard")
local ICanClickMod = W.Mod("UI.Driver.ICanClick")
local T = W.Theme
local UI = W.UI
local L = W.L

local Notes = {}
UI.ClickerNotes = Notes

---------------------------------------------------------------------------
-- (2.6.0) A trade with a crew member during a shift: in the captain's window, a band under the game's trade window with
-- that member's suggested share so far (Drive.Cut, read only; redrawn when the tallies change). Only the captain: the
-- split rule is the captain's setting (a member's own window may hold another one). Only words: Wuber never puts gold in
-- a trade. Nothing shows for anyone outside the crew, with no share, in a raid, or while this player has a ride to pay
-- (the rider's pay strip hangs in the same place).
---------------------------------------------------------------------------

local PAY_STATES = { arrived = true, paying = true }

local function shareLine()
	local DR = W.Drive
	if type(DR) ~= "table" or type(DR.Cut) ~= "function" or type(DR.IsCrewKey) ~= "function" then return nil end
	if type(DR.IsCaptain) ~= "function" or DR.IsCaptain() ~= true then return nil end
	if type(DR.Mode) == "function" and DR.Mode() == "raid" then return nil end
	local ride = W.ride
	if type(ride) == "table" and PAY_STATES[ride.state] and not ride.paid then return nil end
	local name = W.Str(W.UnitName and W.UnitName("NPC"))
	local partner = name and W.Key(name)
	if not partner or partner == W.myKey or not DR.IsCrewKey(partner) then return nil end
	local rows = DR.Cut()
	if type(rows) ~= "table" then return nil end
	for _, r in ipairs(rows) do
		if r.key == partner and (tonumber(r.share) or 0) > 0 then
			return W.Lf("Wuber: suggested share for %s so far: %s", W.ShowName(name, "driver", "full"), W.Money(r.share))
		end
	end
	return nil
end

-- The band's words for the open trade, or nil (any error inside: nil).
function Notes.ShareLine()
	local okLine, line = pcall(shareLine)
	if okLine and type(line) == "string" then return line end
	return nil
end

-- The band under the game's trade window (see above): Notes.ShareLine() are its words.
local BAND = { w = 330, x = 12, y = 7, gap = 8 }
local shareBand
local function showShare()
	local tf = TradeFrame
	if type(tf) ~= "table" or type(tf.IsShown) ~= "function" or W.Plain(tf:IsShown()) ~= true then return end
	local line = Notes.ShareLine()
	if not line then
		if shareBand then shareBand:Hide() end
		return
	end
	if not shareBand then
		local b = CreateFrame("Frame", nil, tf)
		b:SetPoint("TOP", tf, "BOTTOM", 0, -BAND.gap)
		b:SetFrameStrata("DIALOG")
		T.Surface(b, "float")
		b.text = T.Text(b, "sub", "fare", "CENTER", "medium")
		b.text:SetPoint("TOP", b, "TOP", 0, -BAND.y)
		shareBand = b
	end
	shareBand.text:SetText(line)
	shareBand:SetSize(BAND.w, T.FitPart(shareBand.text, BAND.w - 2 * BAND.x) + 2 * BAND.y)
	shareBand:Show()
end
Notes.ShareBand = function() return shareBand end

local function wireShare()
	W.On("TRADE_SHOW", function()
		W.After(0.15, function() W.Safe("crew share", showShare) end)
	end)
	-- the tallies changed (a payment came in) while the trade is open: the "so far" follows
	W.Listen("DRIVE_CUT", function()
		if shareBand and shareBand:IsShown() then W.Safe("crew share", showShare) end
	end)
	W.On("TRADE_CLOSED", function()
		if shareBand then shareBand:Hide() end
	end)
end

---------------------------------------------------------------------------
-- How many portals this character has clicked (W.AddClick: the total and its medals)
---------------------------------------------------------------------------

-- DRIVE_RITUAL "h": a click on the portal during a rider's summon, as every window of the crew hears it. Mine (never my own cast)
-- counts, once per summon; the last 200 summons are remembered. Nothing is sent for it.
local seen, order = {}, {}
local function countClick(phase, data)
	if phase ~= "h" or type(data) ~= "table" or not W.myKey then return end
	if data.helper ~= W.myKey or data.caster == W.myKey then return end
	local ride = data.ride and tostring(data.ride)
	if ride then
		if seen[ride] then return end
		seen[ride] = true
		order[#order + 1] = ride
		if #order > 200 then seen[table.remove(order, 1)] = nil end
	end
	W.AddClick()
end

---------------------------------------------------------------------------
-- The Clickers tab (2.5.0 to 2.9, back in 4.2.1): all Warlocks asking for clickers
---------------------------------------------------------------------------

local ItemAt, CutAfter, Button, Carry = UI.ItemAt, UI.CutAfter, WizardMod.Button, WizardMod.Carry
local People, Words, Say, ROOM = WizardMod.People, WizardMod.Words, WizardMod.Say, WizardMod.ROOM

local BOARD = W.LWords(function() return {
	title = L["Clickers wanted"],
	intro = L["Warlocks who need people to click their summoning portal. Offer to click and they can invite you to their crew."],
	empty = L["No Warlock is asking for clickers right now."],
	note = L["These Warlocks can't summon yet. To book a ride, use the Ride tab."],
	offer = L["Offer to click"],
	offered = L["Offered"],
	tip = L["Click portals for a Warlock. Agree on your share first."],
} end)

local function needText(n)
	return W.Plural(n, "needs %d clicker", "needs %d clickers")
end

-- The Warlock's suggested split (Net.Clickers), or nil (none heard: a 2.5.x Warlock).
local function splitText(sp)
	if type(sp) ~= "table" then return nil end
	if sp.rule == "equal" then return L["suggested split: equal shares"] end
	local caster = tonumber(sp.caster)
	if not caster then return nil end
	return W.Lf("suggested split: clickers share %d%%", math.max(0, math.min(100, 100 - math.floor(caster))))
end

local DOT = " · "

local function boardData(out)
	out = out or {}
	local list = out.rows or {}
	local cl = W.Clickers
	local found = type(cl) == "table" and cl.Built() and ICanClickMod.BoardRows and ICanClickMod.BoardRows() or {}
	local n = 0
	for _, r in ipairs(found) do
		if r.key and r.name then
			n = n + 1
			local it = ItemAt(list, n, r.key)
			it.key, it.name = r.key, r.name
			it.title, it.icon = W.ShowName(r.name, "clicker", "as"), "summon"
			local sub = r.place or ""
			if r.need then sub = sub .. DOT .. needText(r.need) end
			if r.age then sub = sub .. DOT .. W.Ago(r.age) end
			local split = splitText(r.split)
			if split then sub = sub .. DOT .. split end
			it.sub, it.tip = sub, BOARD.tip
			it.offer = Button(it.offer, r.offered and BOARD.offered or BOARD.offer, "offer", Carry(it.offer, r.key, r.name),
				BOARD.tip, r.offered or nil)
		end
	end
	CutAfter(list, n)
	out.rows = list
	out.title, out.intro, out.empty, out.note = BOARD.title, BOARD.intro, BOARD.empty, BOARD.note
	return out
end

function Mod.Data(_, out) return boardData(out) end

Mod.Acts = {}
local Acts = Mod.Acts
local paint

local function redraw(ok, why)
	if type(UI.Refresh) == "function" then UI.Refresh(true)
	elseif Mod.view then W.Safe("clickers board", paint, Mod.view) end
	if ok then return true end
	return false, why
end

local AGAIN = 61
-- One whisper to the Warlock on the row; a minute later they can be told again.
function Acts.offer(a)
	local cl = W.Clickers
	if type(cl) ~= "table" or not cl.Built() then return redraw(false, "off") end
	local ok, why = cl.Offer(a and a.key)
	if ok then
		W.After(AGAIN, function()
			if Mod.view and Mod.view.frame:IsVisible() then W.Safe("clickers board", paint, Mod.view) end
		end)
	end
	return redraw(ok, why)
end

paint = function(v)
	local d = boardData(v.data)
	v.data = d
	local n = #d.rows
	v.still:Drawn(d.rows)
	v.intro:SetText(d.intro)
	v.note:SetText(d.note)
	v.intro:SetShown(n > 0)
	v.rows:SetShown(n > 0)
	v.rows:Set(d.rows)
	Say(v.empty, n == 0 and d.empty or nil)
	v.note:SetShown(n > 0)
	v.column:Layout()
end

local function buildTab(body)
	local page = UI.Page(body, { title = BOARD.title, root = true })
	Mod.view = page
	local still = UI.Still(Mod)
	page.still = still
	local c = page.column
	c.cue = true -- (the list may go on under the edge)
	page.intro = c:Add(Words(c, "sub", "quiet", "LEFT"), { gap = ROOM.section })
	page.intro:SetText(BOARD.intro)
	page.rows = c:Add(People(c.body, still, { "button" }), { gap = "gap.usual" })
	page.empty = c:Add(Words(c, "sub", "quiet", "LEFT"), { gap = ROOM.section })
	page.note = c:Add(Words(c, "caption", "quiet", "LEFT"), { gap = ROOM.section })
	page.note:SetText(BOARD.note)
	page.enter = function()
		still:Moved()
		c.scroll:ScrollTo(0, true)
	end
	page.update = function() paint(page) end
	page.home = function()
		if c.scroll and c.scroll.ScrollTo then c.scroll:ScrollTo(0, true) end
	end
	page:Open()
	return page
end

W.Listen("CLICKERS", function()
	if Mod.view and Mod.view.frame:IsVisible() then redraw(true) end
end)

W.OnLogin(function()
	wireShare()
	W.Listen("DRIVE_RITUAL", function(_, phase, data) W.Safe("portal click", countClick, phase, data) end)
	if type(W.Clickers) == "table" and W.Clickers.Built() and type(UI.AddTab) == "function" then
		UI.AddTab("Clickers", buildTab)
	end
	W.Every(10, function()
		if Mod.view and Mod.view.frame:IsVisible() then W.Safe("clickers board", paint, Mod.view) end
	end)
end)
