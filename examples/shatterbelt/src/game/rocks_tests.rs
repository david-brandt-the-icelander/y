//! Lowered from `y/src/shatterbelt/game/rocks.test.y`. Each test says, in a comment, the path its Y source declares it covers.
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
