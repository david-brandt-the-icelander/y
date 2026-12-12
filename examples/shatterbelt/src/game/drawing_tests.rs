//! Lowered from `y/src/shatterbelt/game/drawing.test.y`. Each test says, in a comment, the path its Y source declares it covers.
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

/// A kept score from wave 1.
///
/// - `place`: its place.
/// - `score`: the score.
/// - Returns the kept score.
fn kept(place: u32, score: u32) -> KeptScore {
    KeptScore { place, score, wave: 1 }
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
