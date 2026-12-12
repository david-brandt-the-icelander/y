//! Lowered from `y/src/shatterbelt/game/waves.test.y`. Each test says, in a comment, the path its Y source declares it covers.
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
