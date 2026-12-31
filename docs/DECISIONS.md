# Decisions

Newest first. Each entry: date, what was decided, why, who decided, and how hard it is to undo.

- **2026-12-31 · The crowd can grow to about twice the usual** (PM guess). It builds up over several happy evenings and stops when the market can't keep that many people happy. #19 measures whether the lot can hold them. Easy to change.
- **2026-12-31 · The next stalls are taiyaki, a shooting gallery, and toys and masks** (PM guess). Each asks something else of the layout: no benches needed, noticed from far off, or bought on the way out. Easy to change.
- **2026-12-31 · The summary covers the lot until you go on** (Claude). It says what the night was like, so it shouldn't be missed or go stale while you build. Rearranging goes on in the next evening. Easy to change.
- **2026-12-31 · One remark a night, about what matters most** (Claude). In this order: nothing to buy, a stall nobody can reach, seats when three in ten people found none, a stall fewer than four in ten noticed, giving up in a queue, and otherwise which stalls were noticed most and least. A stall that was moved or placed during the night isn't judged, and a cause is only named if nothing changed all night. Easy to change: it is all in `NightSummary`.
- **2026-12-31 · People leave happy, content or disappointed** (Claude). Happy is the mood that shows a heart, disappointed is worse than when they came. Benches earn nothing, so this is where they show. Easy to change.
- **2026-12-31 · Things that are too expensive can still be picked up** (Claude). The cost turns red, and the note at the mouse says what is missing. Easy to change.
- **2026-12-31 · A happy evening will bring more people the next one** (PM guess). Benches and a pleasant layout then pay off, which they don't yet. A bad evening never brings fewer than the usual crowd, so the game stays cosy. To be built first in stage B. Easy to change.
- **2026-12-31 · You have to be in front of a stall to see what it sells** (Claude). From beside or behind it hardly shows; food can still be smelled. Replayed nights showed that which way a stall faced made almost no difference before. Easy to change.
- **2026-12-31 · People notice less at a glance, and stalls serve faster** (Claude). Nearly everyone used to find every lit stall and then wait in line, so queues hid what the layout did. Stalls without a lantern show clearly better than before, so light helps without being everything. The price is that people now rarely give up in a queue, so queues cost little. Easy to change: all of it is in `CrowdTuning`.
- **2026-12-31 · People behind a stall show through it** (Claude). Only the hidden part of a person is drawn, faintly and with a light outline. The view can't be rotated, so the queue at a stall facing away could not be seen otherwise. Easy to change.
- **2026-12-31 · At most six reactions show at once** (Claude). Bad news goes before good, and "noticed" gives way first. They last the same real time at every speed, so at 4× more of them are left out. Easy to change.
- **2026-12-31 · The evening runs from 18:00 to 21:00** (Claude), one minute a second at normal speed. Only the clock says so. Easy to change.
- **2026-12-31 · Z, X and C set the speed, Space pauses, O opens** (Claude). The number keys already pick things to place. Easy to change.
- **2026-12-31 · Distance to a bench puts people off gradually** (PM guess; the numbers are Claude's). Before, a bench was either in reach or ignored, which a player can't see or learn from. Half of the people who want a seat will walk 6 cells of path to one, or about 4 cells of bare ground. They only weigh up the nearest free bench, so many benches far away don't make up for the distance. Easy to change.
- **2026-12-31 · The same seed brings the same people** (Claude). Each visitor has their own random numbers, so two layouts can be compared without luck getting in between. Easy to change, but replayed nights would become noisier.
- **2026-12-31 · A moved stall has to be noticed again** (Claude). Its queue breaks up and people forget it, because they only know what they can notice. Easy to change.
- **2026-12-31 · Someone walled in squeezes out between things** (Claude). Building a wall is allowed, but nobody may be trapped. It is the only time a visitor can be where something stands. Easy to change.
- **2026-12-31 · Clicking a selected thing again picks what is behind or under it** (Claude). Stalls hide benches and paths, and the view can't be rotated. Easy to change.
- **2026-12-31 · Turning a placed stall skips ways that don't fit** (Claude). A half turn always fits, so the button always does something. Easy to change.
- **2026-12-31 · Paths may cross the gate** (builder's choice, PM agrees). A path that starts at the gate is the natural thing to draw, and it blocks nobody. Everything else is refused there. Easy to change.
- **2026-12-31 · Placeholder art is small models painted by code** (Claude). All four facings come from one model, and dusk is one setting. Easy to replace: pictures are asked for by item and facing, so final art can come from files instead.
- **2026-12-31 · The picture only scales by whole numbers** (Claude). Pixels stay even, and a window that isn't a multiple of 640×360 shows more of the neighbourhood instead. Easy to change.
- **2026-12-31 · You can rearrange while the market is open** (PM guess). Moving a lantern and watching the crowd shift is the heart of the game, so don't make people wait for the next night. Undoing it is easy; adding it later would not be.
- **2026-12-31 · Visitors only know what they can notice** (PM guess). They head for light they can see and food they can smell, not for the best stall on the lot. That is what makes position matter. Medium to undo: the crowd rules rest on it.
- **2026-12-31 · Stalls have a front** (PM guess). A stall covers 2×1 cells and faces one of four ways; people queue and buy at the front. Lanterns and benches cover one cell. Paths are ground: people prefer them, and things may stand on them. Medium to undo.
- **2026-12-31 · The station is off the upper-left edge** (PM guess). Visitors come and go through a gate at cells (0, 5) and (0, 6) of the 12×12 lot. Easy to change.
- **2026-12-31 · The market takes a share of each sale** (PM guess). Vendors own the stalls, so the player is the organiser from the first build. 30% to begin with; rent comes in stage C. Easy to change.
- **2026-12-31 · Removing something gives all its money back** (PM guess). Keeps experimenting free and means nobody can get stuck without money. Easy to change.
- **2026-12-31 · A night is about three minutes** (PM guess), with pause and faster speeds. Easy to change.
- **2026-12-31 · A bigger first milestone** (owner). The three stages and what's in them are Claude's guess, and easy to change.
- **2026-12-31 · Godot 4.8 with GDScript** (owner, on Claude's advice). Free, strong at 2D, text files, and it builds for Windows from Linux. Hard to undo.
- **2026-12-31 · Builds are made on the owner's own machine and uploaded to GitHub Releases** (Claude). The GitHub login there can't add Actions workflows. Easy to change.
- **2026-12-31 · 640×360 base picture, 32×16 tiles** (Claude). A guess that suits pixel art and scales evenly to 720p and 1080p. Gets harder to undo once there's art.
