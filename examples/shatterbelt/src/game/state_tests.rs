//! Lowered from `y/src/shatterbelt/game/state.test.y`. Each test says, in a comment, the path its Y source declares it covers.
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
