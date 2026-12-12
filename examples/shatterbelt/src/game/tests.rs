//! Lowered from `y/src/shatterbelt/game.test.y`. Each test says, in a comment, the path its Y source declares it covers.
//! An `or fail` in a test's `given` or `when` lowers to `expect`: a failure there fails the test.

use super::*;
use y_window::{block_on, Frame};

/// A game in wave 1 with no rock in it yet: its ship at the centre, no longer guarded, and two more ships waiting.
///
/// - Returns the game.
fn flying() -> Game {
    let mut game = new_game(7);
    let k0_0_f64: f64 = 0.0;
    game.ship.guarded = k0_0_f64;
    game.wave = 1;
    game.wave_due = false;
    game
}

/// A rock that does not move.
///
/// - `x`: where it is across.
/// - `y`: where it is down.
/// - `size`: its size.
/// - Returns the rock.
fn still_rock(x: f64, y: f64, size: RockSize) -> Rock {
    let k0_0_f64: f64 = 0.0;
    let k0_0_f64_2: f64 = 0.0;
    Rock { at: Vector { x, y }, velocity: Vector { x: k0_0_f64, y: k0_0_f64_2 }, size, made_of: Material::Stone, hits_left: 1 }
}

/// A shot that does not move.
///
/// - `x`: where it is across.
/// - `y`: where it is down.
/// - `left`: how long it has left, in seconds.
/// - Returns the shot.
fn still_shot(x: f64, y: f64, left: f64) -> Shot {
    let k0_0_f64: f64 = 0.0;
    let k0_0_f64_2: f64 = 0.0;
    Shot { at: Vector { x, y }, velocity: Vector { x: k0_0_f64, y: k0_0_f64_2 }, left }
}

/// Nothing held down.
///
/// - Returns the controls.
fn nothing_held() -> Controls {
    Controls { left: false, right: false, thrust: false, fire: false, blink: false }
}

/// Space held down, and nothing else.
///
/// - Returns the controls.
fn firing() -> Controls {
    Controls { left: false, right: false, thrust: false, fire: true, blink: false }
}

/// Down held down, and nothing else.
///
/// - Returns the controls.
fn blinking() -> Controls {
    Controls { left: false, right: false, thrust: false, fire: false, blink: true }
}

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

/// A pod that does not move.
///
/// - `x`: where it is across.
/// - `y`: where it is down.
/// - `holds`: what it holds.
/// - `steps`: how many steps it lasts yet.
/// - Returns the pod.
fn still_pod(x: f64, y: f64, holds: PodKind, steps: u32) -> Pod {
    let k0_0_f64: f64 = 0.0;
    let k0_0_f64_2: f64 = 0.0;
    Pod { at: Vector { x, y }, velocity: Vector { x: k0_0_f64, y: k0_0_f64_2 }, holds, steps_left: steps }
}

/// A crystal rock that does not move.
///
/// - `x`: where it is across.
/// - `y`: where it is down.
/// - Returns the rock.
fn still_crystal(x: f64, y: f64) -> Rock {
    let mut crystal = still_rock(x, y, RockSize::Small);
    crystal.made_of = Material::Crystal;
    crystal
}

/// A drone that does not move, ready to fire in 30 steps.
///
/// - `x`: where it is across.
/// - `y`: where it is down.
/// - `hunter`: whether it is a hunter.
/// - Returns the drone.
fn still_drone(x: f64, y: f64, hunter: bool) -> Drone {
    let k0_0_f64: f64 = 0.0;
    let k0_0_f64_2: f64 = 0.0;
    Drone { at: Vector { x, y }, velocity: Vector { x: k0_0_f64, y: k0_0_f64_2 }, hunter, fire_steps: 30 }
}

/// A game in wave 1 with one rock resting in a far corner, so that no wave is due, and a drone due within a step.
///
/// - Returns the game.
fn drone_due() -> Game {
    let mut game = flying();
    game.rocks = list![still_rock(1200.0_f64, 740.0_f64, RockSize::Small)];
    let k0_01_f64: f64 = 0.01;
    game.drone_in = k0_01_f64;
    game
}

#[test]
fn a_new_game_waits_for_wave_one() {
    // y: covers new_game
    let started = new_game(7);
    assert!(started.wave == 0, "no_wave_yet");
    let value_v = started.wave_due && { let k1_5_f64: f64 = 1.5; started.wave_in == k1_5_f64 };
    assert!(value_v, "wave_one_due");
    assert!(started.spare == 2, "two_waiting");
    assert!(started.score == 0, "no_score");
    assert!(started.flying, "flying");
}

#[test]
fn a_new_ship_is_guarded_at_the_centre() {
    // y: covers new_ship
    let made = new_ship();
    let k640_0_f64: f64 = 640.0;
    let k400_0_f64: f64 = 400.0;
    assert!(made.at == Vector { x: k640_0_f64, y: k400_0_f64 }, "at_the_centre");
    let k0_0_f64: f64 = 0.0;
    let k0_0_f64_2: f64 = 0.0;
    assert!(made.velocity == Vector { x: k0_0_f64, y: k0_0_f64_2 }, "still");
    let k0_0_f64_3: f64 = 0.0;
    let kneg1_0_f64: f64 = -1.0;
    assert!(made.heading == Vector { x: k0_0_f64_3, y: kneg1_0_f64 }, "pointing_up");
    let k3_0_f64: f64 = 3.0;
    assert!(made.guarded == k3_0_f64, "guarded");
}

#[test]
fn the_letters_and_space_are_controls() {
    // y: covers controls_from
    let read = controls_from(&list![Key::A, Key::W, Key::Space]);
    assert!(read.left, "left");
    assert!(!read.right, "not_right");
    assert!(read.thrust, "thrust");
    assert!(read.fire, "fire");
    assert!(!read.blink, "no_blink");
}

#[test]
fn either_key_counts() {
    // y: covers either
    let down = either(&list![Key::D], Key::Right, Key::D);
    assert!(down, "held");
}

#[test]
fn a_step_moves_the_game_on() {
    // y: covers advance
    let mut game = new_game(7);
    advance(&mut game, &nothing_held());
    let k1_5_f64: f64 = 1.5;
    assert!(game.wave_in < k1_5_f64, "nearer");
    assert!(game.flying, "still_flying");
}

#[test]
fn a_ship_in_the_field_turns() {
    // y: covers steer > aboard
    let mut game = flying();
    steer(&mut game, &Controls { left: true, right: false, thrust: false, fire: false, blink: false });
    let k0_0_f64: f64 = 0.0;
    assert!(game.ship.heading.x < k0_0_f64, "turned");
}

#[test]
fn a_ship_coming_back_does_not_turn() {
    // y: covers steer > waiting
    let mut game = flying();
    game.flying = false;
    steer(&mut game, &Controls { left: true, right: false, thrust: false, fire: false, blink: false });
    let k0_0_f64: f64 = 0.0;
    let kneg1_0_f64: f64 = -1.0;
    assert!(game.ship.heading == Vector { x: k0_0_f64, y: kneg1_0_f64 }, "not_turned");
}

#[test]
fn a_handled_ship_moves_and_its_guard_runs_down() {
    // y: covers handled
    let moved = handled(&new_ship(), &Controls { left: false, right: false, thrust: true, fire: false, blink: false });
    let k0_0_f64: f64 = 0.0;
    assert!(moved.velocity.y < k0_0_f64, "faster");
    let k400_0_f64: f64 = 400.0;
    assert!(moved.at.y < k400_0_f64, "moved_up");
    let k3_0_f64: f64 = 3.0;
    assert!(moved.guarded < k3_0_f64, "less_guarded");
}

#[test]
fn left_turns_anticlockwise() {
    // y: covers turned_left > left
    let k0_0_f64: f64 = 0.0;
    let kneg1_0_f64: f64 = -1.0;
    let now = turned_left(&Vector { x: k0_0_f64, y: kneg1_0_f64 }, true);
    let k0_0_f64_2: f64 = 0.0;
    assert!(now.x < k0_0_f64_2, "to_the_left");
    let kneg0_074_f64: f64 = -0.074;
    let value_v = now.x > kneg0_074_f64 && { let kneg0_073_f64: f64 = -0.073; now.x < kneg0_073_f64 };
    assert!(value_v, "by_a_step");
}

#[test]
fn no_left_no_turn() {
    // y: covers turned_left > straight
    let k0_0_f64: f64 = 0.0;
    let kneg1_0_f64: f64 = -1.0;
    let now = turned_left(&Vector { x: k0_0_f64, y: kneg1_0_f64 }, false);
    let k0_0_f64_2: f64 = 0.0;
    let kneg1_0_f64_2: f64 = -1.0;
    assert!(now == Vector { x: k0_0_f64_2, y: kneg1_0_f64_2 }, "straight");
}

#[test]
fn right_turns_clockwise() {
    // y: covers turned_right > right
    let k0_0_f64: f64 = 0.0;
    let kneg1_0_f64: f64 = -1.0;
    let now = turned_right(&Vector { x: k0_0_f64, y: kneg1_0_f64 }, true);
    let k0_0_f64_2: f64 = 0.0;
    assert!(now.x > k0_0_f64_2, "to_the_right");
}

#[test]
fn no_right_no_turn() {
    // y: covers turned_right > straight
    let k0_0_f64: f64 = 0.0;
    let kneg1_0_f64: f64 = -1.0;
    let now = turned_right(&Vector { x: k0_0_f64, y: kneg1_0_f64 }, false);
    let k0_0_f64_2: f64 = 0.0;
    let kneg1_0_f64_2: f64 = -1.0;
    assert!(now == Vector { x: k0_0_f64_2, y: kneg1_0_f64_2 }, "straight");
}

#[test]
fn thrust_adds_speed() {
    // y: covers thrusted > pushing
    let k0_0_f64: f64 = 0.0;
    let k0_0_f64_2: f64 = 0.0;
    let k1_0_f64: f64 = 1.0;
    let k0_0_f64_3: f64 = 0.0;
    let now = thrusted(&Vector { x: k0_0_f64, y: k0_0_f64_2 }, &Vector { x: k1_0_f64, y: k0_0_f64_3 }, true);
    let k5_66_f64: f64 = 5.66;
    let value_v = now.x > k5_66_f64 && { let k5_67_f64: f64 = 5.67; now.x < k5_67_f64 } && { let k0_0_f64_4: f64 = 0.0; now.y == k0_0_f64_4 };
    assert!(value_v, "along_the_heading");
}

#[test]
fn without_thrust_a_ship_slows() {
    // y: covers thrusted > coasting
    let k100_0_f64: f64 = 100.0;
    let k0_0_f64: f64 = 0.0;
    let k0_0_f64_2: f64 = 0.0;
    let kneg1_0_f64: f64 = -1.0;
    let now = thrusted(&Vector { x: k100_0_f64, y: k0_0_f64 }, &Vector { x: k0_0_f64_2, y: kneg1_0_f64 }, false);
    let k99_0_f64: f64 = 99.0;
    let value_v = now.x > k99_0_f64 && { let k99_01_f64: f64 = 99.01; now.x < k99_01_f64 };
    assert!(value_v, "slower");
}

#[test]
fn top_speed_caps() {
    // y: covers capped > too_fast
    let k500_0_f64: f64 = 500.0;
    let k0_0_f64: f64 = 0.0;
    let now = capped(&Vector { x: k500_0_f64, y: k0_0_f64 });
    let k430_0_f64: f64 = 430.0;
    let k0_0_f64_2: f64 = 0.0;
    assert!(now == Vector { x: k430_0_f64, y: k0_0_f64_2 }, "at_the_top");
}

#[test]
fn slower_than_the_top_is_kept() {
    // y: covers capped > within
    let k300_0_f64: f64 = 300.0;
    let k0_0_f64: f64 = 0.0;
    let now = capped(&Vector { x: k300_0_f64, y: k0_0_f64 });
    let k300_0_f64_2: f64 = 300.0;
    let k0_0_f64_2: f64 = 0.0;
    assert!(now == Vector { x: k300_0_f64_2, y: k0_0_f64_2 }, "kept");
}

#[test]
fn space_fires() {
    // y: covers fire > shooting
    let mut game = flying();
    fire(&mut game, &firing());
    assert!(game.shots.count() == 1, "one_shot");
    let k0_0_f64: f64 = 0.0;
    assert!(game.since_shot == k0_0_f64, "reloading");
    assert!(game.trigger_held, "held");
}

#[test]
fn without_space_nothing_fires() {
    // y: covers fire > holding_fire'1
    let mut game = flying();
    fire(&mut game, &nothing_held());
    assert!(game.shots.is_empty(), "no_shot");
    let k1_0_f64: f64 = 1.0;
    assert!(game.since_shot > k1_0_f64, "longer");
    assert!(!game.trigger_held, "released");
}

#[test]
fn space_does_not_fire_too_soon() {
    // y: covers fire > holding_fire'2
    let mut game = flying();
    let k0_0_f64: f64 = 0.0;
    game.since_shot = k0_0_f64;
    fire(&mut game, &firing());
    assert!(game.shots.is_empty(), "no_shot");
}

#[test]
fn down_blinks_the_ship() {
    // y: covers blink > blinking
    let mut game = flying();
    blink(&mut game, &blinking());
    let k640_0_f64: f64 = 640.0;
    let k170_0_f64: f64 = 170.0;
    assert!(game.ship.at == Vector { x: k640_0_f64, y: k170_0_f64 }, "ahead");
    assert!(game.blink_steps == 180, "recharging");
    assert!(game.blink_held, "held");
}

#[test]
fn without_down_the_blink_recharges() {
    // y: covers blink > recharging'1
    let mut game = flying();
    game.blink_steps = 60;
    blink(&mut game, &nothing_held());
    let k640_0_f64: f64 = 640.0;
    let k400_0_f64: f64 = 400.0;
    assert!(game.ship.at == Vector { x: k640_0_f64, y: k400_0_f64 }, "stays");
    assert!(game.blink_steps == 59, "a_step_nearer");
    assert!(!game.blink_held, "released");
}

#[test]
fn down_held_does_not_blink_again() {
    // y: covers blink > recharging'2
    let mut game = flying();
    game.blink_held = true;
    blink(&mut game, &blinking());
    let k640_0_f64: f64 = 640.0;
    let k400_0_f64: f64 = 400.0;
    assert!(game.ship.at == Vector { x: k640_0_f64, y: k400_0_f64 }, "stays");
}

