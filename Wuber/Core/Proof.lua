-- Module: Core.Proof
-- Purpose: removed. Wuber 4.2.1 ships no VIG signed key, no VIG proof checker and no VIG badge.
-- API: (none)
-- Internals: (none)
-- Uses: Core.Base
-- Later: (none)
-- Events: listens (none); fires (none)
-- Standalone: no
-- Test: tests/core/proof_test.lua
-- From: VIG removed in 4.2.1

local _, W = ...

W.Module("Core.Proof", { "Core.Base" })
