# Wuber

Wuber is a community continuation of the World of Warcraft addon for calling a
Warlock summon like a ride: see who is online, where they are and their price,
and request a summon with a click. Drivers can use it too.

This repository continues the code released as free software in upstream
v4.2.0, maintained by Uncle Bone. It is a continued version of the addon, not
a GitHub fork: it is a separate repository that carries the final 4.2.0 code
forward under the same addon name and `Wuber/` folder. It is not an official
release from the original creator. Licence and third-party terms are kept in
[NOTICE](NOTICE) and [LICENSE](LICENSE). This repository imports the upstream
v4.2.0 files without its commit history.

## Status

- Licence: GPL-3.0-only. See [LICENSE](LICENSE).
- Release: 4.2.1 (re-release of the 4.2.0 code under the same name and folder).
- Maintainer and contact: Uncle Bone, https://github.com/uncle-bone/Wuber.
- The original CurseForge listing, website, Discord, YouTube channel, logo and
  other project assets were not transferred. This project does not claim them.
- Removed in 4.2.1: VIG (key, proof, badge, priority), founder perks
  (characters, crown, tie-break, private directory), the starter driver list,
  hidden-driver and summon-count lists, and newer-Wuber notices. The addon
  still ships `Wuber/Wuber.toc` and the `Wuber/` folder name.

## Install (manual)

Copy the `Wuber/` folder into:

```
World of Warcraft/_retail_/Interface/AddOns/Wuber/
```

The folder must contain `Wuber.toc` directly. Enable **Wuber** in the AddOns
list at the character screen.

## Checks

The project needs PUC-Rio Lua 5.1 (LuaJIT is not a substitute for the test
suite) and Python 3 for the helper checks.

```sh
lua5.1 tools/check.lua
python3 scrub-check.py . --patterns scrub-patterns.public.txt
python3 tools/release-text-check.py --release
python3 tools/test_safety_list_check.py
```

The full Lua test suite is large. Run only focused tests during development.
Hosted CI runs the quick checks above and the safety-list check; it does not
run the full Lua suite. See [AGENTS.md](AGENTS.md) and
`.agents/skills/wow-addon-workflow/SKILL.md` for the project rules.

## Credits

Maintained by Uncle Bone (https://github.com/uncle-bone/Wuber). Third-party
licences are listed in [NOTICE](NOTICE) and the addon's licence files.