#[test]
fn a_lost_ship_does_not_blink() {
    // y: covers blink > recharging'3
    let mut game = flying();
    game.flying = false;
    blink(&mut game, &blinking());
    assert!(game.blink_steps == 0, "not_charged");
}

#[test]
fn a_blink_must_recharge() {
    // y: covers blink > recharging'4
    let mut game = flying();
    game.blink_steps = 120;
    blink(&mut game, &blinking());
    let k640_0_f64: f64 = 640.0;
    let k400_0_f64: f64 = 400.0;
    assert!(game.ship.at == Vector { x: k640_0_f64, y: k400_0_f64 }, "stays");
    assert!(game.blink_steps == 119, "a_step_nearer");
}

#[test]
fn a_blinked_ship_wraps_and_is_guarded() {
    // y: covers blinked
    let mut ship = new_ship();
    let k640_0_f64: f64 = 640.0;
    let k100_0_f64: f64 = 100.0;
    ship.at = Vector { x: k640_0_f64, y: k100_0_f64 };
    let k0_0_f64: f64 = 0.0;
    ship.guarded = k0_0_f64;
    let moved = blinked(&ship);
    let k640_0_f64_2: f64 = 640.0;
    let k670_0_f64: f64 = 670.0;
    assert!(moved.at == Vector { x: k640_0_f64_2, y: k670_0_f64 }, "across");
    let k0_5_f64: f64 = 0.5;
    assert!(moved.guarded == k0_5_f64, "guarded");
}

#[test]
fn a_ship_may_fire() {
    // y: covers may_shoot
    let ready = may_shoot(&flying());
    assert!(ready, "may");
}

#[test]
fn holding_fires_slowly() {
    // y: covers reload_time > holding > steady
    let wait = reload_time(true, Gun::Plain);
    let k0_24_f64: f64 = 0.24;
    assert!(wait == k0_24_f64, "slow");
}

#[test]
fn pressing_fires_quickly() {
    // y: covers reload_time > pressed
    let wait = reload_time(false, Gun::Plain);
    let k0_1_f64: f64 = 0.1;
    assert!(wait == k0_1_f64, "quick");
}

#[test]
fn a_shot_leaves_the_nose() {
    // y: covers shot_from
    let fired = shot_from(&new_ship());
    let k640_0_f64: f64 = 640.0;
    let k386_0_f64: f64 = 386.0;
    assert!(fired.at == Vector { x: k640_0_f64, y: k386_0_f64 }, "at_the_nose");
    let k0_0_f64: f64 = 0.0;
    let kneg640_0_f64: f64 = -640.0;
    assert!(fired.velocity == Vector { x: k0_0_f64, y: kneg640_0_f64 }, "forward");
    let k0_95_f64: f64 = 0.95;
    assert!(fired.left == k0_95_f64, "lasting");
}

#[test]
fn drifting_moves_shots_and_rock() {
    // y: covers drift
    let mut game = flying();
    game.shots = list![Shot { at: Vector { x: 100.0_f64, y: 100.0_f64 }, velocity: Vector { x: 60.0_f64, y: 0.0_f64 }, left: 0.5_f64 }];
    game.rocks = list![Rock { at: Vector { x: 200.0_f64, y: 200.0_f64 }, velocity: Vector { x: 0.0_f64, y: 60.0_f64 }, size: RockSize::Large, made_of: Material::Stone, hits_left: 1 }];
    drift(&mut game);
    let k101_0_f64: f64 = 101.0;
    let k100_0_f64: f64 = 100.0;
    assert!(game.shots[0].at == Vector { x: k101_0_f64, y: k100_0_f64 }, "shot_moved");
    let k200_0_f64: f64 = 200.0;
    let k201_0_f64: f64 = 201.0;
    assert!(game.rocks[0].at == Vector { x: k200_0_f64, y: k201_0_f64 }, "rock_moved");
}

#[test]
fn no_shots_fly_on() {
    // y: covers flown > no_shots
    let flying = flown(&List::new());
    assert!(flying.is_empty(), "none");
}

#[test]
fn a_shot_with_time_left_flies_on() {
    // y: covers flown > one > lasting
    let flying = flown(&list![still_shot(10.0_f64, 10.0_f64, 0.5_f64)]);
    assert!(flying.count() == 1, "flies_on");
}

#[test]
fn a_shot_whose_time_is_up_is_gone() {
    // y: covers flown > one > spent'eq
    let flying = flown(&list![still_shot(10.0_f64, 10.0_f64, 0.016666666666666666_f64)]);
    assert!(flying.is_empty(), "gone");
}

#[test]
fn a_shot_with_less_than_a_step_is_gone() {
    // y: covers flown > one > spent'lt
    let flying = flown(&list![still_shot(10.0_f64, 10.0_f64, 0.01_f64)]);
    assert!(flying.is_empty(), "gone");
}

#[test]
fn two_shots_fly_on() {
    // y: covers flown > one'many > lasting
    let flying = flown(&list![still_shot(10.0_f64, 10.0_f64, 0.5_f64), still_shot(20.0_f64, 10.0_f64, 0.5_f64)]);
    assert!(flying.count() == 2, "both");
}

#[test]
fn of_two_shots_the_spent_one_goes() {
    // y: covers flown > one'many > spent'eq
    let flying = flown(&list![still_shot(10.0_f64, 10.0_f64, 0.5_f64), still_shot(20.0_f64, 10.0_f64, 0.016666666666666666_f64)]);
    assert!(flying.count() == 1, "one_left");
}

#[test]
fn of_two_shots_the_nearly_spent_one_goes() {
    // y: covers flown > one'many > spent'lt
    let flying = flown(&list![still_shot(10.0_f64, 10.0_f64, 0.5_f64), still_shot(20.0_f64, 10.0_f64, 0.01_f64)]);
    assert!(flying.count() == 1, "one_left");
}

#[test]
fn no_rock_drifts() {
    // y: covers drifted > no_rock
    let moved = drifted(&List::new());
    assert!(moved.is_empty(), "none");
}

#[test]
fn a_rock_drifts_across_an_edge() {
    // y: covers drifted > one
    let moved = drifted(&list![Rock { at: Vector { x: 1279.5_f64, y: 10.0_f64 }, velocity: Vector { x: 60.0_f64, y: 0.0_f64 }, size: RockSize::Small, made_of: Material::Stone, hits_left: 1 }]);
    let k0_5_f64: f64 = 0.5;
    let k10_0_f64: f64 = 10.0;
    assert!(moved[0].at == Vector { x: k0_5_f64, y: k10_0_f64 }, "wrapped");
}

#[test]
fn every_rock_drifts() {
    // y: covers drifted > one'many
    let moved = drifted(&list![still_rock(10.0_f64, 10.0_f64, RockSize::Small), still_rock(20.0_f64, 10.0_f64, RockSize::Small)]);
    assert!(moved.count() == 2, "both");
}

#[test]
fn with_no_rock_nothing_is_shot() {
    // y: covers shoot_rocks > no_rock
    let mut game = flying();
    game.shots = list![still_shot(100.0_f64, 100.0_f64, 0.5_f64)];
    shoot_rocks(&mut game);
    assert!(game.shots.count() == 1, "shot_flies_on");
}

#[test]
fn a_rock_no_shot_touches_stays_whole() {
    // y: covers shoot_rocks > one > missed
    let mut game = flying();
    game.rocks = list![still_rock(100.0_f64, 100.0_f64, RockSize::Large)];
    game.shots = list![still_shot(300.0_f64, 300.0_f64, 0.5_f64)];
    shoot_rocks(&mut game);
    assert!(game.rocks.count() == 1, "whole");
    assert!(game.score == 0, "no_score");
}

#[test]
fn a_shot_breaks_a_large_rock() {
    // y: covers shoot_rocks > one > struck
    let mut game = flying();
    game.rocks = list![still_rock(100.0_f64, 100.0_f64, RockSize::Large)];
    game.shots = list![still_shot(110.0_f64, 100.0_f64, 0.5_f64)];
    shoot_rocks(&mut game);
    assert!(game.rocks.count() == 2 && game.rocks[0].size == RockSize::Medium && game.rocks[1].size == RockSize::Medium, "two_medium");
    assert!(game.score == 25, "scored");
    assert!(game.shots.is_empty(), "shot_spent");
}

#[test]
fn rocks_no_shot_touches_stay_whole() {
    // y: covers shoot_rocks > one'many > missed
    let mut game = flying();
    game.rocks = list![still_rock(100.0_f64, 100.0_f64, RockSize::Large), still_rock(500.0_f64, 100.0_f64, RockSize::Large)];
    shoot_rocks(&mut game);
    assert!(game.rocks.count() == 2, "whole");
}

#[test]
fn of_two_rocks_the_one_shot_breaks() {
    // y: covers shoot_rocks > one'many > struck
    let mut game = flying();
    game.rocks = list![still_rock(100.0_f64, 100.0_f64, RockSize::Large), still_rock(500.0_f64, 100.0_f64, RockSize::Small)];
    game.shots = list![still_shot(505.0_f64, 100.0_f64, 0.5_f64)];
    shoot_rocks(&mut game);
    assert!(game.rocks.count() == 1, "small_gone");
    assert!(game.score == 120, "scored");
}

#[test]
fn no_shots_touch_nothing() {
    // y: covers touched_by > no_shots
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let touched = touched_by(&List::new(), &still_rock(k100_0_f64, k100_0_f64_2, RockSize::Large));
    assert!(!touched, "untouched");
}

#[test]
fn a_shot_inside_a_rock_touches_it() {
    // y: covers touched_by > one > hit
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let touched = touched_by(&list![still_shot(100.0_f64, 130.0_f64, 0.5_f64)], &still_rock(k100_0_f64, k100_0_f64_2, RockSize::Large));
    assert!(touched, "hit");
}

#[test]
fn a_shot_outside_a_rock_misses() {
    // y: covers touched_by > one > passed
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let touched = touched_by(&list![still_shot(100.0_f64, 150.0_f64, 0.5_f64)], &still_rock(k100_0_f64, k100_0_f64_2, RockSize::Large));
    assert!(!touched, "missed");
}

#[test]
fn the_second_shot_touches() {
    // y: covers touched_by > one'many > hit
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let touched = touched_by(&list![still_shot(400.0_f64, 400.0_f64, 0.5_f64), still_shot(100.0_f64, 100.0_f64, 0.5_f64)], &still_rock(k100_0_f64, k100_0_f64_2, RockSize::Small));
    assert!(touched, "hit");
}

#[test]
fn neither_shot_touches() {
    // y: covers touched_by > one'many > passed
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let touched = touched_by(&list![still_shot(400.0_f64, 400.0_f64, 0.5_f64), still_shot(500.0_f64, 500.0_f64, 0.5_f64)], &still_rock(k100_0_f64, k100_0_f64_2, RockSize::Small));
    assert!(!touched, "missed");
}

#[test]
fn no_shots_none_missing() {
    // y: covers missing > no_shots
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let left = missing(&List::new(), &still_rock(k100_0_f64, k100_0_f64_2, RockSize::Large));
    assert!(left.is_empty(), "none");
}

#[test]
fn a_shot_that_hits_is_used_up() {
    // y: covers missing > one > hit
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let left = missing(&list![still_shot(100.0_f64, 100.0_f64, 0.5_f64)], &still_rock(k100_0_f64, k100_0_f64_2, RockSize::Large));
    assert!(left.is_empty(), "used_up");
}

#[test]
fn a_shot_that_misses_flies_on() {
    // y: covers missing > one > passed
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let left = missing(&list![still_shot(300.0_f64, 100.0_f64, 0.5_f64)], &still_rock(k100_0_f64, k100_0_f64_2, RockSize::Large));
    assert!(left.count() == 1, "flies_on");
}

#[test]
fn of_two_shots_the_hit_is_used_up() {
    // y: covers missing > one'many > hit
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let left = missing(&list![still_shot(300.0_f64, 100.0_f64, 0.5_f64), still_shot(100.0_f64, 100.0_f64, 0.5_f64)], &still_rock(k100_0_f64, k100_0_f64_2, RockSize::Large));
    assert!(left == list![still_shot(300.0_f64, 100.0_f64, 0.5_f64)], "one_flies_on");
}

#[test]
fn two_shots_that_miss_fly_on() {
    // y: covers missing > one'many > passed
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let left = missing(&list![still_shot(300.0_f64, 100.0_f64, 0.5_f64), still_shot(400.0_f64, 100.0_f64, 0.5_f64)], &still_rock(k100_0_f64, k100_0_f64_2, RockSize::Large));
    assert!(left.count() == 2, "both");
}

#[test]
fn within_reach_counts_the_margin() {
    // y: covers within_reach
    let k100_0_f64: f64 = 100.0;
    let k155_0_f64: f64 = 155.0;
    let k100_0_f64_2: f64 = 100.0;
    let k100_0_f64_3: f64 = 100.0;
    let k14_0_f64: f64 = 14.0;
    let inside = within_reach(&Vector { x: k100_0_f64, y: k155_0_f64 }, &still_rock(k100_0_f64_2, k100_0_f64_3, RockSize::Large), k14_0_f64);
    assert!(inside, "reached");
}

#[test]
fn breaking_a_rock_scores_and_leaves_pieces() {
    // y: covers break_up
    let mut game = flying();
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    break_up(&mut game, &still_rock(k100_0_f64, k100_0_f64_2, RockSize::Medium));
    assert!(game.score == 60, "scored");
    assert!(game.rocks.count() == 2, "two_small");
}

#[test]
fn a_large_rock_breaks_in_two() {
    // y: covers pieces_of > broken.large
    let mut game = flying();
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let pieces = pieces_of(&mut game, &still_rock(k100_0_f64, k100_0_f64_2, RockSize::Large));
    assert!(pieces.count() == 2, "two_medium");
    assert!(pieces[0].size == RockSize::Medium, "medium");
}

#[test]
fn a_medium_rock_breaks_in_two() {
    // y: covers pieces_of > broken.medium
    let mut game = flying();
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let pieces = pieces_of(&mut game, &still_rock(k100_0_f64, k100_0_f64_2, RockSize::Medium));
    assert!(pieces.count() == 2 && pieces[1].size == RockSize::Small, "two_small");
}

#[test]
fn a_small_rock_is_destroyed() {
    // y: covers pieces_of > broken.small
    let mut game = flying();
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let pieces = pieces_of(&mut game, &still_rock(k100_0_f64, k100_0_f64_2, RockSize::Small));
    assert!(pieces.is_empty(), "nothing");
}

