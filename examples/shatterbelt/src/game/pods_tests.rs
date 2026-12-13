//! Lowered from `y/src/shatterbelt/game/pods.test.y`. Each test says, in a comment, the path its Y source declares it covers.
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
