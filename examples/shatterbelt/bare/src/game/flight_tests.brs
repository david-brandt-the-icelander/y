//! Lowered from `y/src/shatterbelt/game/flight.test.y`. Each test says, in a comment, the path its Y source declares it covers.
//! An `or fail` in a test's `given` or `when` lowers to `expect`: a failure there fails the test.

use super::*;
use y_window::block_on;

/// A game in wave 1 with no rock in it yet: its ship at the centre, no longer guarded, and two more ships waiting.
///
/// - Returns the game.
fn flying() {
    let game = new_game(7);
    let k0_0_f64 = 0.0;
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
fn still_rock(x, y, size) {
    let k0_0_f64 = 0.0;
    let k0_0_f64_2 = 0.0;
    Rock { at: Vector { x, y }, velocity: Vector { x: k0_0_f64, y: k0_0_f64_2 }, size, made_of: Material::Stone, hits_left: 1 }
}

/// Nothing held down.
///
/// - Returns the controls.
fn nothing_held() {
    Controls { left: false, right: false, thrust: false, fire: false, blink: false }
}

#[test]
fn a_launch_makes_a_pilot() {
    // y: covers launch
    let onlooker = Acting::given("player.onlooker");
    let random = Random::seeded(7);
    let started = launch(&mut onlooker, &mut random);
    assert!(started.game.wave == 0 && started.game.spare == 2, "a_new_game");
    assert!(started.game.seed > 0, "seeded");
    assert!(started.pilot == Acting::given("player.pilot"), "a_pilot");
}

#[test]
fn a_game_already_over_ends() {
    // y: covers fly > over_already
    let game = flying();
    game.over = true;
    let pilot = Acting::given("player.pilot");
    let cockpit = Cockpit { window: Window::fake(&[&[]]), clock: Clock::fake(Duration::from_millis(17)), forever: Forever::fake() };
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit)).expect("when");
    assert!(ended == Summary { score: 0, wave: 1 }, "wave_one");
    assert!(cockpit.window.frames_shown() == 0, "not_drawn");
}

#[test]
fn a_window_closed_at_once_ends_the_game() {
    // y: covers fly > going > closed
    let game = flying();
    let pilot = Acting::given("player.pilot");
    let cockpit = Cockpit { window: Window::fake(&[]), clock: Clock::fake(Duration::from_millis(17)), forever: Forever::fake() };
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(ended == Err(FlightEnd::WindowClosed), "closed");
}

#[test]
fn a_window_closed_later_ends_the_game() {
    // y: covers fly > going'many > closed
    let game = flying();
    let pilot = Acting::given("player.pilot");
    let cockpit = Cockpit { window: Window::fake(&[&[]]), clock: Clock::fake(Duration::from_millis(17)), forever: Forever::fake() };
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(ended == Err(FlightEnd::WindowClosed), "closed");
    assert!(cockpit.window.frames_shown() == 1, "one_frame");
}

#[test]
fn the_last_ship_lost_at_once() {
    // y: covers fly > going > open
    let game = flying();
    game.spare = 0;
    game.rocks = rust! { list![still_rock(640.0_f64, 400.0_f64, RockSize::Large)] };
    let pilot = Acting::given("player.pilot");
    let cockpit = Cockpit { window: Window::fake(&[&[], &[]]), clock: Clock::fake(Duration::from_millis(17)), forever: Forever::fake() };
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit)).expect("when");
    assert!(ended == Summary { score: 25, wave: 1 }, "scored");
    assert!(cockpit.window.frames_shown() == 1, "one_frame");
}

#[test]
fn the_last_ship_lost_later() {
    // y: covers fly > going'many > open
    let game = flying();
    game.spare = 0;
    let k0_02_f64 = 0.02;
    game.ship.guarded = k0_02_f64;
    game.rocks = rust! { list![still_rock(640.0_f64, 400.0_f64, RockSize::Large)] };
    let pilot = Acting::given("player.pilot");
    let cockpit = Cockpit { window: Window::fake(&[&[], &[], &[]]), clock: Clock::fake(Duration::from_millis(17)), forever: Forever::fake() };
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit)).expect("when");
    assert!(ended == Summary { score: 25, wave: 1 }, "scored");
    assert!(cockpit.window.frames_shown() == 2, "two_frames");
}

#[test]
fn a_step_time_makes_a_step() {
    // y: covers catch_up > due'2eq
    let game = new_game(7);
    let clock = Clock::fake(Duration::from_micros(16667));
    let stepped = catch_up(&mut game, &nothing_held(), clock.now(), clock.now());
    let k1_5_f64 = 1.5;
    assert!(game.wave_in == k1_5_f64 - handling::STEP, "one_step");
}

#[test]
fn a_little_more_makes_a_step() {
    // y: covers catch_up > due'2gt
    let game = new_game(7);
    let clock = Clock::fake(Duration::from_millis(20));
    let stepped = catch_up(&mut game, &nothing_held(), clock.now(), clock.now());
    let k1_5_f64 = 1.5;
    assert!(game.wave_in == k1_5_f64 - handling::STEP, "one_step");
}

#[test]
fn two_step_times_make_two_steps() {
    // y: covers catch_up > due'many'2eq
    let game = new_game(7);
    let clock = Clock::fake(Duration::from_micros(33334));
    let stepped = catch_up(&mut game, &nothing_held(), clock.now(), clock.now());
    let k1_5_f64 = 1.5;
    assert!(game.wave_in == k1_5_f64 - handling::STEP - handling::STEP, "two_steps");
}

#[test]
fn a_slow_frame_makes_more_steps() {
    // y: covers catch_up > due'many'2gt
    let game = new_game(7);
    let clock = Clock::fake(Duration::from_millis(40));
    let stepped = catch_up(&mut game, &nothing_held(), clock.now(), clock.now());
    let k1_5_f64 = 1.5;
    assert!(game.wave_in == k1_5_f64 - handling::STEP - handling::STEP, "two_steps");
}

#[test]
fn a_game_over_makes_no_step() {
    // y: covers catch_up > not_due'1
    let game = flying();
    game.over = true;
    game.wave_due = true;
    let clock = Clock::fake(Duration::from_millis(40));
    let stepped = catch_up(&mut game, &nothing_held(), clock.now(), clock.now());
    let k1_5_f64 = 1.5;
    assert!(game.wave_in == k1_5_f64, "no_step");
}

#[test]
fn too_soon_makes_no_step() {
    // y: covers catch_up > not_due'2
    let game = new_game(7);
    let clock = Clock::fake(Duration::from_millis(10));
    let stepped = catch_up(&mut game, &nothing_held(), clock.now(), clock.now());
    let k1_5_f64 = 1.5;
    assert!(game.wave_in == k1_5_f64, "no_step");
}