#[test]
fn a_piece_flies_off() {
    // y: covers piece
    let mut game = flying();
    let k10_0_f64: f64 = 10.0;
    let k20_0_f64: f64 = 20.0;
    let made = piece(&mut game, Vector { x: k10_0_f64, y: k20_0_f64 }, RockSize::Small, Material::Stone);
    let k10_0_f64_2: f64 = 10.0;
    let k20_0_f64_2: f64 = 20.0;
    assert!(made.at == Vector { x: k10_0_f64_2, y: k20_0_f64_2 }, "where_it_broke");
    let k100_0_f64: f64 = 100.0;
    let value_v = length(&made.velocity) >= k100_0_f64 && { let k150_0_f64: f64 = 150.0; length(&made.velocity) <= k150_0_f64 };
    assert!(value_v, "fast_enough");
}

#[test]
fn a_quick_hit_goes_on_the_streak() {
    // y: covers score_hit > going_on'lt
    let mut game = flying();
    game.streak = 5;
    game.since_hit = 30;
    score_hit(&mut game, 120);
    assert!(game.streak == 6, "sixth");
    assert!(game.score == 240, "doubled");
    assert!(game.since_hit == 0, "just_now");
}

#[test]
fn a_hit_at_the_edge_of_the_window_goes_on() {
    // y: covers score_hit > going_on'eq
    let mut game = flying();
    game.streak = 2;
    game.since_hit = 96;
    score_hit(&mut game, 25);
    assert!(game.streak == 3, "third");
}

#[test]
fn a_slow_hit_starts_a_new_streak() {
    // y: covers score_hit > ended
    let mut game = flying();
    game.streak = 7;
    game.since_hit = 97;
    score_hit(&mut game, 60);
    assert!(game.streak == 1, "first");
    assert!(game.score == 60, "alone");
}

#[test]
fn sixteen_hits_quadruple() {
    // y: covers multiplier > fourth
    let times = multiplier(16);
    assert!(times == 4, "four");
}

#[test]
fn fifteen_hits_triple() {
    // y: covers multiplier > below_fourth'eq > third
    let times = multiplier(15);
    assert!(times == 3, "three");
}

#[test]
fn eleven_hits_triple() {
    // y: covers multiplier > below_fourth'lt > third
    let times = multiplier(11);
    assert!(times == 3, "three");
}

#[test]
fn ten_hits_double() {
    // y: covers multiplier > below_fourth'lt > below_third'eq > second
    let times = multiplier(10);
    assert!(times == 2, "two");
}

#[test]
fn six_hits_double() {
    // y: covers multiplier > below_fourth'lt > below_third'lt > second
    let times = multiplier(6);
    assert!(times == 2, "two");
}

#[test]
fn five_hits_single() {
    // y: covers multiplier > below_fourth'lt > below_third'lt > first'eq
    let times = multiplier(5);
    assert!(times == 1, "one");
}

#[test]
fn one_hit_single() {
    // y: covers multiplier > below_fourth'lt > below_third'lt > first'lt
    let times = multiplier(1);
    assert!(times == 1, "one");
}

#[test]
fn crystal_splits_in_three() {
    // y: covers split > three
    let mut game = flying();
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let mut crystal = still_rock(k100_0_f64, k100_0_f64_2, RockSize::Large);
    crystal.made_of = Material::Crystal;
    let pieces = split(&mut game, &crystal, RockSize::Medium);
    assert!(pieces.count() == 3, "three");
    assert!(list::at_number(&pieces, 3).made_of == Material::Crystal, "crystal_still");
    assert!(list::at_number(&pieces, 3).size == RockSize::Medium, "medium");
}

#[test]
fn stone_splits_in_two() {
    // y: covers split > two
    let mut game = flying();
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let pieces = split(&mut game, &still_rock(k100_0_f64, k100_0_f64_2, RockSize::Medium), RockSize::Small);
    assert!(pieces.count() == 2, "two");
    assert!(list::at_number(&pieces, 2).made_of == Material::Stone, "stone_still");
}

#[test]
fn crystal_is_worth_double() {
    // y: covers worth_times > crystal
    let times = worth_times(Material::Crystal);
    assert!(times == 2, "double");
}

#[test]
fn stone_is_worth_its_size() {
    // y: covers worth_times > not_crystal > stone
    let times = worth_times(Material::Stone);
    assert!(times == 1, "single");
}

#[test]
fn iron_is_worth_triple() {
    // y: covers worth_times > not_crystal > iron
    let times = worth_times(Material::Iron);
    assert!(times == 3, "triple");
}

#[test]
fn iron_takes_two_hits() {
    // y: covers hits_for > iron
    let hits = hits_for(Material::Iron);
    assert!(hits == 2, "two");
}

#[test]
fn crystal_takes_one_hit() {
    // y: covers hits_for > brittle
    let hits = hits_for(Material::Crystal);
    assert!(hits == 1, "one");
}

#[test]
fn a_roll_under_the_iron_share_makes_iron() {
    // y: covers material_of > ferrous
    let k0_09_f64: f64 = 0.09;
    let k0_1_f64: f64 = 0.1;
    let made_of = material_of(k0_09_f64, k0_1_f64);
    assert!(made_of == Material::Iron, "iron");
}

#[test]
fn crystal_comes_after_iron() {
    // y: covers material_of > not_ferrous > crystal
    let k0_27_f64: f64 = 0.27;
    let k0_1_f64: f64 = 0.1;
    let made_of = material_of(k0_27_f64, k0_1_f64);
    assert!(made_of == Material::Crystal, "crystal");
}

#[test]
fn no_iron_before_wave_three() {
    // y: covers iron_share > early
    let share = iron_share(2);
    let k0_0_f64: f64 = 0.0;
    assert!(share == k0_0_f64, "none");
}

#[test]
fn wave_three_is_a_tenth_iron() {
    // y: covers iron_share > ferrous'eq
    let share = iron_share(3);
    let k0_1_f64: f64 = 0.1;
    assert!(share == k0_1_f64, "a_tenth");
}

#[test]
fn wave_five_is_eighteen_hundredths_iron() {
    // y: covers iron_share > ferrous'gt
    let share = iron_share(5);
    let k0_18_f64: f64 = 0.18;
    assert!(share == k0_18_f64, "eighteen");
}

#[test]
fn iron_stops_at_three_tenths() {
    // y: covers iron_share > ferrous'gt
    let share = iron_share(20);
    let k0_3_f64: f64 = 0.3;
    assert!(share == k0_3_f64, "three_tenths");
}

#[test]
fn a_hit_dents_iron() {
    // y: covers hit > dented
    let mut game = flying();
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let mut iron = still_rock(k100_0_f64, k100_0_f64_2, RockSize::Large);
    iron.made_of = Material::Iron;
    iron.hits_left = 2;
    hit(&mut game, &iron);
    assert!(game.rocks.count() == 1, "still_there");
    assert!(list::at_number(&game.rocks, 1).hits_left == 1, "one_left");
    assert!(game.score == 0, "nothing_scored");
}

#[test]
fn a_last_hit_breaks() {
    // y: covers hit > broken
    let mut game = flying();
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    hit(&mut game, &still_rock(k100_0_f64, k100_0_f64_2, RockSize::Large));
    assert!(game.rocks.count() == 2, "two_pieces");
    assert!(game.score == 25, "scored");
}

#[test]
fn a_low_roll_makes_crystal() {
    // y: covers material_of > not_ferrous > crystal
    let k0_17_f64: f64 = 0.17;
    let k0_0_f64: f64 = 0.0;
    let made_of = material_of(k0_17_f64, k0_0_f64);
    assert!(made_of == Material::Crystal, "crystal");
}

#[test]
fn a_roll_of_018_makes_stone() {
    // y: covers material_of > not_ferrous > stone
    let k0_18_f64: f64 = 0.18;
    let k0_0_f64: f64 = 0.0;
    let made_of = material_of(k0_18_f64, k0_0_f64);
    assert!(made_of == Material::Stone, "stone");
}

#[test]
fn large_rock_is_worth_25() {
    // y: covers kind_of > sized.large
    let kind = kind_of(RockSize::Large);
    assert!(kind.worth == 25, "worth");
}

#[test]
fn medium_rock_is_worth_60() {
    // y: covers kind_of > sized.medium
    let kind = kind_of(RockSize::Medium);
    assert!(kind.worth == 60, "worth");
}

#[test]
fn small_rock_is_worth_120() {
    // y: covers kind_of > sized.small
    let kind = kind_of(RockSize::Small);
    assert!(kind.worth == 120, "worth");
}

#[test]
fn ten_thousand_earns_a_ship() {
    // y: covers award_ships > earned'eq
    let mut game = flying();
    game.score = 10000;
    award_ships(&mut game);
    assert!(game.spare == 3, "another");
    assert!(game.next_extra == 20000, "next_at_twenty");
}

#[test]
fn passing_ten_thousand_earns_a_ship() {
    // y: covers award_ships > earned'gt
    let mut game = flying();
    game.score = 10060;
    award_ships(&mut game);
    assert!(game.spare == 3, "another");
}

#[test]
fn below_ten_thousand_no_ship() {
    // y: covers award_ships > not_yet
    let mut game = flying();
    game.score = 9999;
    award_ships(&mut game);
    assert!(game.spare == 2, "none");
}

#[test]
fn a_rock_destroys_an_unguarded_ship() {
    // y: covers ram_rocks > exposed'2eq
    let mut game = flying();
    game.rocks = list![still_rock(640.0_f64, 400.0_f64, RockSize::Large)];
    ram_rocks(&mut game);
    assert!(!game.flying, "lost");
    assert!(game.coming_back, "coming_back");
    assert!(game.rocks.count() == 2, "broken");
    assert!(game.score == 25, "scored");
}

#[test]
fn a_ship_past_its_guard_is_exposed() {
    // y: covers ram_rocks > exposed'2lt
    let mut game = flying();
    let kneg1_0_f64: f64 = -1.0;
    game.ship.guarded = kneg1_0_f64;
    game.rocks = list![still_rock(640.0_f64, 400.0_f64, RockSize::Small)];
    ram_rocks(&mut game);
    assert!(!game.flying, "lost");
}

#[test]
fn no_rock_hurts_a_ship_not_in_the_field() {
    // y: covers ram_rocks > safe'1
    let mut game = flying();
    game.flying = false;
    game.rocks = list![still_rock(640.0_f64, 400.0_f64, RockSize::Large)];
    ram_rocks(&mut game);
    assert!(game.rocks.count() == 1, "whole");
}

#[test]
fn no_rock_hurts_a_guarded_ship() {
    // y: covers ram_rocks > safe'2
    let mut game = flying();
    let k1_0_f64: f64 = 1.0;
    game.ship.guarded = k1_0_f64;
    game.rocks = list![still_rock(640.0_f64, 400.0_f64, RockSize::Large)];
    ram_rocks(&mut game);
    assert!(game.flying, "still_flying");
    assert!(game.rocks.count() == 1, "whole");
}

#[test]
fn with_no_rock_nothing_crashes() {
    // y: covers crash > no_rock
    let mut game = flying();
    crash(&mut game);
    assert!(game.flying, "still_flying");
}

#[test]
fn a_rock_stays_whole_without_a_ship() {
    // y: covers crash > one > clear'1
    let mut game = flying();
    game.flying = false;
    game.rocks = list![still_rock(640.0_f64, 400.0_f64, RockSize::Large)];
    crash(&mut game);
    assert!(game.rocks.count() == 1, "whole");
}

#[test]
fn a_rock_away_from_the_ship_stays_whole() {
    // y: covers crash > one > clear'2
    let mut game = flying();
    game.rocks = list![still_rock(100.0_f64, 100.0_f64, RockSize::Large)];
    crash(&mut game);
    assert!(game.rocks.count() == 1, "whole");
    assert!(game.flying, "still_flying");
}

#[test]
fn a_rock_on_the_ship_destroys_it() {
    // y: covers crash > one > rammed
    let mut game = flying();
    game.rocks = list![still_rock(650.0_f64, 400.0_f64, RockSize::Small)];
    crash(&mut game);
    assert!(!game.flying, "lost");
    assert!(game.rocks.is_empty(), "destroyed");
}

#[test]
fn only_the_first_rock_destroys_the_ship() {
    // y: covers crash > one'many > clear'1
    let mut game = flying();
    game.rocks = list![still_rock(640.0_f64, 400.0_f64, RockSize::Small), still_rock(645.0_f64, 400.0_f64, RockSize::Small)];
    crash(&mut game);
    assert!(game.rocks.count() == 1, "one_left");
    assert!(!game.flying, "lost");
}

#[test]
fn rocks_away_from_the_ship_stay_whole() {
    // y: covers crash > one'many > clear'2
    let mut game = flying();
    game.rocks = list![still_rock(100.0_f64, 100.0_f64, RockSize::Large), still_rock(900.0_f64, 100.0_f64, RockSize::Large)];
    crash(&mut game);
    assert!(game.rocks.count() == 2, "whole");
}

#[test]
fn the_second_rock_destroys_the_ship() {
    // y: covers crash > one'many > rammed
    let mut game = flying();
    game.rocks = list![still_rock(100.0_f64, 100.0_f64, RockSize::Large), still_rock(640.0_f64, 410.0_f64, RockSize::Small)];
    crash(&mut game);
    assert!(!game.flying, "lost");
    assert!(game.rocks.count() == 1, "one_left");
}

#[test]
fn a_lost_ship_comes_back() {
    // y: covers lose_ship > spare_left
    let mut game = flying();
    lose_ship(&mut game);
    assert!(game.spare == 1, "one_spare");
    let value_v = game.coming_back && { let k2_0_f64: f64 = 2.0; game.back_in == k2_0_f64 };
    assert!(value_v, "coming_back");
    assert!(!game.over, "not_over");
}

#[test]
fn losing_the_last_ship_ends_the_game() {
    // y: covers lose_ship > last
    let mut game = flying();
    game.spare = 0;
    lose_ship(&mut game);
    assert!(game.over, "over");
}

#[test]
fn a_ship_in_the_field_stays() {
    // y: covers bring_back > in_the_field
    let mut game = flying();
    bring_back(&mut game);
    assert!(game.flying, "flying");
}

