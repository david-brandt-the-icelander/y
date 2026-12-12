//! Lowered from `y/src/shatterbelt/standing.test.y`. Each test says, in a comment, the path its Y source declares it covers.
//! An `or fail` in a test's `given` or `when` lowers to `expect`: a failure there fails the test.

use super::*;
use y_window::{block_on, Frame};

/// A kept score from wave 2.
///
/// - `place`: its place.
/// - `score`: the score.
/// - Returns the kept score.
fn in_wave_two(place: u32, score: u32) -> KeptScore {
    KeptScore { place, score, wave: 2 }
}

/// The best ten as the store keeps them: 1,000 points in first place, down to 100 in tenth, each from wave 2.
///
/// - Returns the store's lines.
fn ten_kept() -> List<YString> {
    list![YString::new("kept_score v1 1|1000;2"), YString::new("kept_score v1 2|900;2"), YString::new("kept_score v1 3|800;2"), YString::new("kept_score v1 4|700;2"), YString::new("kept_score v1 5|600;2"), YString::new("kept_score v1 6|500;2"), YString::new("kept_score v1 7|400;2"), YString::new("kept_score v1 8|300;2"), YString::new("kept_score v1 9|200;2"), YString::new("kept_score v1 10|100;2")]
}

/// The best ten, as `ten_kept` keeps them, best first.
///
/// - Returns the scores.
fn the_ten() -> List<KeptScore> {
    list![in_wave_two(1, 1000), in_wave_two(2, 900), in_wave_two(3, 800), in_wave_two(4, 700), in_wave_two(5, 600), in_wave_two(6, 500), in_wave_two(7, 400), in_wave_two(8, 300), in_wave_two(9, 200), in_wave_two(10, 100)]
}

/// A cockpit whose window shows these frames and is then closed, and whose clock moves on a quarter of a second, 15 steps,
/// each frame.
///
/// - `frames`: the keys held in each frame.
/// - Returns the cockpit.
fn a_cockpit(frames: List<Frame>) -> Cockpit {
    Cockpit { window: Window::fake_frames(frames.into_vec()), clock: Clock::fake(Duration::from_millis(250)), forever: Forever::fake() }
}

/// A frame with nothing held, in which the title screen is drawn, then frames holding Up and Space: the first starts a
/// game, and the ship thrusts and fires in the rest; then a frame with nothing held, and one that presses Space to go on
/// from the scores.
///
/// - `count`: how many frames hold Up and Space.
/// - Returns the frames.
fn looked_then_flown(count: u32) -> List<Frame> {
    let mut out: List<Frame> = list![Frame::default()];
    out.extend(List::from(list::repeated(Frame { keys: vec![Key::Up, Key::Space], clicks: Vec::new() }, count)));
    out.push(Frame::default());
    out.push(Frame { keys: vec![Key::Space], clicks: Vec::new() });
    out
}

#[test]
fn a_player_looks_up_the_best_ten() {
    // y: covers use case look_up_the_best_ten
    let mut onlooker = Acting::given("player.onlooker");
    let mut store = BestTenStore { kept: Store::fake(&ten_kept().iter().map(|l| l.as_str()).collect::<Vec<&str>>()) };
    let best = show_best(&mut onlooker, &mut store);
    assert!(best == Ok(the_ten()), "best_first");
}

#[test]
fn an_unreadable_best_ten_is_not_shown() {
    // y: covers use case look_up_the_best_ten > show.unreadable
    let mut onlooker = Acting::given("player.onlooker");
    let mut store = BestTenStore { kept: Store::fake(&["kept_score v1 1|lots;2"]) };
    let best = show_best(&mut onlooker, &mut store);
    assert!(best == Err(BestTenError::Unreadable { failure: RecordFailure { key: "1".to_string(), version: 1, reason: "`lots` is not a score".to_string() } }), "unreadable");
}

#[test]
fn a_pilot_keeps_a_best_score() {
    // y: covers use case keep_a_best_score
    let mut pilot = Acting::given("player.pilot");
    let mut store = BestTenStore { kept: Store::fake(&ten_kept().iter().map(|l| l.as_str()).collect::<Vec<&str>>()) };
    let after = keep_score(&Summary { score: 650, wave: 3 }, &mut pilot, &mut store).expect("when");
    assert!(after.place == Some(5), "fifth");
    assert!(list::at_number(&after.best, 5) == KeptScore { place: 5, score: 650, wave: 3 }, "in_its_place");
    assert!(store.read() == Ok(after.best), "kept");
}

#[test]
fn a_score_is_not_kept_when_the_best_ten_cannot_be_read() {
    // y: covers use case keep_a_best_score > keep.unreadable
    let mut pilot = Acting::given("player.pilot");
    let mut store = BestTenStore { kept: Store::fake(&["kept_score v1 1|lots;2"]) };
    let after = keep_score(&Summary { score: 650, wave: 3 }, &mut pilot, &mut store);
    assert!(after == Err(BestTenError::Unreadable { failure: RecordFailure { key: "1".to_string(), version: 1, reason: "`lots` is not a score".to_string() } }), "unreadable");
}

