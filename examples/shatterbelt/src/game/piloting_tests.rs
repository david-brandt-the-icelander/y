//! Lowered from `y/src/shatterbelt/game/piloting.test.y`. Each test says, in a comment, the path its Y source declares it covers.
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
fn rapid_fire_waits_less() {
    // y: covers reload_time > holding > rapid
    let wait = reload_time(true, Gun::Rapid);
    let k0_075_f64: f64 = 0.075;
    assert!(wait == k0_075_f64, "rapid");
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