#[test]
fn a_ship_comes_back_on_time() {
    // y: covers bring_back > returning > due'eq
    let mut game = flying();
    game.flying = false;
    game.coming_back = true;
    let k0_016666666666666666_f64: f64 = 0.016666666666666666;
    game.back_in = k0_016666666666666666_f64;
    let k10_0_f64: f64 = 10.0;
    let k10_0_f64_2: f64 = 10.0;
    game.ship.at = Vector { x: k10_0_f64, y: k10_0_f64_2 };
    bring_back(&mut game);
    assert!(game.flying && !game.coming_back, "back");
    let k640_0_f64: f64 = 640.0;
    let k400_0_f64: f64 = 400.0;
    assert!(game.ship.at == Vector { x: k640_0_f64, y: k400_0_f64 }, "at_the_centre");
    let k3_0_f64: f64 = 3.0;
    assert!(game.ship.guarded == k3_0_f64, "guarded");
}

#[test]
fn a_late_ship_comes_back() {
    // y: covers bring_back > returning > due'lt
    let mut game = flying();
    game.flying = false;
    game.coming_back = true;
    let k0_01_f64: f64 = 0.01;
    game.back_in = k0_01_f64;
    bring_back(&mut game);
    assert!(game.flying, "back");
}

#[test]
fn a_ship_does_not_come_back_early() {
    // y: covers bring_back > returning > not_yet
    let mut game = flying();
    game.flying = false;
    game.coming_back = true;
    let k1_0_f64: f64 = 1.0;
    game.back_in = k1_0_f64;
    bring_back(&mut game);
    assert!(!game.flying, "not_back");
    let k1_0_f64_2: f64 = 1.0;
    assert!(game.back_in < k1_0_f64_2, "nearer");
}

#[test]
fn a_cleared_wave_brings_the_next() {
    // y: covers clear_wave > cleared
    let mut game = flying();
    clear_wave(&mut game);
    let value_v = game.wave_due && { let k2_5_f64: f64 = 2.5; game.wave_in == k2_5_f64 };
    assert!(value_v, "due");
}

#[test]
fn rock_left_no_wave_due() {
    // y: covers clear_wave > rock_left'1
    let mut game = flying();
    game.rocks = list![still_rock(100.0_f64, 100.0_f64, RockSize::Small)];
    clear_wave(&mut game);
    assert!(!game.wave_due, "none_due");
}

#[test]
fn a_wave_on_its_way_is_not_put_off() {
    // y: covers clear_wave > rock_left'2
    let mut game = flying();
    game.wave_due = true;
    let k1_0_f64: f64 = 1.0;
    game.wave_in = k1_0_f64;
    clear_wave(&mut game);
    let k1_0_f64_2: f64 = 1.0;
    assert!(game.wave_in == k1_0_f64_2, "as_it_was");
}

#[test]
fn no_wave_comes_while_none_is_due() {
    // y: covers start_wave_when_due > none_coming
    let mut game = flying();
    start_wave_when_due(&mut game);
    assert!(game.wave == 1, "same_wave");
}

#[test]
fn a_wave_does_not_come_early() {
    // y: covers start_wave_when_due > coming > not_yet
    let mut game = new_game(7);
    start_wave_when_due(&mut game);
    assert!(game.wave == 0, "no_wave");
    let k1_5_f64: f64 = 1.5;
    assert!(game.wave_in < k1_5_f64, "nearer");
}

#[test]
fn wave_one_comes_on_time() {
    // y: covers start_wave_when_due > coming > due'eq
    let mut game = new_game(7);
    let k0_016666666666666666_f64: f64 = 0.016666666666666666;
    game.wave_in = k0_016666666666666666_f64;
    start_wave_when_due(&mut game);
    assert!(game.wave == 1, "wave_one");
    assert!(game.rocks.count() == 4, "four_rocks");
    assert!(!game.wave_due, "not_due");
}

#[test]
fn a_late_wave_comes() {
    // y: covers start_wave_when_due > coming > due'lt
    let mut game = new_game(7);
    let k0_01_f64: f64 = 0.01;
    game.wave_in = k0_01_f64;
    start_wave_when_due(&mut game);
    assert!(game.wave == 1, "wave_one");
}

#[test]
fn each_wave_has_one_more_rock() {
    // y: covers rocks_in_wave
    let first = rocks_in_wave(1);
    assert!(first == 4, "four");
    assert!(rocks_in_wave(2) == 5, "five_next");
    assert!(rocks_in_wave(30) == 14, "fourteen_at_most");
}

#[test]
fn no_new_rocks() {
    // y: covers new_rocks > none
    let mut game = flying();
    let made = new_rocks(&mut game, 0);
    assert!(made.is_empty(), "none");
}

#[test]
fn one_new_rock() {
    // y: covers new_rocks > each
    let mut game = flying();
    let made = new_rocks(&mut game, 1);
    assert!(made.count() == 1 && made[0].size == RockSize::Large, "one_large");
    let k0_0_f64: f64 = 0.0;
    let value_v = made[0].at.x == k0_0_f64 || { let k0_0_f64_2: f64 = 0.0; made[0].at.y == k0_0_f64_2 };
    assert!(value_v, "at_an_edge");
}

#[test]
fn new_rocks_are_clear_of_the_ship() {
    // y: covers new_rocks > each'many
    let mut game = flying();
    let made = new_rocks(&mut game, 4);
    assert!(made.count() == 4, "four");
    let k240_0_f64: f64 = 240.0;
    assert!(distance(&made[3].at, &game.ship.at) >= k240_0_f64, "clear");
}

#[test]
fn a_spot_on_the_top_edge() {
    // y: covers edge_spot > top
    let mut game = flying();
    game.dice = Dice { state: 1 };
    let spot = edge_spot(&mut game);
    let k0_0_f64: f64 = 0.0;
    assert!(spot.y == k0_0_f64, "top");
}

#[test]
fn a_half_puts_the_spot_on_the_left() {
    // y: covers edge_spot > left'eq
    let mut game = flying();
    game.dice = Dice { state: 112685717 };
    let spot = edge_spot(&mut game);
    let k0_0_f64: f64 = 0.0;
    assert!(spot.x == k0_0_f64, "left");
}

#[test]
fn a_spot_on_the_left_edge() {
    // y: covers edge_spot > left'gt
    let mut game = flying();
    game.dice = Dice { state: 7 };
    let spot = edge_spot(&mut game);
    let k0_0_f64: f64 = 0.0;
    assert!(spot.x == k0_0_f64, "left");
}

#[test]
fn a_spot_near_the_ship_moves_across() {
    // y: covers clear_of > too_close
    let k100_0_f64: f64 = 100.0;
    let k0_0_f64: f64 = 0.0;
    let k100_0_f64_2: f64 = 100.0;
    let k100_0_f64_3: f64 = 100.0;
    let placed = clear_of(&Vector { x: k100_0_f64, y: k0_0_f64 }, &Vector { x: k100_0_f64_2, y: k100_0_f64_3 });
    let k740_0_f64: f64 = 740.0;
    let k0_0_f64_2: f64 = 0.0;
    assert!(placed == Vector { x: k740_0_f64, y: k0_0_f64_2 }, "across");
}

#[test]
fn a_spot_far_from_the_ship_stays() {
    // y: covers clear_of > far_enough
    let k0_0_f64: f64 = 0.0;
    let k0_0_f64_2: f64 = 0.0;
    let k640_0_f64: f64 = 640.0;
    let k400_0_f64: f64 = 400.0;
    let placed = clear_of(&Vector { x: k0_0_f64, y: k0_0_f64_2 }, &Vector { x: k640_0_f64, y: k400_0_f64 });
    let k0_0_f64_3: f64 = 0.0;
    let k0_0_f64_4: f64 = 0.0;
    assert!(placed == Vector { x: k0_0_f64_3, y: k0_0_f64_4 }, "stays");
}

#[test]
fn a_direction_up() {
    // y: covers random_direction > upward
    let mut game = flying();
    game.dice = Dice { state: 1 };
    let direction = random_direction(&mut game);
    let k0_0_f64: f64 = 0.0;
    assert!(direction.y < k0_0_f64, "up");
    let k0_999999_f64: f64 = 0.999999;
    let value_v = length(&direction) > k0_999999_f64 && { let k1_000001_f64: f64 = 1.000001; length(&direction) < k1_000001_f64 };
    assert!(value_v, "of_length_one");
}

#[test]
fn a_half_points_down() {
    // y: covers random_direction > downward'eq
    let mut game = flying();
    game.dice = Dice { state: 112685717 };
    let direction = random_direction(&mut game);
    let k0_0_f64: f64 = 0.0;
    assert!(direction.y >= k0_0_f64, "down");
}

#[test]
fn a_direction_down() {
    // y: covers random_direction > downward'gt
    let mut game = flying();
    game.dice = Dice { state: 7 };
    let direction = random_direction(&mut game);
    let k0_0_f64: f64 = 0.0;
    assert!(direction.y > k0_0_f64, "down");
}

#[test]
fn the_dice_roll_the_same() {
    // y: covers rolled
    let mut game = flying();
    game.dice = Dice { state: 1 };
    let value = rolled(&mut game);
    assert!(game.dice == Dice { state: 48271 }, "moved_on");
    let k0_0000224_f64: f64 = 0.0000224;
    let value_v = value > k0_0000224_f64 && { let k0_0000225_f64: f64 = 0.0000225; value < k0_0000225_f64 };
    assert!(value_v, "from_zero_to_one");
}

#[test]
fn a_point_wraps() {
    // y: covers wrapped
    let kneg10_0_f64: f64 = -10.0;
    let k810_0_f64: f64 = 810.0;
    let inside = wrapped(&Vector { x: kneg10_0_f64, y: k810_0_f64 });
    let k1270_0_f64: f64 = 1270.0;
    let k10_0_f64: f64 = 10.0;
    assert!(inside == Vector { x: k1270_0_f64, y: k10_0_f64 }, "both_ways");
}

#[test]
fn before_the_start_wraps() {
    // y: covers wrapped_across > beyond.before
    let kneg1_0_f64: f64 = -1.0;
    let k1280_0_f64: f64 = 1280.0;
    let inside = wrapped_across(kneg1_0_f64, k1280_0_f64);
    let k1279_0_f64: f64 = 1279.0;
    assert!(inside == k1279_0_f64, "at_the_end");
}

#[test]
fn past_the_end_wraps() {
    // y: covers wrapped_across > beyond.after
    let k1280_0_f64: f64 = 1280.0;
    let k1280_0_f64_2: f64 = 1280.0;
    let inside = wrapped_across(k1280_0_f64, k1280_0_f64_2);
    let k0_0_f64: f64 = 0.0;
    assert!(inside == k0_0_f64, "at_the_start");
}

#[test]
fn on_the_side_stays() {
    // y: covers wrapped_across > beyond.within
    let k10_0_f64: f64 = 10.0;
    let k1280_0_f64: f64 = 1280.0;
    let inside = wrapped_across(k10_0_f64, k1280_0_f64);
    let k10_0_f64_2: f64 = 10.0;
    assert!(inside == k10_0_f64_2, "stays");
}

#[test]
fn vectors_add() {
    // y: covers plus
    let k1_0_f64: f64 = 1.0;
    let k2_0_f64: f64 = 2.0;
    let k3_0_f64: f64 = 3.0;
    let k4_0_f64: f64 = 4.0;
    let sum = plus(&Vector { x: k1_0_f64, y: k2_0_f64 }, &Vector { x: k3_0_f64, y: k4_0_f64 });
    let k4_0_f64_2: f64 = 4.0;
    let k6_0_f64: f64 = 6.0;
    assert!(sum == Vector { x: k4_0_f64_2, y: k6_0_f64 }, "added");
}

#[test]
fn a_vector_scales() {
    // y: covers scaled
    let k1_0_f64: f64 = 1.0;
    let kneg2_0_f64: f64 = -2.0;
    let k3_0_f64: f64 = 3.0;
    let product = scaled(&Vector { x: k1_0_f64, y: kneg2_0_f64 }, k3_0_f64);
    let k3_0_f64_2: f64 = 3.0;
    let kneg6_0_f64: f64 = -6.0;
    assert!(product == Vector { x: k3_0_f64_2, y: kneg6_0_f64 }, "three_times");
}

#[test]
fn a_vector_has_a_length() {
    // y: covers length
    let k3_0_f64: f64 = 3.0;
    let k4_0_f64: f64 = 4.0;
    let size = length(&Vector { x: k3_0_f64, y: k4_0_f64 });
    let k5_0_f64: f64 = 5.0;
    assert!(size == k5_0_f64, "five");
}

#[test]
fn a_unit_vector() {
    // y: covers unit
    let k0_0_f64: f64 = 0.0;
    let k5_0_f64: f64 = 5.0;
    let one = unit(&Vector { x: k0_0_f64, y: k5_0_f64 });
    let k0_0_f64_2: f64 = 0.0;
    let k1_0_f64: f64 = 1.0;
    assert!(one == Vector { x: k0_0_f64_2, y: k1_0_f64 }, "down");
}

#[test]
fn the_distance_is_straight() {
    // y: covers distance
    let k1_0_f64: f64 = 1.0;
    let k1_0_f64_2: f64 = 1.0;
    let k4_0_f64: f64 = 4.0;
    let k5_0_f64: f64 = 5.0;
    let apart = distance(&Vector { x: k1_0_f64, y: k1_0_f64_2 }, &Vector { x: k4_0_f64, y: k5_0_f64 });
    let k5_0_f64_2: f64 = 5.0;
    assert!(apart == k5_0_f64_2, "five");
}

#[test]
fn space_is_go() {
    // y: covers pressed_go
    let go = pressed_go(&list![Key::Left, Key::Space]);
    assert!(go, "space");
    assert!(!pressed_go(&list![Key::Left]), "not_left");
}

#[test]
fn a_game_is_drawn() {
    // y: covers draw_game
    let mut game = flying();
    game.rocks = list![still_rock(100.0_f64, 100.0_f64, RockSize::Large)];
    game.shots = list![still_shot(300.0_f64, 300.0_f64, 0.5_f64)];
    let mut window = Window::fake(&[]);
    draw_game(&game, &mut window);
    assert!(window.circles() == 3, "rock_and_shot");
    assert!(window.lines() == 3, "ship");
    assert!(window.written().iter().any(|line| line == "Score 0   Wave 1   Ships 2"), "standing");
    assert!(window.fills() == 1, "blink_ready");
}

#[test]
fn the_blink_bar_shows_when_ready() {
    // y: covers draw_blink_bar > ready
    let mut window = Window::fake(&[]);
    draw_blink_bar(&flying(), &mut window);
    assert!(window.fills() == 1, "a_bar");
}

