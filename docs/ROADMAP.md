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

First half, ending in an extra **pre-release** (0.2.0) with before and after pictures:
- Paths and lanterns clearly steer people (#28), and you see what a thing will do while placing it (#29).
- Evening light (#31), then stalls and things on the lot (#32) of the time. The visitors (#33) moved to the second half.
- Room in the toolbar (#21), moved here from the second half: at 1080p the front of the lot starts hidden under it.
- Play through everything and fix what is wrong (#34), last before publishing. 0.3.0 needs one too.

Second half, ending in **0.3.0, the build the owner reviews**. They want more content in it, and another go at the art:
- New art: #41 compared styles, and 128×64 was chosen. First the groundwork with ground, paths, lantern and bench (#42), then the stalls and gate (#45) and the visitors (#33), then light and shadows (#46). Houses come with the neighbourhood.
- Buy land, up to about 20×20 (#30, moved here from stage C). After 0.2.0, so that build isn't held up.
- Three more stalls (#23), after #45. Then, to be written, two more to make eight.
- To be written: four or so decorations, each with an effect of its own that you can notice and a reason to pick it over a lantern; nothing that is only pretty.
- To be written after #30, as that moves the surroundings: the neighbourhood. Wooden houses with laundry poles and TV aerials, a bathhouse chimney, a tobacco shop, a red post box, a three-wheeled truck, a commuter train going by. The trial's reviewer said that empty land around the market hurts more than the drawing, so give this real weight.
- Save and carry on (#47, moved here from stage C), as there will be enough to do for more than one sitting.
- To be written: another play through everything, like #34, last before 0.3.0.
- To be written: the player can see why a spot does well or badly. On good nights the summary's remark says little ("Nearly everyone noticed your stalls").

Done: #16 quicker checks (72 s to under 30 s on an idle machine), #19 mood brings people, #20 people go home one by one, #21 room in the toolbar, #27 twice the detail, #28 paths and lanterns steer people, #29 see what a thing will do, #31 evening light, and #32 stalls and things of the time.

Order now (2027-01-01): #34 is being built and is the last thing before 0.2.0. Publish that, then #42 and #47 side by side. After #42: #45, #33 and #30, two at a time. Then #46 and #23.

Measured on 2027-01-01, after #19 (12 markets, ten evenings):

| What the player does with the earnings | People, evening 1 to 10 | Mood at the end | Takings, evening 1 to 10 |
|---|---|---|---|
| nothing | 59 to 93 | 0.72 | 3240 to 3840 |
| only benches | 59 to 97 | 0.72 | 3240 to 3860 |
| only stalls and lanterns | 59 to 119 | 0.77 | 3240 to 6290 |
| stalls, lanterns and benches | 59 to 119 | 0.82 | 3240 to 6440 |

- The crowd settles, and building pays off. But a growing market has the largest crowd by the fifth evening, and then benches add almost nothing. #30 lets the limit grow with the land. Check this again after it.
- `street` takes 14% more than `only lanterns` over five evenings. The aim was 15%; accepted.
- With 120 people expected the street is packed but readable.
- Paths and lanterns hardly steered anyone then. Since #28 a lane brings 2.9 times the time spent in the street's empty corner, a lantern 2.5 and both 3.9 (part 8 of `tools/replay-nights.sh`). The table above is from before #28.
- That corner earns nothing extra, as nothing is sold there. Whether a path to an out-of-the-way stall pays is not known; #30 measures it. If it doesn't, paths still lack a point for the player.

For the project manager:
- Don't publish 0.2.0 while #34 is open or a bug it found is unfixed. Say in the release notes what couldn't be checked.
- #27's, #31's and #32's pictures were checked and approved on 2027-01-01. Nobody has measured a frame with a graphics card, so ask about it in the 0.2.0 notes.
- #28 was checked and approved on 2027-01-01: `only benches` is still 20% behind `street` on the first evening and 16% over five.
- From #32: the signs can be read at 2×, and a reviewer who knew only the repo's name said Japan, 1950s-60s. People showing through a stall cover its vendor and sign; #33 fixes that, so say so in the 0.2.0 notes. Vendors stand still; moving them can wait until after the playtest.
- #29 was checked and approved on 2027-01-01, and so was #21: blocked fronts are explained, and the whole lot shows at 1080p.
- #41 was checked on 2027-01-01 after its merge. Its later corrections (light costs 104 ms a frame against 68, halved pictures fall apart) are in #42, #45, #33 and #46. At 1280×720 the new art gains little so far, so look at that size when checking them.
- `tools/check.sh` took 42 s on a fairly quiet machine after #41, over the 30 s goal. #34 settles it.
- After publishing 0.2.0, remove `blocked` from #42 and #47, and from #30 once #42 is merged.
- The owner was asked about the look in a comment on #41. If they answer, their answer wins: change #42, #45, #33 and #46 to match, before #42 starts if possible. No answer means carry on.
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
