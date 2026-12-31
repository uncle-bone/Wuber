local T = ...
local test, eq, ok = T.test, T.eq, T.ok

-- The trade for a rider who has landed opens one second after the landing. When no trade window comes (the rider's screen is
-- still loading) it is asked for again after two seconds, twice at most; a trade that did open keeps the old pace.
local function ride(open)
	local w = T.newWorld()
	local a = T.driver(w, T.ANITA, { spot = "Ratchet", shards = 9 })
	local r = T.rider(w, nil, { spot = "Orgrimmar" })
	T.settle(w)
	T.goOnline(a)
	w:advance(3)
	ok(T.requestVia(r, "anita lift"), "the rider books")
	w:advance(8)
	local DR = a.W.Drive
	local c = DR.customers[r.W.myKey]
	ok(c and c.state == "joined", "in the group")
	local at, real = {}, a.env.InitiateTrade
	a.env.InitiateTrade = function(unit)
		at[#at + 1] = a.W.Now() - c.arrivedAt
		if open(#at) then real(unit) end
	end
	c.tries, c.caster = 1, a.W.myKey
	DR.SetState(c, "summoning")
	w:move(r.player.name, "Ratchet")
	for _ = 1, 100 do
		w:advance(0.1)
		if c.state == "arrived" then break end
	end
	eq(c.state, "arrived", "landed")
	return w, a, r, c, at
end

test("landed: the trade opens about a second later, once", function()
	local w, a, _, _, at = ride(function() return true end)
	w:advance(0.8)
	eq(#at, 0, "not before the second is over")
	w:advance(0.5)
	eq(#at, 1, "then at once")
	ok(at[1] >= 1 and at[1] <= 1.3, "a second after landing: " .. tostring(at[1]))
	ok(a.W.Drive.trade and a.W.Drive.trade.ours, "it is known as the trade Wuber asked for")
	w:advance(15)
	eq(#at, 1, "an open trade is not asked for again")
	T.clean(w)
end)

test("landed: no trade window came, so it is asked for again two seconds later", function()
	local w, a, _, c, at = ride(function(n) return n >= 2 end)
	w:advance(5)
	eq(#at, 2, "a second time")
	ok(at[2] - at[1] >= 2 and at[2] - at[1] <= 3.1, "soon: " .. tostring(at[2] - at[1]))
	ok(a.W.Drive.trade, "the trade is open")
	eq(c.tradeTries, 1, "the one that missed is not held against the rider")
	T.clean(w)
end)

test("landed: a rider who cannot trade is not asked without end", function()
	local w, _, _, _, at = ride(function() return false end)
	w:advance(15)
	eq(#at, 3, "the first and two more")
	w:advance(60)
	eq(#at, 4, "and the second try of before, twenty seconds later; then no more")
	T.clean(w)
end)

test("landed: a trade the rider closed is opened again after twenty seconds, not after two", function()
	local w, a, r, _, at = ride(function() return true end)
	w:advance(3)
	eq(#at, 1, "opened")
	r.env.CancelTrade()
	w:advance(12)
	ok(not a.W.Drive.trade, "closed")
	eq(#at, 1, "left alone")
	w:advance(12)
	eq(#at, 2, "once more")
	T.clean(w)
end)

test("landed: switched off, or given as a gift in that second, no trade opens", function()
	local w, a, _, _, at = ride(function() return true end)
	a.W.db.drive.opts.autoTrade = false
	w:advance(10)
	eq(#at, 0, "switched off")
	local w2, _, _, c2, at2 = ride(function() return true end)
	c2.gifted = true
	w2:advance(10)
	eq(#at2, 0, "a gift")
end)

test("landed: two riders at once: nobody else is asked while the first one's window is still on its way", function()
	local w = T.newWorld()
	local a = T.driver(w, T.ANITA, { spot = "Ratchet", shards = 9 })
	local r1 = T.rider(w, nil, { spot = "Orgrimmar" })
	local r2 = T.rider(w, "Dan Miller", { spot = "Orgrimmar" })
	T.settle(w)
	T.goOnline(a)
	w:advance(3)
	local DR = a.W.Drive
	local cs = {}
	for i, r in ipairs({ r1, r2 }) do
		ok(T.requestVia(r, "anita lift"), "rider " .. i .. " books")
		w:advance(8)
		cs[i] = DR.customers[r.W.myKey]
		if not cs[i] then w:chatFrom(r.player.name, "inv", "WHISPER") w:advance(8) cs[i] = DR.customers[r.W.myKey] end
	end
	for i = 1, 60 do if cs[1].state == "joined" and cs[2] and cs[2].state == "joined" then break end w:advance(1) end
	eq(cs[1].state .. " " .. cs[2].state, "joined joined", "both in the group")
	local n, pending, twice, real = 0, false, false, a.env.InitiateTrade
	a.env.InitiateTrade = function(unit)
		n = n + 1
		if pending then twice = true end
		pending = true
		a.W.After(0.3, function() pending = false real(unit) end)
	end
	for i, r in ipairs({ r1, r2 }) do
		cs[i].tries, cs[i].caster = 1, a.W.myKey
		DR.SetState(cs[i], "summoning")
	end
	w:move(r1.player.name, "Ratchet") w:move(r2.player.name, "Ratchet")
	w:advance(5)
	eq(cs[1].state .. " " .. cs[2].state, "arrived arrived", "both landed")
	eq(twice, false, "no second request while one is on its way")
	eq(n, 1, "one request, one window")
	eq(DR.trade and DR.trade.ours, true, "and it is known as Wuber's own")
	T.clean(w)
end)
