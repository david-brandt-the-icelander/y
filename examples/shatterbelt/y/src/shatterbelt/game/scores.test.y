from shatterbelt.game.devices import devices.best_ten_store
from shatterbelt.game.ranking import ranking.kept_score, ranking.standing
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


-- The best ten are read, best first.
test the_best_ten_are_read
        covers show_best:
    inject:
            onlooker = acting.given(player.onlooker)
            store = best_ten_store(kept: fake store(lines: ten_lines()))
    when:
        best = show_best() or fail
    then:
        in_order = (best == full_ten())


-- A kept score that cannot be read leaves the best ten unread.
test an_unreadable_best_ten
        covers show_best > best'fails:
    inject:
            onlooker = acting.given(player.onlooker)
            store = best_ten_store(kept: fake store(lines: ["kept_score v1 1|lots;1"]))
    when:
        best = show_best()
    then:
        failed = (best != result.ok(full_ten()))


-- A score that cannot be compared with the best ten is not kept.
test a_score_is_not_kept_if_the_best_ten_cannot_be_read
        covers keep_score > best'fails:
    inject:
            pilot = acting.given(player.pilot)
            store = best_ten_store(kept: fake store(lines: ["kept_score v1 1|lots;1"]))
    when:
        after = keep_score(summary(score: 500, wave: 2))
    then:
        failed = (after != result.ok(standing(best: [], place: optional.none)))


-- A score good enough is kept at its place, and the best ten saved.
test a_good_score_is_kept
        covers keep_score > improved:
    inject:
            pilot = acting.given(player.pilot)
            store = best_ten_store(kept: fake store(lines: ten_lines()))
    when:
        after = keep_score(summary(score: 650, wave: 2)) or fail
    then:
        fifth = (after.place == optional.some(5))
        ten = (after.best.count() == 10)
        saved = (store.read() == result.ok(after.best))


-- A score good enough, when the best ten cannot be saved, is not kept.
test a_good_score_is_lost_if_the_disk_is_full
        covers keep_score > improved > write'fails:
    inject:
            pilot = acting.given(player.pilot)
            store = best_ten_store(kept: fake store(lines: [], saves: failing))
    when:
        after = keep_score(summary(score: 650, wave: 2))
    then:
        failed = (after != result.ok(standing(best: [kept(1, 650)], place: optional.some(1))))


-- A score not good enough leaves the best ten as they were.
test a_poor_score_is_not_kept
        covers keep_score > unchanged:
    inject:
            pilot = acting.given(player.pilot)
            store = best_ten_store(kept: fake store(lines: ten_lines()))
    when:
        after = keep_score(summary(score: 50, wave: 1)) or fail
    then:
        unplaced = (after.place == optional.none)
        unchanged = (after.best == full_ten())