#[test]
fn a_score_is_lost_when_the_best_ten_cannot_be_written() {
    // y: covers use case keep_a_best_score > keep.unwritable
    let mut pilot = Acting::given("player.pilot");
    let mut store = BestTenStore { kept: Store::fake_unsaved(&ten_kept().iter().map(|l| l.as_str()).collect::<Vec<&str>>()) };
    let after = keep_score(&Summary { score: 650, wave: 3 }, &mut pilot, &mut store);
    assert!(after == Err(BestTenError::Unwritable { error: StoreError { reason: "the disk is full".to_string() } }), "unwritable");
}

#[test]
fn a_player_beats_their_best() {
    // y: covers journey beat_my_best
    let mut onlooker = Acting::given("player.onlooker");
    let mut cockpit = a_cockpit(looked_then_flown(244));
    let mut store = BestTenStore { kept: Store::fake(&["kept_score v1 1|200;1"]) };
    let mut random = Random::seeded(7);
    let open = block_on(one_round(&mut onlooker, &mut cockpit, &mut store, &mut random));
    assert!(open, "still_open");
    assert!(cockpit.window.written().iter().any(|line| line == "1.  200   wave 1"), "best_shown");
    assert!(store.read() == Ok(list![KeptScore { place: 1, score: 1780, wave: 1 }, KeptScore { place: 2, score: 200, wave: 1 }]), "beaten");
}

#[test]
fn with_room_a_score_is_kept() {
    // y: covers requirement best_ten_kept > good_enough_is_kept
    let mut pilot = Acting::given("player.pilot");
    let mut store = BestTenStore { kept: Store::fake(&["kept_score v1 1|1000;2"]) };
    let after = keep_score(&Summary { score: 5, wave: 1 }, &mut pilot, &mut store).expect("when");
    assert!(after.place == Some(2), "second");
}

#[test]
fn beating_the_tenth_is_kept() {
    // y: covers requirement best_ten_kept > good_enough_is_kept
    let mut pilot = Acting::given("player.pilot");
    let mut store = BestTenStore { kept: Store::fake(&ten_kept().iter().map(|l| l.as_str()).collect::<Vec<&str>>()) };
    let after = keep_score(&Summary { score: 101, wave: 1 }, &mut pilot, &mut store).expect("when");
    assert!(after.place == Some(10), "tenth");
}

#[test]
fn tying_the_tenth_is_not_kept() {
    // y: covers requirement best_ten_kept > good_enough_is_kept
    let mut pilot = Acting::given("player.pilot");
    let mut store = BestTenStore { kept: Store::fake(&ten_kept().iter().map(|l| l.as_str()).collect::<Vec<&str>>()) };
    let after = keep_score(&Summary { score: 100, wave: 1 }, &mut pilot, &mut store).expect("when");
    assert!(after.place.is_none(), "not_kept");
    assert!(store.read() == Ok(the_ten()), "unchanged");
}

#[test]
fn nothing_is_never_kept() {
    // y: covers requirement best_ten_kept > good_enough_is_kept
    let mut pilot = Acting::given("player.pilot");
    let mut store = BestTenStore { kept: Store::fake(&[]) };
    let after = keep_score(&Summary { score: 0, wave: 1 }, &mut pilot, &mut store).expect("when");
    assert!(after.place.is_none(), "not_kept");
    assert!(store.read() == Ok(List::new()), "none_kept");
}

#[test]
fn ten_are_kept_best_first() {
    // y: covers requirement best_ten_kept > ten_best_first
    let mut pilot = Acting::given("player.pilot");
    let mut store = BestTenStore { kept: Store::fake(&ten_kept().iter().map(|l| l.as_str()).collect::<Vec<&str>>()) };
    let after = keep_score(&Summary { score: 950, wave: 4 }, &mut pilot, &mut store).expect("when");
    assert!(after.best.count() == 10, "ten");
    assert!(list::at_number(&after.best, 2) == KeptScore { place: 2, score: 950, wave: 4 }, "second");
    assert!(list::at_number(&after.best, 3) == in_wave_two(3, 900), "moved_down");
    assert!(list::at_number(&after.best, 10) == in_wave_two(10, 200), "last_is_two_hundred");
}

#[test]
fn a_kept_score_lasts_to_the_next_run() {
    // y: covers requirement best_ten_kept > lasts_between_runs
    let mut pilot = Acting::given("player.pilot");
    let mut store = BestTenStore { kept: Store::fake(&[]) };
    let after = keep_score(&Summary { score: 400, wave: 2 }, &mut pilot, &mut store).expect("when");
    { let read_guard = BestTenStore { kept: Store::fake(&store.kept.lines().iter().map(|l| l.as_str()).collect::<Vec<&str>>()) }.read(); let value_v = read_guard == Ok(list![in_wave_two(1, 400)]); assert!(value_v, "read_again"); }
}
