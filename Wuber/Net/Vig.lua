-- Module: Net.Vig
-- Purpose: removed. Wuber 4.2.1 has no VIG key, proof exchange, mark, badge, look or priority.
-- API: (none)
-- Internals: (none)
-- Uses: Core.Base
-- Later: (none)
-- Events: listens (none); fires (none)
-- Standalone: no
-- Test: tests/net/vig_test.lua
-- From: VIG removed in 4.2.1

local _, W = ...
local Mod = W.Module("Net.Vig", { "Core.Base" })

-- Kept only so old callers and the module tick list find harmless functions.
function Mod.tick() end
function W.VigOther() return false end
function W.VigLooks() return false end
