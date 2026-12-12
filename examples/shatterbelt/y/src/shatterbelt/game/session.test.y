from standard.store import record_failure, store_error
from standard.time import clock
from standard.wait import forever
from standard.window import key, window
from shatterbelt.game.devices import devices.best_ten_error, devices.best_ten_store, devices.cockpit
from shatterbelt.game.ranking import ranking.kept_score
from shatterbelt.game.state import world.summary


------------------------------------------------------------------------------------------------------------------------
A kept score from wave 1.

place: Its place, as uint32.
score: The score, as uint32.

made: The kept score, as kept_score.
------------------------------------------------------------------------------------------------------------------------
function kept(place, score) returns made:
    return made = kept_score(place: place, score: score, wave: 1)


------------------------------------------------------------------------------------------------------------------------
The best ten, full: 1,000 points in first place, down to 100 in tenth.

best: The scores, as list<element_type=kept_score>.
------------------------------------------------------------------------------------------------------------------------
function full_ten() returns best:
    return best = [kept(1, 1000), kept(2, 900), kept(3, 800), kept(4, 700), kept(5, 600), kept(6, 500), kept(7, 400), kept(8, 300), kept(9, 200), kept(10, 100)]


------------------------------------------------------------------------------------------------------------------------
The best ten as a fake store holds them: 1,000 points in first place, down to 100 in tenth.

lines: The stored lines, as list<element_type=string>.
------------------------------------------------------------------------------------------------------------------------
function ten_lines() returns lines:
    return lines = ["kept_score v1 1|1000;1", "kept_score v1 2|900;1", "kept_score v1 3|800;1", "kept_score v1 4|700;1", "kept_score v1 5|600;1", "kept_score v1 6|500;1", "kept_score v1 7|400;1", "kept_score v1 8|300;1", "kept_score v1 9|200;1", "kept_score v1 10|100;1"]


------------------------------------------------------------------------------------------------------------------------
A cockpit with a fake window, whose frames hold these keys down, and a clock that moves on a quarter of a second, 15
steps, each frame.

frames: The keys held in each frame, as list<element_type=frame>.

made: The cockpit, as cockpit.
------------------------------------------------------------------------------------------------------------------------
function fake_cockpit(frames) returns made:
    return made = cockpit(window: fake window(frames: frames), clock: fake clock(tick: 250ms), forever: fake forever)


------------------------------------------------------------------------------------------------------------------------
Frames in which the player holds Up and Space: the ship thrusts and fires, and Space goes on past each screen.

count: How many frames, as uint32.

frames: The frames, as list<element_type=frame>.
------------------------------------------------------------------------------------------------------------------------
function thrusting_and_firing(count) returns frames:
    return frames = list.repeated(frame(keys: [key.up, key.space]), count)


------------------------------------------------------------------------------------------------------------------------
Frames in which the player holds Up and Space, then lets go, then presses Space: the scores after a game are shown
until that press.

count: How many frames hold Up and Space, as uint32.

frames: The frames, as list<element_type=frame>.
------------------------------------------------------------------------------------------------------------------------
function thrusting_then_going_on(count) returns frames:
    mutable out = thrusting_and_firing(count)
    out.push(frame())
    out.push(frame(keys: [key.space]))
    return frames = out


-- The best ten, read, are shown on the title screen.
test the_title_shows_the_best_ten
        covers best_or_nothing > read.shown:
    inject:
            onlooker = acting.given(player.onlooker)
            store = best_ten_store(kept: fake store(lines: ten_lines()))
    when:
        best = best_or_nothing()
    then:
        ten = (best == full_ten())


-- Best ten that cannot be read are not shown, and games play as usual.
test an_unreadable_best_ten_is_not_shown
        covers best_or_nothing > read.unreadable:
    inject:
            onlooker = acting.given(player.onlooker)
            store = best_ten_store(kept: fake store(lines: ["kept_score v1 1|lots;1"]))
    when:
        best = best_or_nothing()
    then:
        none = best.is_empty()


-- A window closed at the title screen ends play there.
test a_window_closed_at_the_title
        covers one_round > closed:
    inject:
            onlooker = acting.given(player.onlooker)
            cockpit = fake_cockpit([])
            store = best_ten_store(kept: fake store(lines: []))
            random = fake random(seed: 7)
    when:
        open = one_round()
    then:
        closed = (not open)


