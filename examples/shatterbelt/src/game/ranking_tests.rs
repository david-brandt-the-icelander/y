//! Lowered from `y/src/shatterbelt/game/ranking.test.y`. Each test says, in a comment, the path its Y source declares it covers.
//! An `or fail` in a test's `given` or `when` lowers to `expect`: a failure there fails the test.

use super::*;

/// A kept score from wave 1.
///
/// - `place`: its place.
/// - `score`: the score.
/// - Returns the kept score.
fn kept(place: u32, score: u32) -> KeptScore {
    KeptScore { place, score, wave: 1 }
}

/// The best ten, full: 1,000 points in first place, down to 100 in tenth.
///
/// - Returns the scores.
fn full_ten() -> List<KeptScore> {
    list![kept(1, 1000), kept(2, 900), kept(3, 800), kept(4, 700), kept(5, 600), kept(6, 500), kept(7, 400), kept(8, 300), kept(9, 200), kept(10, 100)]
}

#[test]
fn a_score_takes_its_place() {
    // y: covers placed > kept'2lt
    let after = placed(full_ten(), &Summary { score: 650, wave: 2 });
    assert!(after.place == Some(5), "fifth");
    assert!(after.best.count() == 10, "ten");
}

#[test]
fn a_score_takes_tenth_place() {
    // y: covers placed > kept'2eq
    let after = placed(full_ten(), &Summary { score: 150, wave: 2 });
    assert!(after.place == Some(10), "tenth");
    assert!(after.best[9] == KeptScore { place: 10, score: 150, wave: 2 }, "replaced");
}

#[test]
fn nothing_scored_is_not_kept() {
    // y: covers placed > not_kept'1
    let after = placed(List::new(), &Summary { score: 0, wave: 1 });
    assert!(after.place.is_none(), "unplaced");
    assert!(after.best.is_empty(), "empty");
}

#[test]
fn a_score_below_the_tenth_is_not_kept() {
    // y: covers placed > not_kept'2
    let after = placed(full_ten(), &Summary { score: 100, wave: 1 });
    assert!(after.place.is_none(), "unplaced");
}

#[test]
fn with_none_kept_a_score_is_first() {
    // y: covers place_among > none_kept
    let position = place_among(&List::new(), 10);
    assert!(position == 1, "first");
}

#[test]
fn a_tie_is_placed_below() {
    // y: covers place_among > one > ahead'eq
    let position = place_among(&list![kept(1, 500)], 500);
    assert!(position == 2, "second");
}

#[test]
fn a_lower_score_is_placed_below() {
    // y: covers place_among > one > ahead'gt
    let position = place_among(&list![kept(1, 500)], 400);
    assert!(position == 2, "second");
}

#[test]
fn a_higher_score_is_placed_above() {
    // y: covers place_among > one > behind
    let position = place_among(&list![kept(1, 500)], 600);
    assert!(position == 1, "first");
}

#[test]
fn a_tie_with_the_last_is_placed_last() {
    // y: covers place_among > one'many > ahead'eq
    let position = place_among(&list![kept(1, 500), kept(2, 400)], 400);
    assert!(position == 3, "third");
}

#[test]
fn a_score_below_two() {
    // y: covers place_among > one'many > ahead'gt
    let position = place_among(&list![kept(1, 500), kept(2, 400)], 300);
    assert!(position == 3, "third");
}

#[test]
fn a_score_between_two() {
    // y: covers place_among > one'many > behind
    let position = place_among(&list![kept(1, 500), kept(2, 400)], 450);
    assert!(position == 2, "second");
}

#[test]
fn a_score_goes_in_alone() {
    // y: covers inserted > none_kept
    let now = inserted(&List::new(), 1, &Summary { score: 300, wave: 2 });
    assert!(now == list![KeptScore { place: 1, score: 300, wave: 2 }], "alone");
}

#[test]
fn the_tenth_drops_out() {
    // y: covers inserted > one > dropped
    let now = inserted(&list![kept(10, 100)], 10, &Summary { score: 150, wave: 2 });
    assert!(now == list![KeptScore { place: 10, score: 150, wave: 2 }], "replaced");
}

#[test]
fn the_ninth_becomes_tenth() {
    // y: covers inserted > one > within'eq
    let now = inserted(&list![kept(9, 200)], 9, &Summary { score: 250, wave: 2 });
    assert!(now == list![KeptScore { place: 9, score: 250, wave: 2 }, kept(10, 200)], "moved");
}

#[test]
fn a_score_above_keeps_its_place() {
    // y: covers inserted > one > within'lt
    let now = inserted(&list![kept(1, 500)], 2, &Summary { score: 250, wave: 2 });
    assert!(now == list![kept(1, 500), KeptScore { place: 2, score: 250, wave: 2 }], "kept_first");
}

#[test]
fn of_ten_the_last_drops_out() {
    // y: covers inserted > one'many > dropped
    let now = inserted(&full_ten(), 5, &Summary { score: 650, wave: 2 });
    assert!(now.count() == 10, "ten");
    assert!(now[9] == kept(10, 200), "last");
}

#[test]
fn of_two_the_second_becomes_tenth() {
    // y: covers inserted > one'many > within'eq
    let now = inserted(&list![kept(8, 300), kept(9, 200)], 8, &Summary { score: 350, wave: 2 });
    assert!(now == list![KeptScore { place: 8, score: 350, wave: 2 }, kept(9, 300), kept(10, 200)], "three");
}

#[test]
fn of_two_above_both_stay() {
    // y: covers inserted > one'many > within'lt
    let now = inserted(&list![kept(1, 500), kept(2, 400)], 3, &Summary { score: 350, wave: 2 });
    assert!(now.count() == 3, "three");
    assert!(now[2] == KeptScore { place: 3, score: 350, wave: 2 }, "new_third");
}

#[test]
fn a_place_above_stays() {
    // y: covers moved_down > above
    let now = moved_down(1, 3);
    assert!(now == 1, "stays");
}

#[test]
fn the_place_taken_moves_down() {
    // y: covers moved_down > below'eq
    let now = moved_down(3, 3);
    assert!(now == 4, "down");
}

#[test]
fn a_place_below_moves_down() {
    // y: covers moved_down > below'gt
    let now = moved_down(5, 3);
    assert!(now == 6, "down");
}
