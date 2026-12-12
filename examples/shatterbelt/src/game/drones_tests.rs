//! Lowered from `y/src/shatterbelt/game/drones.test.y`. Each test says, in a comment, the path its Y source declares it covers.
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
