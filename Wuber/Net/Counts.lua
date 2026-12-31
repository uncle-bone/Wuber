-- Module: Net.Counts
-- Purpose: removed summon-count history list and count clamping. Summon counts heard are shown as heard.
-- API: W.CountBelieved
-- Internals: Mod.clock, Mod.mostEver (Drive.Rank still uses them for its own saved count sanity)
-- Uses: Core.Base
-- Later: (none)
-- Events: listens (none); fires (none)
-- Standalone: no
-- Test: tests/net/counts_296_test.lua
-- From: count list removed in 4.2.1

local _, W = ...
local Mod = W.Module("Net.Counts", { "Core.Base" })

Mod.SINCE = 1795132800 -- 20 Nov 2026

local function clock()
	local fn = rawget(_G, "GetServerTime")
	local ok, t = pcall(fn)
	t = ok and W.Num(t) or nil
	return (t and t >= Mod.SINCE) and t or nil
end
Mod.clock = clock

function Mod.mostEver(t) return math.floor(300 + math.max(0, t - Mod.SINCE) * 300 / 86400) end

-- W.CountBelieved(key, heard[, kind]) -> the count as heard. No saved list, no clamping, no hiding.
function W.CountBelieved(key, heard, kind)
	if type(heard) ~= "number" or heard < 0 or heard ~= math.floor(heard) then return nil end
	return heard
end