-- Space at the title screen launches a game.
test space_at_the_title_launches_a_game
        covers one_round > asked:
    inject:
            onlooker = acting.given(player.onlooker)
            cockpit = fake_cockpit([frame(keys: [key.space])])
            store = best_ten_store(kept: fake store(lines: []))
            random = fake random(seed: 7)
    when:
        open = one_round()
    then:
        flown_a_frame = (cockpit.window.frames_shown() == 1)
        then_closed = (not open)


-- A game flown until its last ship is lost keeps its score, and the scores are shown until Space is pressed again.
test a_game_is_flown_to_its_end
        covers one_game > flown.over:
    inject:
            onlooker = acting.given(player.onlooker)
            cockpit = fake_cockpit(thrusting_then_going_on(244))
            store = best_ten_store(kept: fake store(lines: []))
            random = fake random(seed: 7)
    when:
        open = one_game()
    then:
        still_open = open
        scores_shown_until_space_again = (cockpit.window.frames_shown() == 245)
        kept_first = (store.read() == result.ok([kept_score(place: 1, score: 1780, wave: 1)]))


-- A window closed during a game ends it, and its score is not kept.
test a_window_closed_during_a_game
        covers one_game > flown.closed:
    inject:
            onlooker = acting.given(player.onlooker)
            cockpit = fake_cockpit(thrusting_and_firing(20))
            store = best_ten_store(kept: fake store(lines: []))
            random = fake random(seed: 7)
    when:
        open = one_game()
    then:
        closed = (not open)
        none_kept = (store.read() == result.ok([]))


-- After a game, its score is kept and shown with the best ten, until Space.
test after_a_game_the_score_is_shown
        covers afterwards > kept.done:
    inject:
            pilot = acting.given(player.pilot)
            cockpit = fake_cockpit([frame(), frame(keys: [key.space])])
            store = best_ten_store(kept: fake store(lines: ten_lines()))
    when:
        open = afterwards(summary(score: 650, wave: 2))
    then:
        still_open = open
        shown = cockpit.window.written().contains("Score 650, in wave 2. Press Space or Enter.")
        fifth = cockpit.window.written().contains("5.  650   wave 2")


-- After a game whose score could not be kept, the score is shown alone, and the pilot told why.
test after_a_game_a_score_not_kept_is_shown_alone
        covers afterwards > kept.failed:
    inject:
            pilot = acting.given(player.pilot)
            cockpit = fake_cockpit([frame(), frame(keys: [key.space])])
            store = best_ten_store(kept: fake store(lines: [], saves: failing))
    when:
        open = afterwards(summary(score: 650, wave: 2))
    then:
        still_open = open
        shown = cockpit.window.written().contains("Score 650, in wave 2. Press Space or Enter.")
        alone = (not cockpit.window.written().contains("1.  650   wave 2"))


-- The pilot is told when the best ten could not be read.
test the_pilot_is_told_the_best_ten_could_not_be_read
        covers complaint > why.unreadable:
    when:
        said = complaint(best_ten_error.unreadable(failure: record_failure(key: "1", version: 1, reason: "`lots` is not a score")))
    then:
        told = (said == "The best ten could not be read, so your score was not kept.")


-- The pilot is told when the best ten could not be saved.
test the_pilot_is_told_the_best_ten_could_not_be_saved
        covers complaint > why.unwritable:
    when:
        said = complaint(best_ten_error.unwritable(error: store_error(reason: "the disk is full")))
    then:
        told = (said == "The best ten could not be saved, so your score will not be there next time.")


-- Play ends when the window is closed at the first title screen.
test play_ends_at_the_first_title
        covers play > again:
    inject:
            onlooker = acting.given(player.onlooker)
            cockpit = fake_cockpit([])
            store = best_ten_store(kept: fake store(lines: []))
            random = fake random(seed: 7)
    when:
        play()
    then:
        no_frame = (cockpit.window.frames_shown() == 0)


-- Play goes on, game after game, until the window is closed.
test play_goes_on_game_after_game
        covers play > again'many:
    inject:
            onlooker = acting.given(player.onlooker)
            cockpit = fake_cockpit(thrusting_then_going_on(244))
            store = best_ten_store(kept: fake store(lines: []))
            random = fake random(seed: 7)
    when:
        play()
    then:
        every_frame = (cockpit.window.frames_shown() == 246)
        first_game_kept = (store.read() == result.ok([kept_score(place: 1, score: 1780, wave: 1)]))
