# Roadmap

Kept by the project manager. Work stops at the end of each milestone until the
owner has played the build.

## Milestone 1: a small market worth a few evenings

The owner asked for a big first milestone. Finish and check each stage
before starting the next. 0.1.0 and 0.2.0 are **pre-releases**: publish and carry on
without waiting. **0.3.0 is the playtest** (owner, 2027-01-01) and ends this milestone; stage C comes after it. If a later
stage isn't working out, cut from it rather than weakening an earlier one.

A summer evening in the early 1960s, one lot, simple placeholder art throughout.

### A. Arranging a market and watching people use it
Everything else rests on this, so it gets the most care.
- Place, move and remove three stalls (yakitori, ramen cart, goldfish scooping), lanterns, benches and paths.
- Visitors arrive from the station side, drift toward light and smell, queue, buy, sit down, and show simple reactions.
- **Where things stand matters:** moving a lantern or a stall visibly changes what the crowd does. Prove it with measurements from replayed nights, not only by eye.
- A night lasts a few minutes, then a short summary and money for the next one.

Status (2026-12-31): done, and published as pre-release 0.1.0. #2 to #8 and #13
are built and checked. An evening can be arranged, watched, summed up and
followed by the next.

- Moving a lantern beside a dark goldfish stall doubles its customers (15 to 30), and a far dark corner costs it 71%. Facing is the weakest effect (19%).
- Benches near the food get 38 seats used a night against 7 far away, and lift mood by 12%.
- A sensible first market for ¥3,000 earns about ¥975 a night. After that there is little worth buying, which stage B starts with.
- Not known: whether it runs smoothly on a normal computer, and whether the Windows program starts, because neither can be tried on the build machine. The release notes ask about the first and say the program hasn't been run.

