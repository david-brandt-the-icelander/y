------------------------------------------------------------------------------------------------------------------------
A kept score from wave 2.

place: Its place, as uint32.
score: The score, as uint32.

made: The kept score, as kept_score.
------------------------------------------------------------------------------------------------------------------------
function in_wave_two(place, score) returns made:
    return made = kept_score(place: place, score: score, wave: 2)


------------------------------------------------------------------------------------------------------------------------
The best ten as the store keeps them: 1,000 points in first place, down to 100 in tenth, each from wave 2.

lines: The store's lines, as list<element_type=string>.
------------------------------------------------------------------------------------------------------------------------
function ten_kept() returns lines:
    return lines = ["kept_score v1 1|1000;2", "kept_score v1 2|900;2", "kept_score v1 3|800;2", "kept_score v1 4|700;2", "kept_score v1 5|600;2", "kept_score v1 6|500;2", "kept_score v1 7|400;2", "kept_score v1 8|300;2", "kept_score v1 9|200;2", "kept_score v1 10|100;2"]


------------------------------------------------------------------------------------------------------------------------
The best ten, as `ten_kept` keeps them, best first.

best: The scores, as list<element_type=kept_score>.
------------------------------------------------------------------------------------------------------------------------
function the_ten() returns best:
    return best = [in_wave_two(1, 1000), in_wave_two(2, 900), in_wave_two(3, 800), in_wave_two(4, 700), in_wave_two(5, 600), in_wave_two(6, 500), in_wave_two(7, 400), in_wave_two(8, 300), in_wave_two(9, 200), in_wave_two(10, 100)]


------------------------------------------------------------------------------------------------------------------------
A cockpit whose window shows these frames and is then closed, and whose clock moves on a quarter of a second, 15 steps,
each frame.

frames: The keys held in each frame, as list<element_type=frame>.

made: The cockpit, as cockpit.
------------------------------------------------------------------------------------------------------------------------
function a_cockpit(frames) returns made:
    return made = cockpit(window: fake window(frames: frames), clock: fake clock(tick: 250ms), forever: fake forever)


------------------------------------------------------------------------------------------------------------------------
A frame with nothing held, in which the title screen is drawn, then frames holding Up and Space: the first starts a
game, and the ship thrusts and fires in the rest; then a frame with nothing held, and one that presses Space to go on
from the scores.

count: How many frames hold Up and Space, as uint32.

frames: The frames, as list<element_type=frame>.
------------------------------------------------------------------------------------------------------------------------
function looked_then_flown(count) returns frames:
    mutable out = [frame()]
    out.extend(list.repeated(frame(keys: [key.up, key.space]), count))
    out.push(frame())
    out.push(frame(keys: [key.space]))
    return frames = out


-- A player at the title screen reads the best ten, best first, each with its wave.
test a_player_looks_up_the_best_ten
        covers use case look_up_the_best_ten:
    inject:
            onlooker = acting.given(player.onlooker)
            store = best_ten_store(kept: fake store(lines: ten_kept()))
    when:
        best = show_best()
    then:
        best_first = (best == result.ok(the_ten()))


-- When a kept score cannot be read, there is no best ten to show, and why is given.
test an_unreadable_best_ten_is_not_shown
        covers use case look_up_the_best_ten > show.unreadable:
    inject:
            onlooker = acting.given(player.onlooker)
            store = best_ten_store(kept: fake store(lines: ["kept_score v1 1|lots;2"]))
    when:
        best = show_best()
    then:
        unreadable = (best == result.err(best_ten_error.unreadable(failure: record_failure(key: "1", version: 1, reason: "`lots` is not a score"))))


-- A pilot's score that beats the fifth best is kept fifth, and the best ten are given with it.
test a_pilot_keeps_a_best_score
        covers use case keep_a_best_score:
    inject:
            pilot = acting.given(player.pilot)
            store = best_ten_store(kept: fake store(lines: ten_kept()))
    when:
        after = keep_score(summary(score: 650, wave: 3)) or fail
    then:
        fifth = (after.place == optional.some(5))
        in_its_place = (after.best.at_number(5) == kept_score(place: 5, score: 650, wave: 3))
        kept = (store.read() == result.ok(after.best))


