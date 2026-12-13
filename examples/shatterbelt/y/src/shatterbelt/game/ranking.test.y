import:
    shatterbelt.game:
        state: summary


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


-- A score that beats the tenth best takes a place below the ninth.
test a_score_takes_its_place
        covers placed > kept'2lt:
    when:
        after = placed(full_ten(), summary(score: 650, wave: 2))
    then:
        fifth = (after.place == optional.some(5))
        ten = (after.best.count() == 10)


-- A score that just beats the tenth best takes tenth place.
test a_score_takes_tenth_place
        covers placed > kept'2eq:
    when:
        after = placed(full_ten(), summary(score: 150, wave: 2))
    then:
        tenth = (after.place == optional.some(10))
        replaced = (after.best[9] == kept_score(place: 10, score: 150, wave: 2))


-- A game that scored nothing is not kept, even with room in the best ten.
test nothing_scored_is_not_kept
        covers placed > not_kept'1:
    when:
        after = placed([], summary(score: 0, wave: 1))
    then:
        unplaced = (after.place == optional.none)
        empty = after.best.is_empty()


-- A score that does not beat the tenth best is not kept.
test a_score_below_the_tenth_is_not_kept
        covers placed > not_kept'2:
    when:
        after = placed(full_ten(), summary(score: 100, wave: 1))
    then:
        unplaced = (after.place == optional.none)


-- With none kept, any score is first.
test with_none_kept_a_score_is_first
        covers place_among > none_kept:
    when:
        position = place_among([], 10)
    then:
        first = (position == 1)


-- A score equal to the one kept is placed below it.
test a_tie_is_placed_below
        covers place_among > one > ahead'eq:
    when:
        position = place_among([kept(1, 500)], 500)
    then:
        second = (position == 2)


-- A score below the one kept is placed below it.
test a_lower_score_is_placed_below
        covers place_among > one > ahead'gt:
    when:
        position = place_among([kept(1, 500)], 400)
    then:
        second = (position == 2)


-- A score above the one kept is placed above it.
test a_higher_score_is_placed_above
        covers place_among > one > behind:
    when:
        position = place_among([kept(1, 500)], 600)
    then:
        first = (position == 1)


-- A score tied with the last of two is placed below both.
test a_tie_with_the_last_is_placed_last
        covers place_among > one'many > ahead'eq:
    when:
        position = place_among([kept(1, 500), kept(2, 400)], 400)
    then:
        third = (position == 3)


-- A score below two is placed below both.
test a_score_below_two
        covers place_among > one'many > ahead'gt:
    when:
        position = place_among([kept(1, 500), kept(2, 400)], 300)
    then:
        third = (position == 3)


-- A score between two is placed between them.
test a_score_between_two
        covers place_among > one'many > behind:
    when:
        position = place_among([kept(1, 500), kept(2, 400)], 450)
    then:
        second = (position == 2)


-- Into none kept, a score goes in alone.
test a_score_goes_in_alone
        covers inserted > none_kept:
    when:
        now = inserted([], 1, summary(score: 300, wave: 2))
    then:
        alone = (now == [kept_score(place: 1, score: 300, wave: 2)])


-- A tenth score moved down drops out.
test the_tenth_drops_out
        covers inserted > one > dropped:
    when:
        now = inserted([kept(10, 100)], 10, summary(score: 150, wave: 2))
    then:
        replaced = (now == [kept_score(place: 10, score: 150, wave: 2)])


-- A ninth score moved down becomes tenth.
test the_ninth_becomes_tenth
        covers inserted > one > within'eq:
    when:
        now = inserted([kept(9, 200)], 9, summary(score: 250, wave: 2))
    then:
        moved = (now == [kept_score(place: 9, score: 250, wave: 2), kept(10, 200)])


-- A score above the new one keeps its place.
test a_score_above_keeps_its_place
        covers inserted > one > within'lt:
    when:
        now = inserted([kept(1, 500)], 2, summary(score: 250, wave: 2))
    then:
        kept_first = (now == [kept(1, 500), kept_score(place: 2, score: 250, wave: 2)])


-- Of a full ten, the tenth drops out when a new score goes in.
test of_ten_the_last_drops_out
        covers inserted > one'many > dropped:
    when:
        now = inserted(full_ten(), 5, summary(score: 650, wave: 2))
    then:
        ten = (now.count() == 10)
        last = (now[9] == kept(10, 200))


-- Of two, the second moved down becomes tenth.
test of_two_the_second_becomes_tenth
        covers inserted > one'many > within'eq:
    when:
        now = inserted([kept(8, 300), kept(9, 200)], 8, summary(score: 350, wave: 2))
    then:
        three = (now == [kept_score(place: 8, score: 350, wave: 2), kept(9, 300), kept(10, 200)])


-- Of two above the new score, both keep their places.
test of_two_above_both_stay
        covers inserted > one'many > within'lt:
    when:
        now = inserted([kept(1, 500), kept(2, 400)], 3, summary(score: 350, wave: 2))
    then:
        three = (now.count() == 3)
        new_third = (now[2] == kept_score(place: 3, score: 350, wave: 2))


-- A score above the new place stays.
test a_place_above_stays
        covers moved_down > above:
    when:
        now = moved_down(1, 3)
    then:
        stays = (now == 1)


-- The score at the new place moves down one.
test the_place_taken_moves_down
        covers moved_down > below'eq:
    when:
        now = moved_down(3, 3)
    then:
        down = (now == 4)


-- A score below the new place moves down one.
test a_place_below_moves_down
        covers moved_down > below'gt:
    when:
        now = moved_down(5, 3)
    then:
        down = (now == 6)
