# Decisions

Newest first. Each entry: date, what was decided, why, who decided, and how hard it is to undo.

- **2026-12-31 · You have to be in front of a stall to see what it sells** (Claude). From beside or behind it hardly shows; food can still be smelled. Replayed nights showed that which way a stall faced made almost no difference before. Easy to change.
- **2026-12-31 · People notice less at a glance, and stalls serve faster** (Claude). Nearly everyone used to find every lit stall and then wait in line, so queues hid what the layout did. Stalls without a lantern show clearly better than before, so light helps without being everything. The price is that people now rarely give up in a queue, so queues cost little. Easy to change: all of it is in `CrowdTuning`.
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
- **2026-12-31 · A bigger first milestone** (owner). They're travelling and can't give feedback for a couple of days. The three stages and what's in them are Claude's guess, and easy to change.
- **2026-12-31 · Godot 4.8 with GDScript** (owner, on Claude's advice). Free, strong at 2D, text files, and it builds for Windows from Linux. Hard to undo.
- **2026-12-31 · Builds are made on the owner's Pi and uploaded to GitHub Releases** (Claude). The GitHub login there can't add Actions workflows. Easy to change.
- **2026-12-31 · 640×360 base picture, 32×16 tiles** (Claude). A guess that suits pixel art and scales evenly to 720p and 1080p. Gets harder to undo once there's art.