#[test]
fn no_blink_bar_without_a_ship() {
    // y: covers draw_blink_bar > charging'1
    let mut game = flying();
    game.flying = false;
    let mut window = Window::fake(&[]);
    draw_blink_bar(&game, &mut window);
    assert!(window.fills() == 0, "no_bar");
}

#[test]
fn no_blink_bar_while_recharging() {
    // y: covers draw_blink_bar > charging'2
    let mut game = flying();
    game.blink_steps = 60;
    let mut window = Window::fake(&[]);
    draw_blink_bar(&game, &mut window);
    assert!(window.fills() == 0, "no_bar");
}

#[test]
fn no_rock_is_drawn() {
    // y: covers draw_rocks > no_rock
    let mut window = Window::fake(&[]);
    draw_rocks(&List::new(), &mut window);
    assert!(window.circles() == 0, "none");
}

#[test]
fn a_rock_is_drawn() {
    // y: covers draw_rocks > one
    let mut window = Window::fake(&[]);
    draw_rocks(&list![still_rock(100.0_f64, 100.0_f64, RockSize::Small)], &mut window);
    assert!(window.circles() == 2, "two_discs");
}

#[test]
fn every_rock_is_drawn() {
    // y: covers draw_rocks > one'many
    let mut window = Window::fake(&[]);
    draw_rocks(&list![still_rock(100.0_f64, 100.0_f64, RockSize::Small), still_rock(200.0_f64, 100.0_f64, RockSize::Large)], &mut window);
    assert!(window.circles() == 4, "four_discs");
}

#[test]
fn no_shot_is_drawn() {
    // y: covers draw_shots > no_shots
    let mut window = Window::fake(&[]);
    draw_shots(&List::new(), &mut window);
    assert!(window.circles() == 0, "none");
}

#[test]
fn a_shot_is_drawn() {
    // y: covers draw_shots > one
    let mut window = Window::fake(&[]);
    draw_shots(&list![still_shot(10.0_f64, 10.0_f64, 0.5_f64)], &mut window);
    assert!(window.circles() == 1, "one_dot");
}

#[test]
fn every_shot_is_drawn() {
    // y: covers draw_shots > one'many
    let mut window = Window::fake(&[]);
    draw_shots(&list![still_shot(10.0_f64, 10.0_f64, 0.5_f64), still_shot(20.0_f64, 10.0_f64, 0.5_f64)], &mut window);
    assert!(window.circles() == 2, "two_dots");
}

#[test]
fn a_ship_in_the_field_is_drawn() {
    // y: covers draw_ship_if_shown > aboard
    let mut window = Window::fake(&[]);
    draw_ship_if_shown(&flying(), &mut window);
    assert!(window.lines() == 3, "three_edges");
}

#[test]
fn a_ship_coming_back_is_not_drawn() {
    // y: covers draw_ship_if_shown > unseen'1
    let mut game = flying();
    game.flying = false;
    let mut window = Window::fake(&[]);
    draw_ship_if_shown(&game, &mut window);
    assert!(window.lines() == 0, "not_drawn");
}

#[test]
fn a_blinked_out_ship_is_not_drawn() {
    // y: covers draw_ship_if_shown > unseen'2
    let mut game = flying();
    let k0_125_f64: f64 = 0.125;
    game.ship.guarded = k0_125_f64;
    let mut window = Window::fake(&[]);
    draw_ship_if_shown(&game, &mut window);
    assert!(window.lines() == 0, "not_drawn");
}

#[test]
fn a_rock_has_a_core() {
    // y: covers draw_rock > not_blue > grey
    let mut window = Window::fake(&[]);
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    draw_rock(&still_rock(k100_0_f64, k100_0_f64_2, RockSize::Medium), &mut window);
    assert!(window.circles() == 2, "two_discs");
    assert!(window.drawn_in(palette::ROCK) == 1 && window.drawn_in(palette::ROCK_CORE) == 1, "grey");
}

#[test]
fn an_iron_rock_is_rust() {
    // y: covers draw_rock > not_blue > rust
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let mut iron = still_rock(k100_0_f64, k100_0_f64_2, RockSize::Medium);
    iron.made_of = Material::Iron;
    iron.hits_left = 2;
    let mut window = Window::fake(&[]);
    draw_rock(&iron, &mut window);
    assert!(window.drawn_in(palette::IRON) == 1 && window.drawn_in(palette::IRON_CORE) == 1, "rust");
    assert!(window.lines() == 0, "no_crack");
}

#[test]
fn a_whole_iron_rock_has_no_crack() {
    // y: covers draw_crack > whole
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let mut iron = still_rock(k100_0_f64, k100_0_f64_2, RockSize::Medium);
    iron.made_of = Material::Iron;
    iron.hits_left = 2;
    let mut window = Window::fake(&[]);
    draw_crack(&iron, 100, 100, 30, &mut window);
    assert!(window.lines() == 0, "no_crack");
}

#[test]
fn a_hit_iron_rock_is_cracked() {
    // y: covers draw_crack > cracked
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let mut iron = still_rock(k100_0_f64, k100_0_f64_2, RockSize::Medium);
    iron.made_of = Material::Iron;
    iron.hits_left = 1;
    let mut window = Window::fake(&[]);
    draw_crack(&iron, 100, 100, 30, &mut window);
    assert!(window.lines() == 1, "crack");
}

#[test]
fn a_crystal_rock_is_blue() {
    // y: covers draw_rock > blue
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let mut crystal = still_rock(k100_0_f64, k100_0_f64_2, RockSize::Medium);
    crystal.made_of = Material::Crystal;
    let mut window = Window::fake(&[]);
    draw_rock(&crystal, &mut window);
    assert!(window.drawn_in(palette::CRYSTAL) == 1 && window.drawn_in(palette::CRYSTAL_CORE) == 1, "blue");
    assert!(window.drawn_in(palette::ROCK) == 0, "not_grey");
}

#[test]
fn a_ship_is_a_triangle() {
    // y: covers draw_ship
    let mut window = Window::fake(&[]);
    draw_ship(&new_ship(), &mut window);
    assert!(window.lines() == 3, "three_edges");
}

#[test]
fn an_edge_is_a_line() {
    // y: covers edge
    let mut window = Window::fake(&[]);
    let k0_0_f64: f64 = 0.0;
    let k0_0_f64_2: f64 = 0.0;
    let k10_0_f64: f64 = 10.0;
    let k10_0_f64_2: f64 = 10.0;
    edge(&Vector { x: k0_0_f64, y: k0_0_f64_2 }, &Vector { x: k10_0_f64, y: k10_0_f64_2 }, &mut window);
    assert!(window.lines() == 1, "one_line");
}

#[test]
fn a_guarded_ship_blinks() {
    // y: covers shown_now > guarded
    let mut seen = new_ship();
    let mut hidden = new_ship();
    let k0_25_f64: f64 = 0.25;
    seen.guarded = k0_25_f64;
    let k0_125_f64: f64 = 0.125;
    hidden.guarded = k0_125_f64;
    let drawn = shown_now(&seen);
    assert!(drawn && !shown_now(&hidden), "blinking");
}

#[test]
fn a_ship_just_unguarded_is_drawn() {
    // y: covers shown_now > unguarded'eq
    let mut ship = new_ship();
    let k0_0_f64: f64 = 0.0;
    ship.guarded = k0_0_f64;
    let drawn = shown_now(&ship);
    assert!(drawn, "shown");
}

#[test]
fn a_ship_past_its_guard_is_drawn() {
    // y: covers shown_now > unguarded'lt
    let mut ship = new_ship();
    let kneg1_0_f64: f64 = -1.0;
    ship.guarded = kneg1_0_f64;
    let drawn = shown_now(&ship);
    assert!(drawn, "shown");
}

#[test]
fn the_title_screen() {
    // y: covers draw_title
    let mut window = Window::fake(&[]);
    draw_title(&list![kept(1, 500)], &mut window);
    assert!(window.written().iter().any(|line| line == "SHATTERBELT"), "named");
    assert!(window.written().iter().any(|line| line == "Press Space or Enter to launch."), "how_to_launch");
    assert!(window.written().iter().any(|line| line == "1.  500   wave 1"), "best");
}

#[test]
fn the_standing_screen() {
    // y: covers draw_standing
    let mut window = Window::fake(&[]);
    draw_standing(&Summary { score: 500, wave: 2 }, &list![kept(1, 500)], Some(1), &YString::new(""), &mut window);
    assert!(window.written().iter().any(|line| line == "GAME OVER"), "over");
    assert!(window.written().iter().any(|line| line == "Score 500, in wave 2. Press Space or Enter."), "how");
    assert!(window.written().iter().any(|line| line == "1.  500   wave 1"), "best");
}

#[test]
fn no_best_is_drawn() {
    // y: covers draw_best > none_kept
    let mut window = Window::fake(&[]);
    draw_best(&List::new(), None, 300, &mut window);
    assert!(window.written().is_empty(), "nothing");
}

#[test]
fn one_best_is_drawn() {
    // y: covers draw_best > one
    let mut window = Window::fake(&[]);
    draw_best(&list![kept(1, 700)], None, 300, &mut window);
    assert!(window.written() == ["1.  700   wave 1"], "line");
}

#[test]
fn every_best_is_drawn() {
    // y: covers draw_best > one'many
    let mut window = Window::fake(&[]);
    draw_best(&list![kept(1, 700), kept(2, 600)], None, 300, &mut window);
    assert!(window.written() == ["1.  700   wave 1", "2.  600   wave 1"], "lines");
}

#[test]
fn the_place_won_stands_out() {
    // y: covers shade_of > won
    let shade = shade_of(&kept(2, 600), Some(2));
    assert!(shade == palette::MARKED, "marked");
}

#[test]
fn other_places_are_plain() {
    // y: covers shade_of > others
    let shade = shade_of(&kept(2, 600), Some(3));
    assert!(shade == palette::TEXT, "plain");
}

#[test]
fn a_launch_makes_a_pilot() {
    // y: covers launch
    let mut onlooker = Acting::given("player.onlooker");
    let mut random = Random::seeded(7);
    let started = launch(&mut onlooker, &mut random);
    assert!(started.game.wave == 0 && started.game.spare == 2, "a_new_game");
    assert!(started.game.seed > 0, "seeded");
    assert!(started.pilot == Acting::given("player.pilot"), "a_pilot");
}

#[test]
fn a_game_already_over_ends() {
    // y: covers fly > over_already
    let mut game = flying();
    game.over = true;
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = Cockpit { window: Window::fake(&[&[]]), clock: Clock::fake(Duration::from_millis(17)), forever: Forever::fake() };
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit)).expect("when");
    assert!(ended == Summary { score: 0, wave: 1 }, "wave_one");
    assert!(cockpit.window.frames_shown() == 0, "not_drawn");
}

#[test]
fn a_window_closed_at_once_ends_the_game() {
    // y: covers fly > going > closed
    let mut game = flying();
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = Cockpit { window: Window::fake(&[]), clock: Clock::fake(Duration::from_millis(17)), forever: Forever::fake() };
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(ended == Err(FlightEnd::WindowClosed), "closed");
}

#[test]
fn a_window_closed_later_ends_the_game() {
    // y: covers fly > going'many > closed
    let mut game = flying();
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = Cockpit { window: Window::fake(&[&[]]), clock: Clock::fake(Duration::from_millis(17)), forever: Forever::fake() };
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(ended == Err(FlightEnd::WindowClosed), "closed");
    assert!(cockpit.window.frames_shown() == 1, "one_frame");
}

#[test]
fn the_last_ship_lost_at_once() {
    // y: covers fly > going > open
    let mut game = flying();
    game.spare = 0;
    game.rocks = list![still_rock(640.0_f64, 400.0_f64, RockSize::Large)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = Cockpit { window: Window::fake(&[&[], &[]]), clock: Clock::fake(Duration::from_millis(17)), forever: Forever::fake() };
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit)).expect("when");
    assert!(ended == Summary { score: 25, wave: 1 }, "scored");
    assert!(cockpit.window.frames_shown() == 1, "one_frame");
}

#[test]
fn the_last_ship_lost_later() {
    // y: covers fly > going'many > open
    let mut game = flying();
    game.spare = 0;
    let k0_02_f64: f64 = 0.02;
    game.ship.guarded = k0_02_f64;
    game.rocks = list![still_rock(640.0_f64, 400.0_f64, RockSize::Large)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = Cockpit { window: Window::fake(&[&[], &[], &[]]), clock: Clock::fake(Duration::from_millis(17)), forever: Forever::fake() };
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit)).expect("when");
    assert!(ended == Summary { score: 25, wave: 1 }, "scored");
    assert!(cockpit.window.frames_shown() == 2, "two_frames");
}

#[test]
fn a_step_time_makes_a_step() {
    // y: covers catch_up > due'2eq
    let mut game = new_game(7);
    let mut clock = Clock::fake(Duration::from_micros(16667));
    let stepped = catch_up(&mut game, &nothing_held(), clock.now(), clock.now());
    let k1_5_f64: f64 = 1.5;
    assert!(game.wave_in == k1_5_f64 - handling::STEP, "one_step");
}

#[test]
fn a_little_more_makes_a_step() {
    // y: covers catch_up > due'2gt
    let mut game = new_game(7);
    let mut clock = Clock::fake(Duration::from_millis(20));
    let stepped = catch_up(&mut game, &nothing_held(), clock.now(), clock.now());
    let k1_5_f64: f64 = 1.5;
    assert!(game.wave_in == k1_5_f64 - handling::STEP, "one_step");
}

#[test]
fn two_step_times_make_two_steps() {
    // y: covers catch_up > due'many'2eq
    let mut game = new_game(7);
    let mut clock = Clock::fake(Duration::from_micros(33334));
    let stepped = catch_up(&mut game, &nothing_held(), clock.now(), clock.now());
    let k1_5_f64: f64 = 1.5;
    assert!(game.wave_in == k1_5_f64 - handling::STEP - handling::STEP, "two_steps");
}

#[test]
fn a_slow_frame_makes_more_steps() {
    // y: covers catch_up > due'many'2gt
    let mut game = new_game(7);
    let mut clock = Clock::fake(Duration::from_millis(40));
    let stepped = catch_up(&mut game, &nothing_held(), clock.now(), clock.now());
    let k1_5_f64: f64 = 1.5;
    assert!(game.wave_in == k1_5_f64 - handling::STEP - handling::STEP, "two_steps");
}

