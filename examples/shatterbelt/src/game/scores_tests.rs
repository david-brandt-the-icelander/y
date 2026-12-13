//! Lowered from `y/src/shatterbelt/game/scores.test.y`. Each test says, in a comment, the path its Y source declares it covers.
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

/// The best ten as a fake store holds them: 1,000 points in first place, down to 100 in tenth.
///
/// - Returns the stored lines.
fn ten_lines() -> List<YString> {
    list![YString::new("kept_score v1 1|1000;1"), YString::new("kept_score v1 2|900;1"), YString::new("kept_score v1 3|800;1"), YString::new("kept_score v1 4|700;1"), YString::new("kept_score v1 5|600;1"), YString::new("kept_score v1 6|500;1"), YString::new("kept_score v1 7|400;1"), YString::new("kept_score v1 8|300;1"), YString::new("kept_score v1 9|200;1"), YString::new("kept_score v1 10|100;1")]
}

#[test]
fn the_best_ten_are_read() {
    // y: covers show_best
    let mut onlooker = Acting::given("player.onlooker");
    let mut store = BestTenStore { kept: Store::fake(&ten_lines().iter().map(|l| l.as_str()).collect::<Vec<&str>>()) };
    let best = show_best(&mut onlooker, &mut store).expect("when");
    assert!(best == full_ten(), "in_order");
}

#[test]
fn an_unreadable_best_ten() {
    // y: covers show_best > best'fails
    let mut onlooker = Acting::given("player.onlooker");
    let mut store = BestTenStore { kept: Store::fake(&["kept_score v1 1|lots;1"]) };
    let best = show_best(&mut onlooker, &mut store);
    assert!(best != Ok(full_ten()), "failed");
}

#[test]
fn a_score_is_not_kept_if_the_best_ten_cannot_be_read() {
    // y: covers keep_score > best'fails
    let mut pilot = Acting::given("player.pilot");
    let mut store = BestTenStore { kept: Store::fake(&["kept_score v1 1|lots;1"]) };
    let after = keep_score(&Summary { score: 500, wave: 2 }, &mut pilot, &mut store);
    assert!(after != Ok(Standing { best: List::new(), place: None }), "failed");
}

#[test]
fn a_good_score_is_kept() {
    // y: covers keep_score > improved
    let mut pilot = Acting::given("player.pilot");
    let mut store = BestTenStore { kept: Store::fake(&ten_lines().iter().map(|l| l.as_str()).collect::<Vec<&str>>()) };
    let after = keep_score(&Summary { score: 650, wave: 2 }, &mut pilot, &mut store).expect("when");
    assert!(after.place == Some(5), "fifth");
    assert!(after.best.count() == 10, "ten");
    assert!(store.read() == Ok(after.best), "saved");
}

#[test]
fn a_good_score_is_lost_if_the_disk_is_full() {
    // y: covers keep_score > improved > write'fails
    let mut pilot = Acting::given("player.pilot");
    let mut store = BestTenStore { kept: Store::fake_unsaved(&[]) };
    let after = keep_score(&Summary { score: 650, wave: 2 }, &mut pilot, &mut store);
    assert!(after != Ok(Standing { best: list![kept(1, 650)], place: Some(1) }), "failed");
}

#[test]
fn a_poor_score_is_not_kept() {
    // y: covers keep_score > unchanged
    let mut pilot = Acting::given("player.pilot");
    let mut store = BestTenStore { kept: Store::fake(&ten_lines().iter().map(|l| l.as_str()).collect::<Vec<&str>>()) };
    let after = keep_score(&Summary { score: 50, wave: 1 }, &mut pilot, &mut store).expect("when");
    assert!(after.place.is_none(), "unplaced");
    assert!(after.best == full_ten(), "unchanged");
}
