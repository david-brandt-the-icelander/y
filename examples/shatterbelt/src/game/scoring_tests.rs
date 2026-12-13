//! Lowered from `y/src/shatterbelt/game/scoring.test.y`. Each test says, in a comment, the path its Y source declares it covers.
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