-- When a kept score cannot be read, the score is not kept, and why is given.
test a_score_is_not_kept_when_the_best_ten_cannot_be_read
        covers use case keep_a_best_score > keep.unreadable:
    inject:
            pilot = acting.given(player.pilot)
            store = best_ten_store(kept: fake store(lines: ["kept_score v1 1|lots;2"]))
    when:
        after = keep_score(summary(score: 650, wave: 3))
    then:
        unreadable = (after == result.err(best_ten_error.unreadable(failure: record_failure(key: "1", version: 1, reason: "`lots` is not a score"))))


-- When the best ten cannot be written, the score will not be there next time, and why is given.
test a_score_is_lost_when_the_best_ten_cannot_be_written
        covers use case keep_a_best_score > keep.unwritable:
    inject:
            pilot = acting.given(player.pilot)
            store = best_ten_store(kept: fake store(lines: ten_kept(), saves: failing))
    when:
        after = keep_score(summary(score: 650, wave: 3))
    then:
        unwritable = (after == result.err(best_ten_error.unwritable(error: store_error(reason: "the disk is full"))))


-- A player sees the best ten, flies a game that beats the best of them, and is shown it kept first.
test a_player_beats_their_best
        covers journey beat_my_best:
    inject:
            onlooker = acting.given(player.onlooker)
            cockpit = a_cockpit(looked_then_flown(244))
            store = best_ten_store(kept: fake store(lines: ["kept_score v1 1|200;1"]))
            random = fake random(seed: 7)
    when:
        open = one_round()
    then:
        still_open = open
        best_shown = cockpit.window.written().contains("1.  200   wave 1")
        beaten = (store.read() == result.ok([kept_score(place: 1, score: 1780, wave: 1), kept_score(place: 2, score: 200, wave: 1)]))


-- A score above zero is kept when fewer than ten are kept.
test with_room_a_score_is_kept
        covers requirement best_ten_kept > good_enough_is_kept:
    inject:
            pilot = acting.given(player.pilot)
            store = best_ten_store(kept: fake store(lines: ["kept_score v1 1|1000;2"]))
    when:
        after = keep_score(summary(score: 5, wave: 1)) or fail
    then:
        second = (after.place == optional.some(2))


-- A score that beats the tenth best is kept tenth.
test beating_the_tenth_is_kept
        covers requirement best_ten_kept > good_enough_is_kept:
    inject:
            pilot = acting.given(player.pilot)
            store = best_ten_store(kept: fake store(lines: ten_kept()))
    when:
        after = keep_score(summary(score: 101, wave: 1)) or fail
    then:
        tenth = (after.place == optional.some(10))


-- A score that only ties the tenth best is not kept.
test tying_the_tenth_is_not_kept
        covers requirement best_ten_kept > good_enough_is_kept:
    inject:
            pilot = acting.given(player.pilot)
            store = best_ten_store(kept: fake store(lines: ten_kept()))
    when:
        after = keep_score(summary(score: 100, wave: 1)) or fail
    then:
        not_kept = (after.place == optional.none)
        unchanged = (store.read() == result.ok(the_ten()))


-- A score of zero is never kept, even with none kept.
test nothing_is_never_kept
        covers requirement best_ten_kept > good_enough_is_kept:
    inject:
            pilot = acting.given(player.pilot)
            store = best_ten_store(kept: fake store(lines: []))
    when:
        after = keep_score(summary(score: 0, wave: 1)) or fail
    then:
        not_kept = (after.place == optional.none)
        none_kept = (store.read() == result.ok([]))


-- A new score among the best ten moves those below it down one, and the tenth drops out: ten are kept, best first.
test ten_are_kept_best_first
        covers requirement best_ten_kept > ten_best_first:
    inject:
            pilot = acting.given(player.pilot)
            store = best_ten_store(kept: fake store(lines: ten_kept()))
    when:
        after = keep_score(summary(score: 950, wave: 4)) or fail
    then:
        ten = (after.best.count() == 10)
        second = (after.best.at_number(2) == kept_score(place: 2, score: 950, wave: 4))
        moved_down = (after.best.at_number(3) == in_wave_two(3, 900))
        last_is_two_hundred = (after.best.at_number(10) == in_wave_two(10, 200))


-- A score kept in one run is read in the next, from what the store keeps.
test a_kept_score_lasts_to_the_next_run
        covers requirement best_ten_kept > lasts_between_runs:
    inject:
            pilot = acting.given(player.pilot)
            store = best_ten_store(kept: fake store(lines: []))
    when:
        after = keep_score(summary(score: 400, wave: 2)) or fail
    then:
        read_again = (best_ten_store(kept: fake store(lines: store.kept.lines())).read() == result.ok([in_wave_two(1, 400)]))
