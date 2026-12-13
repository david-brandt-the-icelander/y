//! Lowered from `y/src/shatterbelt/game/step.test.y`. Each test says, in a comment, the path its Y source declares it covers.
//! An `or fail` in a test's `given` or `when` lowers to `expect`: a failure there fails the test.

use super::*;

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

/// Nothing held down.
///
/// - Returns the controls.
fn nothing_held() -> Controls {
    Controls { left: false, right: false, thrust: false, fire: false, blink: false }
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
fn a_step_moves_the_game_on() {
    // y: covers advance
    let mut game = new_game(7);
    advance(&mut game, &nothing_held());
    let k1_5_f64: f64 = 1.5;
    assert!(game.wave_in < k1_5_f64, "nearer");
    assert!(game.flying, "still_flying");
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
