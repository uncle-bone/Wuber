-- Module: Net.Update
-- Purpose: removed newer-Wuber notices. Version helpers stay for compatibility with other modules.
-- API: W.ParseVersion, W.CompareVersions, W.NewerVersion, W.UPDATE_URL, Mod.Why, Mod.Christmas
-- Internals: (none)
-- Uses: Core.Base
-- Later: (none)
-- Events: listens (none); fires (none)
-- Standalone: no
-- Test: tests/net/update_test.lua
-- From: notice removed in 4.2.1

local _, W = ...
local Mod = W.Module("Net.Update", { "Core.Base" })

W.UPDATE_URL = "github.com/uncle-bone/Wuber"

local function parse(v)
	v = W.Str(v)
	if type(v) ~= "string" or #v > 8 then return nil end
	local a, b, c = v:match("^(%d%d?)%.(%d%d?)%.(%d%d?)$")
	if not a then return nil end
	a, b, c = tonumber(a), tonumber(b), tonumber(c)
	return a .. "." .. b .. "." .. c, a * 10000 + b * 100 + c
end

function W.ParseVersion(v) return parse(v) end

local function parseCompare(v)
	v = W.Str(v)
	if type(v) ~= "string" or #v > 32 then return nil end
	local a, b, c, pre = v:match("^(%d%d?)%.(%d%d?)%.(%d%d?)%-(%a[%w%.]*)$")
	if not a then
		a, b, c = v:match("^(%d%d?)%.(%d%d?)%.(%d%d?)$")
	elseif pre:find("..", 1, true) or pre:sub(-1) == "." then
		return nil
	end
	if not a then return nil end
	return tonumber(a) * 10000 + tonumber(b) * 100 + tonumber(c), pre
end

local function preChunks(s)
	local out = {}
	for part in (s .. "."):gmatch("([^.]*)%.") do out[#out + 1] = part end
	return out
end

local function comparePre(pa, pb)
	if pa == pb then return 0 end
	if pa == nil then return 1 end
	if pb == nil then return -1 end
	local aParts, bParts = preChunks(pa), preChunks(pb)
	for i = 1, math.max(#aParts, #bParts) do
		local sa, sb = aParts[i], bParts[i]
		if sa == nil then return -1 end
		if sb == nil then return 1 end
		local na, nb = tonumber(sa), tonumber(sb)
		if na and nb then
			if na ~= nb then return na < nb and -1 or 1 end
		elseif sa ~= sb then
			return sa < sb and -1 or 1
		end
	end
	return 0
end

-- -1, 0 or 1 (a older, the same, newer than b); nil when either isn't a version.
function W.CompareVersions(a, b)
	local na, pa = parseCompare(a)
	local nb, pb = parseCompare(b)
	if not na or not nb then return nil end
	if na ~= nb then return na < nb and -1 or 1 end
	return comparePre(pa, pb)
end

function W.NewerVersion() return nil end
function Mod.Why() return nil end
function Mod.Christmas() end