#[test]
fn a_game_over_makes_no_step() {
    // y: covers catch_up > not_due'1
    let mut game = flying();
    game.over = true;
    game.wave_due = true;
    let mut clock = Clock::fake(Duration::from_millis(40));
    let stepped = catch_up(&mut game, &nothing_held(), clock.now(), clock.now());
    let k1_5_f64: f64 = 1.5;
    assert!(game.wave_in == k1_5_f64, "no_step");
}

#[test]
fn too_soon_makes_no_step() {
    // y: covers catch_up > not_due'2
    let mut game = new_game(7);
    let mut clock = Clock::fake(Duration::from_millis(10));
    let stepped = catch_up(&mut game, &nothing_held(), clock.now(), clock.now());
    let k1_5_f64: f64 = 1.5;
    assert!(game.wave_in == k1_5_f64, "no_step");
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

#[test]
fn no_pod_to_collect() {
    // y: covers collect_pods > no_pod
    let mut game = flying();
    collect_pods(&mut game);
    assert!(game.pods.is_empty(), "none");
}

#[test]
fn no_ship_collects_no_pod() {
    // y: covers collect_pods > one > missed'1
    let mut game = flying();
    game.flying = false;
    game.pods = list![still_pod(640.0_f64, 400.0_f64, PodKind::Shield, 100)];
    collect_pods(&mut game);
    assert!(game.pods.count() == 1, "left");
    assert!(!game.shielded, "no_shield");
}

#[test]
fn a_pod_away_stays() {
    // y: covers collect_pods > one > missed'2
    let mut game = flying();
    game.pods = list![still_pod(100.0_f64, 100.0_f64, PodKind::Shield, 100)];
    collect_pods(&mut game);
    assert!(game.pods.count() == 1, "left");
}

#[test]
fn a_touched_pod_is_collected() {
    // y: covers collect_pods > one > touched
    let mut game = flying();
    game.pods = list![still_pod(660.0_f64, 400.0_f64, PodKind::Shield, 100)];
    collect_pods(&mut game);
    assert!(game.pods.is_empty(), "gone");
    assert!(game.shielded, "shield");
}

#[test]
fn only_the_touched_pod_is_collected() {
    // y: covers collect_pods > one'many > touched
    let mut game = flying();
    game.pods = list![still_pod(100.0_f64, 100.0_f64, PodKind::Spread, 100), still_pod(640.0_f64, 400.0_f64, PodKind::Rapid, 100)];
    collect_pods(&mut game);
    assert!(game.pods.count() == 1 && list::at_number(&game.pods, 1).holds == PodKind::Spread, "one_left");
    assert!(game.gun == Gun::Rapid, "rapid");
}

#[test]
fn pods_away_stay() {
    // y: covers collect_pods > one'many > missed'2
    let mut game = flying();
    game.pods = list![still_pod(100.0_f64, 100.0_f64, PodKind::Spread, 100), still_pod(1100.0_f64, 100.0_f64, PodKind::Rapid, 100)];
    collect_pods(&mut game);
    assert!(game.pods.count() == 2, "both");
}

#[test]
fn no_ship_collects_no_pods() {
    // y: covers collect_pods > one'many > missed'1
    let mut game = flying();
    game.flying = false;
    game.pods = list![still_pod(640.0_f64, 400.0_f64, PodKind::Spread, 100), still_pod(640.0_f64, 400.0_f64, PodKind::Rapid, 100)];
    collect_pods(&mut game);
    assert!(game.pods.count() == 2, "both");
}

#[test]
fn no_pod_is_drawn() {
    // y: covers draw_pods > no_pod
    let mut window = Window::fake(&[]);
    draw_pods(&List::new(), &mut window);
    assert!(window.circles() == 0, "nothing");
}

#[test]
fn a_pod_is_drawn() {
    // y: covers draw_pods > one
    let mut window = Window::fake(&[]);
    draw_pods(&list![still_pod(100.0_f64, 100.0_f64, PodKind::Rapid, 100)], &mut window);
    assert!(window.drawn_in(palette::RAPID) == 1, "rapid");
}

#[test]
fn pods_are_drawn() {
    // y: covers draw_pods > one'many
    let mut window = Window::fake(&[]);
    draw_pods(&list![still_pod(100.0_f64, 100.0_f64, PodKind::Rapid, 100), still_pod(200.0_f64, 100.0_f64, PodKind::Shield, 100)], &mut window);
    assert!(window.circles() == 2, "two");
}

#[test]
fn no_shield_no_line() {
    // y: covers draw_shield > bare
    let mut window = Window::fake(&[]);
    draw_shield(&flying(), &mut window);
    assert!(window.lines() == 0, "nothing");
}

#[test]
fn a_shield_is_drawn() {
    // y: covers draw_shield > ringed
    let mut game = flying();
    game.shielded = true;
    let mut window = Window::fake(&[]);
    draw_shield(&game, &mut window);
    assert!(window.drawn_in(palette::SHIELD) == 1, "line");
}

#[test]
fn crystal_drops_a_pod() {
    // y: covers drop_pod > crystal > dropped
    let mut game = flying();
    let k300_0_f64: f64 = 300.0;
    let k200_0_f64: f64 = 200.0;
    drop_pod(&mut game, &still_crystal(k300_0_f64, k200_0_f64));
    assert!(game.pods.count() == 1, "one");
    let k300_0_f64_2: f64 = 300.0;
    let k200_0_f64_2: f64 = 200.0;
    assert!(list::at_number(&game.pods, 1).at == Vector { x: k300_0_f64_2, y: k200_0_f64_2 }, "where_it_was");
    assert!(list::at_number(&game.pods, 1).steps_left == 540, "lasting");
    let k24_999_f64: f64 = 24.999;
    let value_v = length(&list::at_number(&game.pods, 1).velocity) > k24_999_f64 && { let k25_001_f64: f64 = 25.001; length(&list::at_number(&game.pods, 1).velocity) < k25_001_f64 };
    assert!(value_v, "drifting");
}

#[test]
fn crystal_keeps_its_pod() {
    // y: covers drop_pod > crystal > kept
    let mut game = flying();
    game.dice = Dice { state: 22246 };
    let k300_0_f64: f64 = 300.0;
    let k200_0_f64: f64 = 200.0;
    drop_pod(&mut game, &still_crystal(k300_0_f64, k200_0_f64));
    assert!(game.pods.is_empty(), "none");
}

#[test]
fn stone_drops_nothing() {
    // y: covers drop_pod > not_crystal
    let mut game = flying();
    let k300_0_f64: f64 = 300.0;
    let k200_0_f64: f64 = 200.0;
    drop_pod(&mut game, &still_rock(k300_0_f64, k200_0_f64, RockSize::Small));
    assert!(game.pods.is_empty(), "none");
    assert!(game.dice.state == 7, "unrolled");
}

#[test]
fn an_unguarded_ship_is_exposed() {
    // y: covers exposed
    let open = exposed(&flying());
    assert!(open, "exposed");
}

#[test]
fn a_bare_ship_is_lost() {
    // y: covers hurt > bare
    let mut game = flying();
    hurt(&mut game);
    assert!(!game.flying, "lost");
}

#[test]
fn a_shield_takes_the_hit() {
    // y: covers hurt > shielded
    let mut game = flying();
    game.shielded = true;
    hurt(&mut game);
    assert!(game.flying, "stays");
    assert!(!game.shielded, "spent");
    let k1_0_f64: f64 = 1.0;
    assert!(game.ship.guarded == k1_0_f64, "guarded");
}

#[test]
fn rapid_fire_has_eight() {
    // y: covers most_in_flight > rapid
    let most = most_in_flight(Gun::Rapid);
    assert!(most == 8, "eight");
}

#[test]
fn spread_shot_has_nine() {
    // y: covers most_in_flight > not_rapid > spread
    let most = most_in_flight(Gun::Spread);
    assert!(most == 9, "nine");
}

#[test]
fn a_plain_gun_has_five() {
    // y: covers most_in_flight > not_rapid > plain
    let most = most_in_flight(Gun::Plain);
    assert!(most == 5, "five");
}

#[test]
fn a_rapid_pod_is_red() {
    // y: covers pod_colour > rapid
    let colour = pod_colour(PodKind::Rapid);
    assert!(colour == palette::RAPID, "red");
}

#[test]
fn a_spread_pod_is_green() {
    // y: covers pod_colour > not_rapid > spread
    let colour = pod_colour(PodKind::Spread);
    assert!(colour == palette::SPREAD, "green");
}

#[test]
fn a_shield_pod_is_blue() {
    // y: covers pod_colour > not_rapid > shield
    let colour = pod_colour(PodKind::Shield);
    assert!(colour == palette::SHIELD, "blue");
}

#[test]
fn a_low_roll_gives_rapid_fire() {
    // y: covers pod_kind_of > first
    let k0_2_f64: f64 = 0.2;
    let holds = pod_kind_of(k0_2_f64);
    assert!(holds == PodKind::Rapid, "rapid");
}

#[test]
fn a_third_gives_spread_shot() {
    // y: covers pod_kind_of > not_first'eq > second
    let k0_3333333333333333_f64: f64 = 0.3333333333333333;
    let holds = pod_kind_of(k0_3333333333333333_f64);
    assert!(holds == PodKind::Spread, "spread");
}

#[test]
fn a_middle_roll_gives_spread_shot() {
    // y: covers pod_kind_of > not_first'gt > second
    let k0_5_f64: f64 = 0.5;
    let holds = pod_kind_of(k0_5_f64);
    assert!(holds == PodKind::Spread, "spread");
}

#[test]
fn two_thirds_gives_a_shield() {
    // y: covers pod_kind_of > not_first'gt > third'eq
    let k0_6666666666666666_f64: f64 = 0.6666666666666666;
    let holds = pod_kind_of(k0_6666666666666666_f64);
    assert!(holds == PodKind::Shield, "shield");
}

#[test]
fn a_high_roll_gives_a_shield() {
    // y: covers pod_kind_of > not_first'gt > third'gt
    let k0_9_f64: f64 = 0.9;
    let holds = pod_kind_of(k0_9_f64);
    assert!(holds == PodKind::Shield, "shield");
}

#[test]
fn no_pod_moves() {
    // y: covers pods_on > no_pod
    let lasting = pods_on(&List::new());
    assert!(lasting.is_empty(), "none");
}

#[test]
fn a_pod_drifts() {
    // y: covers pods_on > one > drifting
    let lasting = pods_on(&list![Pod { at: Vector { x: 100.0_f64, y: 100.0_f64 }, velocity: Vector { x: 60.0_f64, y: 0.0_f64 }, holds: PodKind::Rapid, steps_left: 540 }]);
    let k101_0_f64: f64 = 101.0;
    let k100_0_f64: f64 = 100.0;
    assert!(list::at_number(&lasting, 1).at == Vector { x: k101_0_f64, y: k100_0_f64 }, "moved");
    assert!(list::at_number(&lasting, 1).steps_left == 539, "older");
}

#[test]
fn a_pod_runs_out() {
    // y: covers pods_on > one > gone
    let lasting = pods_on(&list![still_pod(100.0_f64, 100.0_f64, PodKind::Rapid, 1)]);
    assert!(lasting.is_empty(), "gone");
}

#[test]
fn pods_run_out_one_by_one() {
    // y: covers pods_on > one'many > gone
    let lasting = pods_on(&list![still_pod(100.0_f64, 100.0_f64, PodKind::Rapid, 5), still_pod(200.0_f64, 100.0_f64, PodKind::Shield, 1)]);
    assert!(lasting.count() == 1 && list::at_number(&lasting, 1).holds == PodKind::Rapid, "one_left");
}

#[test]
fn pods_drift() {
    // y: covers pods_on > one'many > drifting
    let lasting = pods_on(&list![still_pod(100.0_f64, 100.0_f64, PodKind::Rapid, 5), still_pod(200.0_f64, 100.0_f64, PodKind::Shield, 5)]);
    assert!(lasting.count() == 2, "both");
}

#[test]
fn rapid_fire_waits_less() {
    // y: covers reload_time > holding > rapid
    let wait = reload_time(true, Gun::Rapid);
    let k0_075_f64: f64 = 0.075;
    assert!(wait == k0_075_f64, "rapid");
}

#[test]
fn a_shield_pod_gives_a_shield() {
    // y: covers take > shield
    let mut game = flying();
    take(&mut game, PodKind::Shield);
    assert!(game.shielded, "shield");
    assert!(game.gun == Gun::Plain, "plain");
}

#[test]
fn a_rapid_pod_gives_rapid_fire() {
    // y: covers take > power > rapid
    let mut game = flying();
    take(&mut game, PodKind::Rapid);
    assert!(game.gun == Gun::Rapid, "rapid");
    assert!(game.power_steps == 600, "ten_seconds");
}

#[test]
fn a_spread_pod_replaces_rapid_fire() {
    // y: covers take > power > spread
    let mut game = flying();
    game.gun = Gun::Rapid;
    game.power_steps = 20;
    take(&mut game, PodKind::Spread);
    assert!(game.gun == Gun::Spread, "spread");
    assert!(game.power_steps == 600, "ten_seconds");
}

#[test]
fn a_quarter_turn_clockwise() {
    // y: covers turned_by
    let k0_0_f64: f64 = 0.0;
    let k1_0_f64: f64 = 1.0;
    let turned = turned_by(&new_ship(), k0_0_f64, k1_0_f64);
    let k1_0_f64_2: f64 = 1.0;
    let k0_0_f64_2: f64 = 0.0;
    assert!(turned.heading == Vector { x: k1_0_f64_2, y: k0_0_f64_2 }, "right");
}

#[test]
fn spread_shot_fires_three() {
    // y: covers volley > spread
    let fired = volley(&new_ship(), Gun::Spread);
    assert!(fired.count() == 3, "three");
    let k0_0_f64: f64 = 0.0;
    let kneg640_0_f64: f64 = -640.0;
    assert!(list::at_number(&fired, 2).velocity == Vector { x: k0_0_f64, y: kneg640_0_f64 }, "straight");
    let kneg127_0_f64: f64 = -127.0;
    assert!(list::at_number(&fired, 1).velocity.x < kneg127_0_f64, "left");
    let k127_0_f64: f64 = 127.0;
    assert!(list::at_number(&fired, 3).velocity.x > k127_0_f64, "right");
}

#[test]
fn a_plain_gun_fires_one() {
    // y: covers volley > straight
    let fired = volley(&new_ship(), Gun::Plain);
    assert!(fired.count() == 1, "one");
}

#[test]
fn spread_shot_is_three() {
    // y: covers volley_size > three
    let size = volley_size(Gun::Spread);
    assert!(size == 3, "three");
}

#[test]
fn rapid_fire_is_one() {
    // y: covers volley_size > one
    let size = volley_size(Gun::Rapid);
    assert!(size == 1, "one");
}

#[test]
fn a_power_lasts() {
    // y: covers wear_off > lasting
    let mut game = flying();
    game.gun = Gun::Rapid;
    game.power_steps = 10;
    wear_off(&mut game);
    assert!(game.gun == Gun::Rapid, "still_rapid");
    assert!(game.power_steps == 9, "nine");
}

#[test]
fn a_power_wears_off() {
    // y: covers wear_off > worn
    let mut game = flying();
    game.gun = Gun::Spread;
    game.power_steps = 1;
    wear_off(&mut game);
    assert!(game.gun == Gun::Plain, "plain");
}

#[test]
fn a_hunter_aims_at_the_ship() {
    // y: covers aim > hunting
    let mut game = flying();
    let k100_0_f64: f64 = 100.0;
    let k400_0_f64: f64 = 400.0;
    let direction = aim(&mut game, &still_drone(k100_0_f64, k400_0_f64, true));
    let k0_9_f64: f64 = 0.9;
    assert!(direction.x > k0_9_f64, "towards_the_ship");
    let kneg0_39_f64: f64 = -0.39;
    let value_v = direction.y > kneg0_39_f64 && { let k0_39_f64: f64 = 0.39; direction.y < k0_39_f64 };
    assert!(value_v, "within_the_miss");
}

#[test]
fn a_large_drone_fires_anywhere() {
    // y: covers aim > anywhere'1
    let mut game = flying();
    let k100_0_f64: f64 = 100.0;
    let k400_0_f64: f64 = 400.0;
    let direction = aim(&mut game, &still_drone(k100_0_f64, k400_0_f64, false));
    let k0_9999_f64: f64 = 0.9999;
    let value_v = length(&direction) > k0_9999_f64 && { let k1_0001_f64: f64 = 1.0001; length(&direction) < k1_0001_f64 };
    assert!(value_v, "one_long");
}

#[test]
fn a_hunter_with_no_ship_fires_anywhere() {
    // y: covers aim > anywhere'2
    let mut game = flying();
    game.flying = false;
    let k100_0_f64: f64 = 100.0;
    let k400_0_f64: f64 = 400.0;
    let direction = aim(&mut game, &still_drone(k100_0_f64, k400_0_f64, true));
    let k0_9999_f64: f64 = 0.9999;
    let value_v = length(&direction) > k0_9999_f64 && { let k1_0001_f64: f64 = 1.0001; length(&direction) < k1_0001_f64 };
    assert!(value_v, "one_long");
}

#[test]
fn a_downed_drone_drops_a_pod() {
    // y: covers down > dropped
    let mut game = flying();
    let k300_0_f64: f64 = 300.0;
    let k200_0_f64: f64 = 200.0;
    down(&mut game, &still_drone(k300_0_f64, k200_0_f64, false));
    assert!(game.score == 250, "worth");
    let value_v = game.pods.count() == 1 && { let k300_0_f64_2: f64 = 300.0; let k200_0_f64_2: f64 = 200.0; list::at_number(&game.pods, 1).at == Vector { x: k300_0_f64_2, y: k200_0_f64_2 } };
    assert!(value_v, "pod");
}

#[test]
fn a_downed_drone_keeps_its_pod() {
    // y: covers down > kept
    let mut game = flying();
    game.dice = Dice { state: 22246 };
    let k300_0_f64: f64 = 300.0;
    let k200_0_f64: f64 = 200.0;
    down(&mut game, &still_drone(k300_0_f64, k200_0_f64, true));
    assert!(game.score == 700, "worth");
    assert!(game.pods.is_empty(), "none");
}

#[test]
fn no_drone_is_drawn() {
    // y: covers draw_drones > no_drone
    let mut window = Window::fake(&[]);
    draw_drones(&List::new(), &mut window);
    assert!(window.circles() == 0, "nothing");
}

#[test]
fn a_drone_is_drawn_red() {
    // y: covers draw_drones > one
    let mut window = Window::fake(&[]);
    draw_drones(&list![still_drone(100.0_f64, 100.0_f64, false)], &mut window);
    assert!(window.drawn_in(palette::DRONE) == 1, "red");
}

#[test]
fn drones_are_drawn() {
    // y: covers draw_drones > one'many
    let mut window = Window::fake(&[]);
    draw_drones(&list![still_drone(100.0_f64, 100.0_f64, false), still_drone(300.0_f64, 100.0_f64, true)], &mut window);
    assert!(window.drawn_in(palette::DRONE) == 2, "two");
}

#[test]
fn no_zap_is_drawn() {
    // y: covers draw_zaps > no_zap
    let mut window = Window::fake(&[]);
    draw_zaps(&List::new(), &mut window);
    assert!(window.circles() == 0, "nothing");
}

#[test]
fn a_zap_is_drawn_red() {
    // y: covers draw_zaps > one
    let mut window = Window::fake(&[]);
    draw_zaps(&list![still_shot(100.0_f64, 100.0_f64, 1.0_f64)], &mut window);
    assert!(window.drawn_in(palette::DRONE) == 1, "red");
}

#[test]
fn zaps_are_drawn() {
    // y: covers draw_zaps > one'many
    let mut window = Window::fake(&[]);
    draw_zaps(&list![still_shot(100.0_f64, 100.0_f64, 1.0_f64), still_shot(200.0_f64, 100.0_f64, 1.0_f64)], &mut window);
    assert!(window.drawn_in(palette::DRONE) == 2, "two");
}

#[test]
fn a_ready_drone_fires() {
    // y: covers drone_fire > firing
    let mut game = flying();
    let k100_0_f64: f64 = 100.0;
    let k300_0_f64: f64 = 300.0;
    let mut one = still_drone(k100_0_f64, k300_0_f64, false);
    one.fire_steps = 0;
    let ready = drone_fire(&mut game, &one);
    assert!(game.zaps.count() == 1, "fired");
    assert!(ready.fire_steps == 78, "reloaded");
}

#[test]
fn a_drone_waits_to_fire() {
    // y: covers drone_fire > holding'1
    let mut game = flying();
    let k100_0_f64: f64 = 100.0;
    let k300_0_f64: f64 = 300.0;
    let mut one = still_drone(k100_0_f64, k300_0_f64, false);
    one.fire_steps = 5;
    let ready = drone_fire(&mut game, &one);
    assert!(game.zaps.is_empty(), "held");
}

#[test]
fn a_drone_on_the_left_edge_holds_fire() {
    // y: covers drone_fire > holding'2eq
    let mut game = flying();
    let k0_0_f64: f64 = 0.0;
    let k300_0_f64: f64 = 300.0;
    let mut one = still_drone(k0_0_f64, k300_0_f64, false);
    one.fire_steps = 0;
    let ready = drone_fire(&mut game, &one);
    assert!(game.zaps.is_empty(), "held");
}

#[test]
fn a_drone_left_of_the_field_holds_fire() {
    // y: covers drone_fire > holding'2lt
    let mut game = flying();
    let kneg10_0_f64: f64 = -10.0;
    let k300_0_f64: f64 = 300.0;
    let mut one = still_drone(kneg10_0_f64, k300_0_f64, false);
    one.fire_steps = 0;
    let ready = drone_fire(&mut game, &one);
    assert!(game.zaps.is_empty(), "held");
}

#[test]
fn a_drone_right_of_the_field_holds_fire() {
    // y: covers drone_fire > holding'3
    let mut game = flying();
    let k1280_0_f64: f64 = 1280.0;
    let k300_0_f64: f64 = 300.0;
    let mut one = still_drone(k1280_0_f64, k300_0_f64, false);
    one.fire_steps = 0;
    let ready = drone_fire(&mut game, &one);
    assert!(game.zaps.is_empty(), "held");
}

#[test]
fn wave_one_waits_thirteen_to_twenty_two_seconds() {
    // y: covers drone_wait
    let mut game = flying();
    let wait = drone_wait(&mut game);
    let k13_0_f64: f64 = 13.0;
    let value_v = wait >= k13_0_f64 && { let k22_0_f64: f64 = 22.0; wait <= k22_0_f64 };
    assert!(value_v, "in_range");
}

#[test]
fn later_waves_wait_less() {
    // y: covers drone_wait
    let mut game = flying();
    game.wave = 20;
    let wait = drone_wait(&mut game);
    let k5_85_f64: f64 = 5.85;
    let value_v = wait >= k5_85_f64 && { let k9_9_f64: f64 = 9.9; wait <= k9_9_f64 };
    assert!(value_v, "in_range");
}

#[test]
fn no_drone_flies() {
    // y: covers fly_drones > no_drone
    let mut game = flying();
    game.drones = List::new();
    fly_drones(&mut game);
    assert!(game.drones.is_empty(), "none");
}

#[test]
fn a_drone_crosses() {
    // y: covers fly_drones > one > across'1gt
    let mut game = flying();
    game.drones = list![Drone { at: Vector { x: 100.0_f64, y: 300.0_f64 }, velocity: Vector { x: 120.0_f64, y: 0.0_f64 }, hunter: false, fire_steps: 30 }];
    fly_drones(&mut game);
    let k102_0_f64: f64 = 102.0;
    let k300_0_f64: f64 = 300.0;
    assert!(list::at_number(&game.drones, 1).at == Vector { x: k102_0_f64, y: k300_0_f64 }, "moved");
    assert!(list::at_number(&game.drones, 1).fire_steps == 29, "nearer");
}

#[test]
fn a_drone_just_beyond_the_left_stays() {
    // y: covers fly_drones > one > across'1eq
    let mut game = flying();
    game.drones = list![still_drone(-40.0_f64, 300.0_f64, false)];
    fly_drones(&mut game);
    assert!(game.drones.count() == 1, "there");
}

#[test]
fn a_drone_past_the_left_is_gone() {
    // y: covers fly_drones > one > gone'1
    let mut game = flying();
    game.drones = list![still_drone(-41.0_f64, 300.0_f64, false)];
    fly_drones(&mut game);
    assert!(game.drones.is_empty(), "gone");
}

#[test]
fn a_drone_past_the_right_is_gone() {
    // y: covers fly_drones > one > gone'2
    let mut game = flying();
    game.drones = list![still_drone(1321.0_f64, 300.0_f64, false)];
    fly_drones(&mut game);
    assert!(game.drones.is_empty(), "gone");
}

#[test]
fn drones_just_beyond_the_left_stay() {
    // y: covers fly_drones > one'many > across'1eq
    let mut game = flying();
    game.drones = list![still_drone(-40.0_f64, 300.0_f64, false), still_drone(-40.0_f64, 500.0_f64, true)];
    fly_drones(&mut game);
    assert!(game.drones.count() == 2, "both");
}

#[test]
fn drones_cross() {
    // y: covers fly_drones > one'many > across'1gt
    let mut game = flying();
    game.drones = list![still_drone(100.0_f64, 300.0_f64, false), still_drone(200.0_f64, 500.0_f64, true)];
    fly_drones(&mut game);
    assert!(game.drones.count() == 2, "both");
}

#[test]
fn drones_past_the_left_are_gone() {
    // y: covers fly_drones > one'many > gone'1
    let mut game = flying();
    game.drones = list![still_drone(100.0_f64, 300.0_f64, false), still_drone(-41.0_f64, 500.0_f64, true)];
    fly_drones(&mut game);
    assert!(game.drones.count() == 1, "one_left");
}

#[test]
fn drones_past_the_right_are_gone() {
    // y: covers fly_drones > one'many > gone'2
    let mut game = flying();
    game.drones = list![still_drone(100.0_f64, 300.0_f64, false), still_drone(1321.0_f64, 500.0_f64, true)];
    fly_drones(&mut game);
    assert!(game.drones.count() == 1, "one_left");
}

#[test]
fn no_hunter_before_wave_three() {
    // y: covers hunter_share > early
    let share = hunter_share(2);
    let k0_0_f64: f64 = 0.0;
    assert!(share == k0_0_f64, "right");
}

#[test]
fn wave_three_sends_a_fifth_hunters() {
    // y: covers hunter_share > hunting'eq
    let share = hunter_share(3);
    let k0_2_f64: f64 = 0.2;
    assert!(share == k0_2_f64, "right");
}

#[test]
fn wave_five_sends_more_hunters() {
    // y: covers hunter_share > hunting'gt
    let share = hunter_share(5);
    let k0_36_f64: f64 = 0.36;
    assert!(share == k0_36_f64, "right");
}

#[test]
fn hunters_stop_at_seven_tenths() {
    // y: covers hunter_share > hunting'gt
    let share = hunter_share(20);
    let k0_7_f64: f64 = 0.7;
    assert!(share == k0_7_f64, "right");
}

#[test]
fn a_hunter_is_small_fast_and_worth_700() {
    // y: covers kind_of_drone > hunting
    let kind = kind_of_drone(true);
    let k11_0_f64: f64 = 11.0;
    let value_v = kind.radius == k11_0_f64 && { let k165_0_f64: f64 = 165.0; kind.speed == k165_0_f64 } && kind.worth == 700 && kind.reload == 60;
    assert!(value_v, "hunter");
}

#[test]
fn a_large_drone_is_worth_250() {
    // y: covers kind_of_drone > large
    let kind = kind_of_drone(false);
    let k20_0_f64: f64 = 20.0;
    let value_v = kind.radius == k20_0_f64 && { let k110_0_f64: f64 = 110.0; kind.speed == k110_0_f64 } && kind.worth == 250 && kind.reload == 78;
    assert!(value_v, "large");
}

#[test]
fn a_drone_comes_from_the_left() {
    // y: covers new_drone > from_left
    let mut game = flying();
    let made = new_drone(&mut game);
    let kneg30_0_f64: f64 = -30.0;
    assert!(made.at.x == kneg30_0_f64, "left");
    let k110_0_f64: f64 = 110.0;
    let k0_0_f64: f64 = 0.0;
    assert!(made.velocity == Vector { x: k110_0_f64, y: k0_0_f64 }, "rightwards");
    let k120_0_f64: f64 = 120.0;
    let value_v = made.at.y >= k120_0_f64 && { let k680_0_f64: f64 = 680.0; made.at.y <= k680_0_f64 };
    assert!(value_v, "high_enough");
    assert!(made.fire_steps == 48, "first_shot");
    assert!(!made.hunter, "large");
}

#[test]
fn a_drone_comes_from_the_right() {
    // y: covers new_drone > from_right'gt
    let mut game = flying();
    game.dice = Dice { state: 3 };
    let made = new_drone(&mut game);
    let k1310_0_f64: f64 = 1310.0;
    assert!(made.at.x == k1310_0_f64, "right");
    let kneg110_0_f64: f64 = -110.0;
    let k0_0_f64: f64 = 0.0;
    assert!(made.velocity == Vector { x: kneg110_0_f64, y: k0_0_f64 }, "leftwards");
}

#[test]
fn a_roll_of_a_half_sends_a_drone_from_the_right() {
    // y: covers new_drone > from_right'eq
    let mut game = flying();
    game.dice = Dice { state: 1502142032 };
    let made = new_drone(&mut game);
    let k1310_0_f64: f64 = 1310.0;
    assert!(made.at.x == k1310_0_f64, "right");
}

#[test]
fn a_new_pod_drifts_off() {
    // y: covers new_pod
    let mut game = flying();
    let k10_0_f64: f64 = 10.0;
    let k20_0_f64: f64 = 20.0;
    let made = new_pod(&mut game, Vector { x: k10_0_f64, y: k20_0_f64 });
    let k10_0_f64_2: f64 = 10.0;
    let k20_0_f64_2: f64 = 20.0;
    assert!(made.at == Vector { x: k10_0_f64_2, y: k20_0_f64_2 }, "there");
    assert!(made.steps_left == 540, "lasting");
}

#[test]
fn no_drone_rams() {
    // y: covers ram_drones > no_drone
    let mut game = flying();
    ram_drones(&mut game);
    assert!(game.flying, "flying");
}

#[test]
fn a_guarded_ship_survives_a_drone() {
    // y: covers ram_drones > one > clear'1
    let mut game = flying();
    let k1_0_f64: f64 = 1.0;
    game.ship.guarded = k1_0_f64;
    game.drones = list![still_drone(640.0_f64, 400.0_f64, false)];
    ram_drones(&mut game);
    assert!(game.flying, "flying");
    assert!(game.drones.count() == 1, "still_there");
}

#[test]
fn a_drone_away_does_not_ram() {
    // y: covers ram_drones > one > clear'2
    let mut game = flying();
    game.drones = list![still_drone(100.0_f64, 100.0_f64, false)];
    ram_drones(&mut game);
    assert!(game.flying, "flying");
}

#[test]
fn a_drone_rams_the_ship() {
    // y: covers ram_drones > one > rammed
    let mut game = flying();
    game.drones = list![still_drone(650.0_f64, 400.0_f64, false)];
    ram_drones(&mut game);
    assert!(!game.flying, "lost");
    assert!(game.drones.is_empty(), "downed");
    assert!(game.score == 250, "worth");
}

#[test]
fn guarded_ship_survives_drones() {
    // y: covers ram_drones > one'many > clear'1
    let mut game = flying();
    let k1_0_f64: f64 = 1.0;
    game.ship.guarded = k1_0_f64;
    game.drones = list![still_drone(640.0_f64, 400.0_f64, false), still_drone(640.0_f64, 410.0_f64, true)];
    ram_drones(&mut game);
    assert!(game.flying, "flying");
}

#[test]
fn drones_away_do_not_ram() {
    // y: covers ram_drones > one'many > clear'2
    let mut game = flying();
    game.drones = list![still_drone(100.0_f64, 100.0_f64, false), still_drone(200.0_f64, 100.0_f64, true)];
    ram_drones(&mut game);
    assert!(game.flying, "flying");
}

#[test]
fn the_second_drone_rams_the_ship() {
    // y: covers ram_drones > one'many > rammed
    let mut game = flying();
    game.drones = list![still_drone(100.0_f64, 100.0_f64, false), still_drone(640.0_f64, 400.0_f64, true)];
    ram_drones(&mut game);
    assert!(!game.flying, "lost");
    assert!(game.drones.count() == 1, "one_left");
}

#[test]
fn no_second_drone() {
    // y: covers send_drone > busy'1
    let mut game = drone_due();
    game.drones = list![still_drone(100.0_f64, 100.0_f64, false)];
    send_drone(&mut game);
    assert!(game.drones.count() == 1, "one");
}

#[test]
fn no_drone_between_waves() {
    // y: covers send_drone > busy'2
    let mut game = drone_due();
    game.wave_due = true;
    send_drone(&mut game);
    assert!(game.drones.is_empty(), "none");
}

#[test]
fn no_drone_without_rock() {
    // y: covers send_drone > busy'3
    let mut game = drone_due();
    game.rocks = List::new();
    send_drone(&mut game);
    assert!(game.drones.is_empty(), "none");
}

#[test]
fn a_drone_waits_its_time() {
    // y: covers send_drone > waiting > not_yet
    let mut game = drone_due();
    let k5_0_f64: f64 = 5.0;
    game.drone_in = k5_0_f64;
    send_drone(&mut game);
    assert!(game.drones.is_empty(), "none");
    let k4_98_f64: f64 = 4.98;
    let value_v = game.drone_in > k4_98_f64 && { let k4_99_f64: f64 = 4.99; game.drone_in < k4_99_f64 };
    assert!(value_v, "a_step_nearer");
}

#[test]
fn a_drone_comes_on_time() {
    // y: covers send_drone > waiting > due'eq
    let mut game = drone_due();
    let k0_016666666666666666_f64: f64 = 0.016666666666666666;
    game.drone_in = k0_016666666666666666_f64;
    send_drone(&mut game);
    assert!(game.drones.count() == 1, "one");
    let k13_0_f64: f64 = 13.0;
    assert!(game.drone_in >= k13_0_f64, "waits_again");
}

#[test]
fn a_late_drone_comes() {
    // y: covers send_drone > waiting > due'lt
    let mut game = drone_due();
    send_drone(&mut game);
    assert!(game.drones.count() == 1, "one");
}

#[test]
fn no_drone_to_shoot() {
    // y: covers shoot_drones > no_drone
    let mut game = flying();
    shoot_drones(&mut game);
    assert!(game.score == 0, "nothing");
}

#[test]
fn a_shot_misses_a_drone() {
    // y: covers shoot_drones > one > missed
    let mut game = flying();
    game.drones = list![still_drone(100.0_f64, 100.0_f64, false)];
    game.shots = list![still_shot(300.0_f64, 100.0_f64, 0.5_f64)];
    shoot_drones(&mut game);
    assert!(game.drones.count() == 1, "there");
    assert!(game.shots.count() == 1, "flying_on");
}

#[test]
fn a_shot_downs_a_drone() {
    // y: covers shoot_drones > one > struck
    let mut game = flying();
    game.drones = list![still_drone(100.0_f64, 100.0_f64, false)];
    game.shots = list![still_shot(110.0_f64, 100.0_f64, 0.5_f64)];
    shoot_drones(&mut game);
    assert!(game.drones.is_empty(), "downed");
    assert!(game.shots.is_empty(), "spent");
    assert!(game.score == 250, "worth");
}

#[test]
fn shots_miss_drones() {
    // y: covers shoot_drones > one'many > missed
    let mut game = flying();
    game.drones = list![still_drone(100.0_f64, 100.0_f64, false), still_drone(200.0_f64, 100.0_f64, true)];
    game.shots = list![still_shot(300.0_f64, 300.0_f64, 0.5_f64)];
    shoot_drones(&mut game);
    assert!(game.drones.count() == 2, "both");
}

#[test]
fn a_shot_downs_one_of_two_drones() {
    // y: covers shoot_drones > one'many > struck
    let mut game = flying();
    game.drones = list![still_drone(100.0_f64, 100.0_f64, false), still_drone(200.0_f64, 100.0_f64, true)];
    game.shots = list![still_shot(200.0_f64, 100.0_f64, 0.5_f64)];
    shoot_drones(&mut game);
    assert!(game.drones.count() == 1 && !list::at_number(&game.drones, 1).hunter, "one_left");
    assert!(game.score == 700, "worth");
}

#[test]
fn no_shot_is_near() {
    // y: covers shot_near > no_shots
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let k20_0_f64: f64 = 20.0;
    let near = shot_near(&List::new(), &Vector { x: k100_0_f64, y: k100_0_f64_2 }, k20_0_f64);
    assert!(!near, "right");
}

#[test]
fn a_close_shot_is_near() {
    // y: covers shot_near > one > close
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let k20_0_f64: f64 = 20.0;
    let near = shot_near(&list![still_shot(105.0_f64, 100.0_f64, 0.5_f64)], &Vector { x: k100_0_f64, y: k100_0_f64_2 }, k20_0_f64);
    assert!(near, "right");
}

#[test]
fn a_far_shot_is_not_near() {
    // y: covers shot_near > one > far
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let k20_0_f64: f64 = 20.0;
    let near = shot_near(&list![still_shot(200.0_f64, 100.0_f64, 0.5_f64)], &Vector { x: k100_0_f64, y: k100_0_f64_2 }, k20_0_f64);
    assert!(!near, "right");
}

#[test]
fn one_of_two_shots_is_near() {
    // y: covers shot_near > one'many > close
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let k20_0_f64: f64 = 20.0;
    let near = shot_near(&list![still_shot(200.0_f64, 100.0_f64, 0.5_f64), still_shot(105.0_f64, 100.0_f64, 0.5_f64)], &Vector { x: k100_0_f64, y: k100_0_f64_2 }, k20_0_f64);
    assert!(near, "right");
}

#[test]
fn neither_of_two_shots_is_near() {
    // y: covers shot_near > one'many > far
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let k20_0_f64: f64 = 20.0;
    let near = shot_near(&list![still_shot(200.0_f64, 100.0_f64, 0.5_f64), still_shot(300.0_f64, 100.0_f64, 0.5_f64)], &Vector { x: k100_0_f64, y: k100_0_f64_2 }, k20_0_f64);
    assert!(!near, "right");
}

#[test]
fn no_shot_is_kept() {
    // y: covers shots_away > no_shots
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let k20_0_f64: f64 = 20.0;
    let left = shots_away(&List::new(), &Vector { x: k100_0_f64, y: k100_0_f64_2 }, k20_0_f64);
    assert!(left.count() == 0, "right");
}

#[test]
fn a_close_shot_is_not_kept() {
    // y: covers shots_away > one > close
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let k20_0_f64: f64 = 20.0;
    let left = shots_away(&list![still_shot(105.0_f64, 100.0_f64, 0.5_f64)], &Vector { x: k100_0_f64, y: k100_0_f64_2 }, k20_0_f64);
    assert!(left.count() == 0, "right");
}

#[test]
fn a_far_shot_is_kept() {
    // y: covers shots_away > one > far
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let k20_0_f64: f64 = 20.0;
    let left = shots_away(&list![still_shot(200.0_f64, 100.0_f64, 0.5_f64)], &Vector { x: k100_0_f64, y: k100_0_f64_2 }, k20_0_f64);
    assert!(left.count() == 1, "right");
}

#[test]
fn of_two_shots_the_close_one_goes() {
    // y: covers shots_away > one'many > close
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let k20_0_f64: f64 = 20.0;
    let left = shots_away(&list![still_shot(200.0_f64, 100.0_f64, 0.5_f64), still_shot(105.0_f64, 100.0_f64, 0.5_f64)], &Vector { x: k100_0_f64, y: k100_0_f64_2 }, k20_0_f64);
    assert!(left.count() == 1, "right");
}

#[test]
fn two_far_shots_are_kept() {
    // y: covers shots_away > one'many > far
    let k100_0_f64: f64 = 100.0;
    let k100_0_f64_2: f64 = 100.0;
    let k20_0_f64: f64 = 20.0;
    let left = shots_away(&list![still_shot(200.0_f64, 100.0_f64, 0.5_f64), still_shot(300.0_f64, 100.0_f64, 0.5_f64)], &Vector { x: k100_0_f64, y: k100_0_f64_2 }, k20_0_f64);
    assert!(left.count() == 2, "right");
}

#[test]
fn no_zap_hurts() {
    // y: covers zap_ship > no_zap
    let mut game = flying();
    zap_ship(&mut game);
    assert!(game.flying, "flying");
}

#[test]
fn a_zap_on_a_guarded_ship() {
    // y: covers zap_ship > one > missed'1
    let mut game = flying();
    let k1_0_f64: f64 = 1.0;
    game.ship.guarded = k1_0_f64;
    game.zaps = list![still_shot(640.0_f64, 400.0_f64, 1.0_f64)];
    zap_ship(&mut game);
    assert!(game.flying, "flying");
    assert!(game.zaps.count() == 1, "flies_on");
}

#[test]
fn a_zap_away_misses() {
    // y: covers zap_ship > one > missed'2
    let mut game = flying();
    game.zaps = list![still_shot(100.0_f64, 400.0_f64, 1.0_f64)];
    zap_ship(&mut game);
    assert!(game.flying, "flying");
}

#[test]
fn a_zap_destroys_the_ship() {
    // y: covers zap_ship > one > struck
    let mut game = flying();
    game.zaps = list![still_shot(645.0_f64, 400.0_f64, 1.0_f64)];
    zap_ship(&mut game);
    assert!(!game.flying, "lost");
    assert!(game.zaps.is_empty(), "spent");
}

#[test]
fn zaps_on_a_guarded_ship() {
    // y: covers zap_ship > one'many > missed'1
    let mut game = flying();
    let k1_0_f64: f64 = 1.0;
    game.ship.guarded = k1_0_f64;
    game.zaps = list![still_shot(640.0_f64, 400.0_f64, 1.0_f64), still_shot(641.0_f64, 400.0_f64, 1.0_f64)];
    zap_ship(&mut game);
    assert!(game.flying, "flying");
}

#[test]
fn zaps_away_miss() {
    // y: covers zap_ship > one'many > missed'2
    let mut game = flying();
    game.zaps = list![still_shot(100.0_f64, 400.0_f64, 1.0_f64), still_shot(200.0_f64, 400.0_f64, 1.0_f64)];
    zap_ship(&mut game);
    assert!(game.flying, "flying");
}

#[test]
fn the_second_zap_destroys_the_ship() {
    // y: covers zap_ship > one'many > struck
    let mut game = flying();
    game.zaps = list![still_shot(100.0_f64, 400.0_f64, 1.0_f64), still_shot(640.0_f64, 400.0_f64, 1.0_f64)];
    zap_ship(&mut game);
    assert!(!game.flying, "lost");
    assert!(game.zaps.count() == 1, "one_left");
}
