//! Lowered from `y/src/shatterbelt/game/session.test.y`. Each test says, in a comment, the path its Y source declares it covers.
//! An `or fail` in a test's `given` or `when` lowers to `expect`: a failure there fails the test.

use super::*;
use y_window::{block_on, Frame};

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

/// A cockpit with a fake window, whose frames hold these keys down, and a clock that moves on a quarter of a second, 15
/// steps, each frame.
///
/// - `frames`: the keys held in each frame.
/// - Returns the cockpit.
fn fake_cockpit(frames: List<Frame>) -> Cockpit {
    Cockpit { window: Window::fake_frames(frames.into_vec()), clock: Clock::fake(Duration::from_millis(250)), forever: Forever::fake() }
}

/// Frames in which the player holds Up and Space: the ship thrusts and fires, and Space goes on past each screen.
///
/// - `count`: how many frames.
/// - Returns the frames.
fn thrusting_and_firing(count: u32) -> List<Frame> {
    List::from(list::repeated(Frame { keys: vec![Key::Up, Key::Space], clicks: Vec::new() }, count))
}

/// Frames in which the player holds Up and Space, then lets go, then presses Space: the scores after a game are shown
/// until that press.
///
/// - `count`: how many frames hold Up and Space.
/// - Returns the frames.
fn thrusting_then_going_on(count: u32) -> List<Frame> {
    let mut out = thrusting_and_firing(count);
    out.push(Frame::default());
    out.push(Frame { keys: vec![Key::Space], clicks: Vec::new() });
    out
}

#[test]
fn the_title_shows_the_best_ten() {
    // y: covers best_or_nothing > read.shown
    let mut onlooker = Acting::given("player.onlooker");
    let mut store = BestTenStore { kept: Store::fake(&ten_lines().iter().map(|l| l.as_str()).collect::<Vec<&str>>()) };
    let best = best_or_nothing(&mut onlooker, &mut store);
    assert!(best == full_ten(), "ten");
}

#[test]
fn an_unreadable_best_ten_is_not_shown() {
    // y: covers best_or_nothing > read.unreadable
    let mut onlooker = Acting::given("player.onlooker");
    let mut store = BestTenStore { kept: Store::fake(&["kept_score v1 1|lots;1"]) };
    let best = best_or_nothing(&mut onlooker, &mut store);
    assert!(best.is_empty(), "none");
}

#[test]
fn a_window_closed_at_the_title() {
    // y: covers one_round > closed
    let mut onlooker = Acting::given("player.onlooker");
    let mut cockpit = fake_cockpit(List::new());
    let mut store = BestTenStore { kept: Store::fake(&[]) };
    let mut random = Random::seeded(7);
    let open = block_on(one_round(&mut onlooker, &mut cockpit, &mut store, &mut random));
    assert!(!open, "closed");
}

#[test]
fn space_at_the_title_launches_a_game() {
    // y: covers one_round > asked
    let mut onlooker = Acting::given("player.onlooker");
    let mut cockpit = fake_cockpit(list![Frame { keys: vec![Key::Space], clicks: Vec::new() }]);
    let mut store = BestTenStore { kept: Store::fake(&[]) };
    let mut random = Random::seeded(7);
    let open = block_on(one_round(&mut onlooker, &mut cockpit, &mut store, &mut random));
    assert!(cockpit.window.frames_shown() == 1, "flown_a_frame");
    assert!(!open, "then_closed");
}

#[test]
fn a_game_is_flown_to_its_end() {
    // y: covers one_game > flown.over
    let mut onlooker = Acting::given("player.onlooker");
    let mut cockpit = fake_cockpit(thrusting_then_going_on(244));
    let mut store = BestTenStore { kept: Store::fake(&[]) };
    let mut random = Random::seeded(7);
    let open = block_on(one_game(&mut onlooker, &mut cockpit, &mut store, &mut random));
    assert!(open, "still_open");
    assert!(cockpit.window.frames_shown() == 245, "scores_shown_until_space_again");
    assert!(store.read() == Ok(list![KeptScore { place: 1, score: 1780, wave: 1 }]), "kept_first");
}

