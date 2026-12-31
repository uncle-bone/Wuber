-- The rising sounds of a run of fares stop before the ready check and the raid warning (W.SOUND.fare7 and fare8).
local T = ...
local test, eq, ok = T.test, T.eq, T.ok

test("fare sounds 2931: a long run of fares never plays the ready check or the raid warning", function()
	local w = T.newWorld()
	local c = w:addClient(T.ANITA, { spot = "Orgrimmar", class = "WARLOCK", level = 60 })
	local W = c.W
	w:advance(1)
	local n, last = #c.sounds, nil
	for i = 1, 12 do
		W.Fire("DRIVE_PAID", "Rider " .. string.char(64 + i), 8000, 0, nil, true, "t", 8000)
		w:advance(0.1)
		last = c.sounds[#c.sounds]
		eq(last, W.SOUND["fare" .. math.min(i, 6)], "fare " .. i)
		w:advance(60)
	end
	ok(#c.sounds >= n + 24, "each fare has its sound and its step")
	for i = n + 1, #c.sounds do
		ok(c.sounds[i] ~= W.SOUND.fare7 and c.sounds[i] ~= W.SOUND.fare8, "sound " .. i)
	end
	T.clean(w)
end)