### B. Looks like 1960s Japan, and building has a point
Replanned on 2027-01-01, after the owner played 0.1.0 (#26). It was more basic
than hoped, in looks and in how much there is to do. They want a reason to build
paths, lanterns and decorations, higher resolution graphics, and a scene that
screams "Japan in the 1960s". So this comes before finer balancing.

First half, **done and published as pre-release 0.2.0 on 2027-01-01**:
- Paths and lanterns clearly steer people (#28), and you see what a thing will do while placing it (#29).
- Evening light (#31), then stalls and things on the lot (#32) of the time. The visitors (#33) moved to the second half.
- Room in the toolbar (#21), moved here from the second half: at 1080p the front of the lot starts hidden under it.
- Play through everything and fix what is wrong (#34), last before publishing. 0.3.0 needs one too.

Second half, ending in **0.3.0, the build the owner reviews**. They want more content in it, and another go at the art:
- New art: #41 compared styles, and 128×64 was chosen. The groundwork (#42), the stalls and gate (#45), the visitors (#33) and light and shadows (#46) are done. Houses come with the neighbourhood.
- Buy land, up to 20×20 (#30, moved here from stage C). Done.
- No hitch when something is moved on a large lot, and quicker checks (#60). Done.
- Three more stalls (#23), then two more to make eight, for the quiet ends of a large lot (#59). Done.
- Four decorations, each with an effect of its own and a reason to pick it over a lantern (#50). Done.
- The neighbourhood: homes, lanes and the station in the new style (#57), then a bathhouse, a tobacco shop, a post box, a three-wheeled truck and a commuter train (#58). Done.
- Save and carry on (#47, moved here from stage C), as there will be enough to do for more than one sitting. Done.
- Another play through everything, like #34, last before 0.3.0 (#61).
- An older copy of the saved market, in case the newest is damaged (#67, split off from #61). Done.
- The player can see why a stall does well or badly (#49). Done.

Done: #16 quicker checks (72 s to under 30 s on an idle machine), #19 mood brings people, #20 people go home one by one, #21 room in the toolbar, #23 three more stalls, #27 twice the detail, #28 paths and lanterns steer people, #29 see what a thing will do, #30 buying land, #31 evening light, #32 stalls and things of the time, #33 the visitors, #34 play through everything, #41 the art trial, #42 the new art's groundwork, #45 the stalls and gate in the new style, #46 lit sides and shadows, #47 saving, #49 why a stall did well or badly, #50 four decorations, #57 the neighbourhood's homes, lanes and station, #58 its landmarks and train, #59 the last two stalls, #60 no hitch and quicker checks, and #67 an older copy of the saved market.

Order now (2027-01-02): #61 is ready and the last one before 0.3.0. When it is merged and checked, do "Ending a milestone". #51 (keys on Dvorak and Colemak) is for later.

Measured on 2027-01-01, after #19 (12 markets, ten evenings):

| What the player does with the earnings | People, evening 1 to 10 | Mood at the end | Takings, evening 1 to 10 |
|---|---|---|---|
| nothing | 59 to 93 | 0.72 | 3240 to 3840 |
| only benches | 59 to 97 | 0.72 | 3240 to 3860 |
| only stalls and lanterns | 59 to 119 | 0.77 | 3240 to 6290 |
| stalls, lanterns and benches | 59 to 119 | 0.82 | 3240 to 6440 |

- The crowd settles, and building pays off. But a growing market has the largest crowd by the fifth evening, and then benches add almost nothing. Since #30 the limit grows with the land, to 248. Check this again with all eight stalls (#61).
- `street` takes 14% more than `only lanterns` over five evenings. The aim was 15%; accepted.
- With 120 people expected the street is packed but readable.
- Paths and lanterns hardly steered anyone then. Since #28 a lane brings 2.9 times the time spent in the street's empty corner, a lantern 2.5 and both 3.9 (part 8 of `tools/replay-nights.sh`). The table above is from before #28.
- That corner earns nothing extra, as nothing is sold there. A path to an out-of-the-way stall does pay (#30, see below).

For the project manager:
- #27's, #31's and #32's pictures were checked and approved on 2027-01-01. Nobody has measured a frame with a graphics card; the 0.2.0 notes ask about it, and the playtest should too.
- #28 was checked and approved on 2027-01-01: `only benches` is still 20% behind `street` on the first evening and 16% over five.
- From #32: the signs can be read at 2×, and a reviewer who knew only the repo's name said Japan, 1950s-60s. Vendors stand still; moving them can wait until after the playtest.
- #29 was checked and approved on 2027-01-01, and so was #21: blocked fronts are explained, and the whole lot shows at 1080p.
- #41 was checked on 2027-01-01 after its merge. Its later corrections (light costs 104 ms a frame against 68, halved pictures fall apart) are in #42, #45, #33 and #46. At 1280×720 the new art gains little so far, so look at that size when checking them.
- #34 was checked and approved on 2027-01-01. `tools/check.sh` took 29 s on a quiet machine then. The limit is 45 s now.
- #47 was checked and approved on 2027-01-01. Nothing about saving was tried on Windows: ask in the 0.3.0 notes whether the market is back after closing the game. What saving asks of #30, #23 and #50 is in those issues.
- #42 was checked and approved on 2027-01-01. A frame takes 7 to 12% longer than before it (112 ms at 1920×1080 without a graphics card).
- #45 was checked and approved on 2027-01-01. The front line drawn across stalls seen from behind was fixed in #23. 魚 is weak at 1280×720; accepted.
- #50 and #59 both change the catalogue and the saved file, so run them one after another. So do #30, #57 and #58 with the surroundings.
- #30 was checked and approved on 2027-01-02. All the land takes about 29 evenings to earn back with the same nine stalls. #61 measures whether it pays once the smallest lot is full, and may lower the prices in `Land`. A path brings customers to an out-of-the-way stall (0 to 5 a night, and 13 to 20 on top of three lanterns), so paths have a point.
- #49 was checked and approved on 2027-01-01. At 1080p the numbers of a selected stall hide half the gate and its sign; accepted, as it is only between evenings and while a stall is selected. It is the same with the new gate (#45). Looked at again after #30: the boards for land make way, and nothing overlaps.
- #33 was checked and approved on 2027-01-02. Three people alike among 40 is left to chance (1 crowd in 500); accepted. A frame takes as long as before, about 150 ms at 1920×1080 on a busy machine without a graphics card. White cloth looked lavender in dark corners; #46 fixed that.
- #23 was checked and approved on 2027-01-02. Each of the three stalls has a spot where it does best, and none is the best buy everywhere. While 12×12 has room, more stalls take 14% more than land for the same money; accepted. Nobody who reads Japanese has checked the signs: say so in the playtest.
- #57 was checked and approved on 2027-01-02. The bare ground of the lot is now the plainest thing on screen, most of all before anything is built. Look again after #50 and name it in the playtest. At 1920×1080 the station is nearly off screen at the start.
- #46 was checked and approved on 2027-01-02, on main with #57 in it. White stays white, people in dark clothes show near closing, and the market is clearly lit by its lanterns. Accepted: shadows run together in a dense crowd, the gate throws none, and one at the edge of the lot greys the rope. A frame takes 4% longer, and 12% on the largest lot (169 ms at 1920×1080 without a graphics card).
- #58 was checked and approved on 2027-01-02. At 1920×1080 the train is out of sight at the start: tell the owner in the playtest to zoom out for it. The ropes around land for sale look a little like interface; #61 looks at them.
- `tools/check.sh` takes 42 s on a quiet machine after #59 (306 tests), and the limit is 45. It was 36 s after #60 and 39 s after #50. With builders at work it takes up to three times as long, so time it on a quiet machine. If stage C needs many new tests, make room first.
- #60 was checked and approved on 2027-01-02. The longest step with a change is 15.8 ms on the largest lot (it was 85), nobody got stuck in 120 nights, and nights without changes give the same table as before (3 nights a layout, seeds from 101). A full `tools/replay-nights.sh` takes over ten minutes; `tools/replay-nights.sh 3 101` is enough to see whether two versions are the same.
- #50 was checked and approved on 2027-01-02. The pictures look right at 1280×720 and 1920×1080, the longest step is 15.8 ms, and 3 nights from seed 101 agree with the pull request's 30: each decoration does its job where it is meant to. Accepted: the tub hardly shows in takings (+3 to 4%, within the spread). One pot or tub does for a whole lane, so a second adds next to nothing: ask in the playtest whether decorating still feels worth it. #61 measures morning glories over several evenings.
- #67 was checked and approved on 2027-01-02, by emptying and damaging the files of the real game. Accepted: no copy during the first evening, and a whole `market.json.new` left by a crash isn't used if `market.json` is damaged as well, as that takes two faults. Not tried on Windows.
- #59 was checked and approved on 2027-01-02. Over two sets of 30 nights (seeds from 1 and 1001), ice sells 18 to 19 at the far end against 6 to 8 by the gate, and plants 10 on a quiet lane against 4 on the busy one. No stall is the best buy everywhere. Three nights are too few for what decorations do to plants: a banner gave nothing in 3 nights and 34 to 48% in 30. The longest step is 18.6 ms, close to the limit, so any new rule in stage C has to make room first. A frame on the largest lot takes about 115 ms at 1920×1080 without a graphics card, no more than before. Accepted: a plant stall that would gain from turning isn't told, and on the smallest lot an ice stall near the gate is told to move though few spots there are better. Nobody who reads Japanese has checked 氷 and 植木: say so in the playtest.
- For pictures: `lanes` needs `lot=20x20` before it, or the large market is cut off. In `tools/screenshot.sh`, whole numbers in `click=` are the middle of a cell, so `click=9.5,10` is the middle of a stall at 9,10. To see a stall's numbers: `first evenings=3 go-on click=5.5,8`.
- All issues for 0.3.0 are written. What is left is #61, checking it, and the release.
- The owner was asked about the look in a comment on #41. If they answer, their answer wins: change #46 and #57 to match, and the visitors in an issue of their own. No answer means carry on.
- Milestone row for EXPERIMENT.md: the owner stepped in twice so far (#26, and on 2027-01-01 about the art after seeing pictures, with the PM having approved #27 and #32). What to change: show the owner pictures earlier, as numbers went well while the look and the sense of purpose fell short.

### C. A reason to come back tomorrow (after the 0.3.0 review)
- The player is the organiser: vendors rent pitches and run their own stalls. Keep this side light.
- Queues and narrow lanes matter (#22, moved here from stage B).
- A first pass at sound.

Left out: named vendors with personalities, reputation, special nights, final art, the changing decade.

## Later, unordered

Ideas, not promises. What the owner says about milestone 1 decides what comes next.

- Neighbouring stalls that help or compete (cut from stage B)
- Reputation, and vendors who only join a well-known market
- Special nights: rain, a festival, a food critic
- Final art (who makes it is the owner's decision) and a lofi soundtrack
- The decade moving forward around the market