#[test]
fn a_window_closed_during_a_game() {
    // y: covers one_game > flown.closed
    let mut onlooker = Acting::given("player.onlooker");
    let mut cockpit = fake_cockpit(thrusting_and_firing(20));
    let mut store = BestTenStore { kept: Store::fake(&[]) };
    let mut random = Random::seeded(7);
    let open = block_on(one_game(&mut onlooker, &mut cockpit, &mut store, &mut random));
    assert!(!open, "closed");
    assert!(store.read() == Ok(List::new()), "none_kept");
}

#[test]
fn after_a_game_the_score_is_shown() {
    // y: covers afterwards > kept.done
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = fake_cockpit(list![Frame::default(), Frame { keys: vec![Key::Space], clicks: Vec::new() }]);
    let mut store = BestTenStore { kept: Store::fake(&ten_lines().iter().map(|l| l.as_str()).collect::<Vec<&str>>()) };
    let open = block_on(afterwards(&Summary { score: 650, wave: 2 }, &mut pilot, &mut cockpit, &mut store));
    assert!(open, "still_open");
    assert!(cockpit.window.written().iter().any(|line| line == "Score 650, in wave 2. Press Space or Enter."), "shown");
    assert!(cockpit.window.written().iter().any(|line| line == "5.  650   wave 2"), "fifth");
}

#[test]
fn after_a_game_a_score_not_kept_is_shown_alone() {
    // y: covers afterwards > kept.failed
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = fake_cockpit(list![Frame::default(), Frame { keys: vec![Key::Space], clicks: Vec::new() }]);
    let mut store = BestTenStore { kept: Store::fake_unsaved(&[]) };
    let open = block_on(afterwards(&Summary { score: 650, wave: 2 }, &mut pilot, &mut cockpit, &mut store));
    assert!(open, "still_open");
    assert!(cockpit.window.written().iter().any(|line| line == "Score 650, in wave 2. Press Space or Enter."), "shown");
    assert!(!cockpit.window.written().iter().any(|line| line == "1.  650   wave 2"), "alone");
}

#[test]
fn the_pilot_is_told_the_best_ten_could_not_be_read() {
    // y: covers complaint > why.unreadable
    let said = complaint(&BestTenError::Unreadable { failure: RecordFailure { key: "1".to_string(), version: 1, reason: "`lots` is not a score".to_string() } });
    assert!(said == "The best ten could not be read, so your score was not kept.", "told");
}

#[test]
fn the_pilot_is_told_the_best_ten_could_not_be_saved() {
    // y: covers complaint > why.unwritable
    let said = complaint(&BestTenError::Unwritable { error: StoreError { reason: "the disk is full".to_string() } });
    assert!(said == "The best ten could not be saved, so your score will not be there next time.", "told");
}

#[test]
fn play_ends_at_the_first_title() {
    // y: covers play > again
    let mut onlooker = Acting::given("player.onlooker");
    let mut cockpit = fake_cockpit(List::new());
    let mut store = BestTenStore { kept: Store::fake(&[]) };
    let mut random = Random::seeded(7);
    block_on(play(&mut onlooker, &mut cockpit, &mut store, &mut random));
    assert!(cockpit.window.frames_shown() == 0, "no_frame");
}

#[test]
fn play_goes_on_game_after_game() {
    // y: covers play > again'many
    let mut onlooker = Acting::given("player.onlooker");
    let mut cockpit = fake_cockpit(thrusting_then_going_on(244));
    let mut store = BestTenStore { kept: Store::fake(&[]) };
    let mut random = Random::seeded(7);
    block_on(play(&mut onlooker, &mut cockpit, &mut store, &mut random));
    assert!(cockpit.window.frames_shown() == 246, "every_frame");
    assert!(store.read() == Ok(list![KeptScore { place: 1, score: 1780, wave: 1 }]), "first_game_kept");
}
