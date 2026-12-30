# Brief for everyone who builds a task (minigame)

Read: CLAUDE.md, in docs/CONTRACT.md the section "Departments (after the story day)", `src/client/TaskCtx.luau`, the file of your department in `src/shared/depts/`.
As examples of the wanted quality: `src/client/tasks/WallBuilder.luau` (3D on the Board, with `BoardKit`) or `SignalSwitcher.luau` (screens). Grep in them, do not read all of it.
Open only what you need. Never read *.rbxm or src/vendor. No git commands. No own subagents.

The game: IT apprentice at eurofunk (makes control rooms for emergency services), goes through all departments, later becomes CEO. The user wants top quality:
gameplay and GUI count as much as graphics, "100x better", "details details details". Tasks must be fun to repeat 20 times.
PC only: mouse and keyboard, 1280x720 to 2560x1440 and 16:10. Private game: no real people, no real customers or places, no real security details, no emergency numbers, no sirens.
Texts: simple English with some German work words, dry friendly humour, no em dashes.

A task = `src/client/tasks/<Id>.luau` + pure rules `src/shared/tasks/<Id>Logic.luau` + `tests/tasks/<Id>.luau` + robot `tests/sim/tasks/<Id>.luau`. TaskHost does briefing, header, stars, result, exam.
Prefer real 3D things on the `Board` of the station over flat screens, big and readable, with light and movement. The Board is `ctx.board`; without it build your own in `ctx.world`.
Everything important must be visible at 16:9 and 16:10 without being cut at the screen edge and must stay below the host's header (about the top 12 % of the screen).
Game feel: hover states, springy movement, sounds with `Bus.fire("Sound", key)` (keys in src/shared/SoundMap.luau), combo through `ctx.good`, clear mistakes that explain themselves, a satisfying final moment of about 2 s, then `ctx.finish()`.
Levels: 1 teaches by itself and has no time pressure, 2 is richer, 3 has a real new twist. 40 to 90 s a round. Always solvable, all randomness from `ctx.random`, big variety between seeds.
Tools the player may own: `ctx.tools.MSol` (Magnetic Gloves: snap from further away). The Backup Line is handled by the host.
You may change your task's entry in the department file (how, keys, levels, short, minSeconds, three, two).

Test: logic over hundreds of seeds for all levels; `lune run tests/sim/tasks.luau <Id>:1 <Id>:2 <Id>:3` with real mouse and key input, 0 problems, also without station; stylua, selene, luau-lsp clean (commands in /home/user/tools/README.md), `lune run tests/departments.luau` green.
Look at your work with build/taskpics (README there; copy it to an own folder in /tmp and change the paths, several people use it at the same time): render pictures of all levels (scene from the fake Roblox to .rbxlx, then /home/user/tools/render/render.sh; or build/ui/extra + build/ui/shoot.sh for screens), judge them critically, improve at least two rounds. Save 3 final 16:9 pictures as out/task-<id>-1.png to -3.png (one per level, middle of the game).
Work only in your own files; wishes for other files go into the report. Report: at most 20 terse lines: what works, how tested, what is open, what others must change.

Lessons from earlier tasks: nothing important above y = 82 % of the screen (header); `print` nothing; loops in robots always need a time limit; use `me:key(name, "Begin"/"End")` for holding keys;
a repair or finish must ignore input that comes after it; run at most 5 robots at the same time (memory). Save tokens: do not print whole files, look at pictures as one contact sheet.
