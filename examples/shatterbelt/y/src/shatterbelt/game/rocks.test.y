from shatterbelt.game.space import geometry.length, geometry.vector
from shatterbelt.game.state import world.game, world.material, world.rock, world.rock_size, world.shot
from shatterbelt.game.step import stepping.new_game


------------------------------------------------------------------------------------------------------------------------
A game in wave 1 with no rock in it yet: its ship at the centre, no longer guarded, and two more ships waiting.

started: The game, as game.
------------------------------------------------------------------------------------------------------------------------
function flying() returns started:
    mutable game = new_game(7)
    game.ship.guarded := 0.0
    game.wave := 1
    game.wave_due := false
    return started = game


------------------------------------------------------------------------------------------------------------------------
A rock that does not move.

x: Where it is across, as float64.
y: Where it is down, as float64.
size: Its size, as rock_size.

made: The rock, as rock.
------------------------------------------------------------------------------------------------------------------------
function still_rock(x, y, size) returns made:
    return made = rock(at: vector(x: x, y: y), velocity: vector(x: 0.0, y: 0.0), size: size, made_of: material.stone, hits_left: 1)


------------------------------------------------------------------------------------------------------------------------
A shot that does not move.

x: Where it is across, as float64.
y: Where it is down, as float64.
left: How long it has left, in seconds, as float64.

made: The shot, as shot.
------------------------------------------------------------------------------------------------------------------------
function still_shot(x, y, left) returns made:
    return made = shot(at: vector(x: x, y: y), velocity: vector(x: 0.0, y: 0.0), left: left)


-- No rock drifts.
test no_rock_drifts
        covers drifted > no_rock:
    when:
        moved = drifted([])
    then:
        none = moved.is_empty()


-- A rock drifts across an edge, and comes back at the opposite one.
test a_rock_drifts_across_an_edge
        covers drifted > one:
    when:
        moved = drifted([rock(at: vector(x: 1279.5, y: 10.0), velocity: vector(x: 60.0, y: 0.0), size: rock_size.small, made_of: material.stone, hits_left: 1)])
    then:
        wrapped = (moved[0].at == vector(x: 0.5, y: 10.0))


-- Every rock drifts.
test every_rock_drifts
        covers drifted > one'many:
    when:
        moved = drifted([still_rock(10.0, 10.0, rock_size.small), still_rock(20.0, 10.0, rock_size.small)])
    then:
        both = (moved.count() == 2)


-- With no rock, nothing is shot.
test with_no_rock_nothing_is_shot
        covers shoot_rocks > no_rock:
    given:
        mutable game = flying()
        game.shots := [still_shot(100.0, 100.0, 0.5)]
    when:
        shoot_rocks(mutable game)
    then:
        shot_flies_on = (game.shots.count() == 1)


-- A rock no shot touches stays whole.
test a_rock_no_shot_touches_stays_whole
        covers shoot_rocks > one > missed:
    given:
        mutable game = flying()
        game.rocks := [still_rock(100.0, 100.0, rock_size.large)]
        game.shots := [still_shot(300.0, 300.0, 0.5)]
    when:
        shoot_rocks(mutable game)
    then:
        whole = (game.rocks.count() == 1)
        no_score = (game.score == 0)


-- A shot that hits a large rock breaks it into two medium ones, scores 25, and is used up.
test a_shot_breaks_a_large_rock
        covers shoot_rocks > one > struck:
    given:
        mutable game = flying()
        game.rocks := [still_rock(100.0, 100.0, rock_size.large)]
        game.shots := [still_shot(110.0, 100.0, 0.5)]
    when:
        shoot_rocks(mutable game)
    then:
        two_medium = ((game.rocks.count() == 2) and (game.rocks[0].size == rock_size.medium) and (game.rocks[1].size == rock_size.medium))
        scored = (game.score == 25)
        shot_spent = game.shots.is_empty()


-- Rocks no shot touches stay whole.
test rocks_no_shot_touches_stay_whole
        covers shoot_rocks > one'many > missed:
    given:
        mutable game = flying()
        game.rocks := [still_rock(100.0, 100.0, rock_size.large), still_rock(500.0, 100.0, rock_size.large)]
    when:
        shoot_rocks(mutable game)
    then:
        whole = (game.rocks.count() == 2)


-- Of two rocks, the one a shot touches breaks.
test of_two_rocks_the_one_shot_breaks
        covers shoot_rocks > one'many > struck:
    given:
        mutable game = flying()
        game.rocks := [still_rock(100.0, 100.0, rock_size.large), still_rock(500.0, 100.0, rock_size.small)]
        game.shots := [still_shot(505.0, 100.0, 0.5)]
    when:
        shoot_rocks(mutable game)
    then:
        small_gone = (game.rocks.count() == 1)
        scored = (game.score == 120)


-- With no shots, nothing touches a rock.
test no_shots_touch_nothing
        covers touched_by > no_shots:
    when:
        touched = touched_by([], still_rock(100.0, 100.0, rock_size.large))
    then:
        untouched = (not touched)


-- A shot inside a rock touches it.
test a_shot_inside_a_rock_touches_it
        covers touched_by > one > hit:
    when:
        touched = touched_by([still_shot(100.0, 130.0, 0.5)], still_rock(100.0, 100.0, rock_size.large))
    then:
        hit = touched


-- A shot outside a rock does not touch it.
test a_shot_outside_a_rock_misses
        covers touched_by > one > passed:
    when:
        touched = touched_by([still_shot(100.0, 150.0, 0.5)], still_rock(100.0, 100.0, rock_size.large))
    then:
        missed = (not touched)


-- The second of two shots touches a rock.
test the_second_shot_touches
        covers touched_by > one'many > hit:
    when:
        touched = touched_by([still_shot(400.0, 400.0, 0.5), still_shot(100.0, 100.0, 0.5)], still_rock(100.0, 100.0, rock_size.small))
    then:
        hit = touched


-- Neither of two shots touches a rock.
test neither_shot_touches
        covers touched_by > one'many > passed:
    when:
        touched = touched_by([still_shot(400.0, 400.0, 0.5), still_shot(500.0, 500.0, 0.5)], still_rock(100.0, 100.0, rock_size.small))
    then:
        missed = (not touched)


-- With no shots, none are missing.
test no_shots_none_missing
        covers missing > no_shots:
    when:
        left = missing([], still_rock(100.0, 100.0, rock_size.large))
    then:
        none = left.is_empty()


-- A shot that hits is used up.
test a_shot_that_hits_is_used_up
        covers missing > one > hit:
    when:
        left = missing([still_shot(100.0, 100.0, 0.5)], still_rock(100.0, 100.0, rock_size.large))
    then:
        used_up = left.is_empty()


-- A shot that misses flies on.
test a_shot_that_misses_flies_on
        covers missing > one > passed:
    when:
        left = missing([still_shot(300.0, 100.0, 0.5)], still_rock(100.0, 100.0, rock_size.large))
    then:
        flies_on = (left.count() == 1)


-- Of two shots, the one that hits is used up.
test of_two_shots_the_hit_is_used_up
        covers missing > one'many > hit:
    when:
        left = missing([still_shot(300.0, 100.0, 0.5), still_shot(100.0, 100.0, 0.5)], still_rock(100.0, 100.0, rock_size.large))
    then:
        one_flies_on = (left == [still_shot(300.0, 100.0, 0.5)])


-- Two shots that miss fly on.
test two_shots_that_miss_fly_on
        covers missing > one'many > passed:
    when:
        left = missing([still_shot(300.0, 100.0, 0.5), still_shot(400.0, 100.0, 0.5)], still_rock(100.0, 100.0, rock_size.large))
    then:
        both = (left.count() == 2)


-- A point counts as within a rock up to a margin past its edge.
test within_reach_counts_the_margin
        covers within_reach:
    when:
        inside = within_reach(vector(x: 100.0, y: 155.0), still_rock(100.0, 100.0, rock_size.large), 14.0)
    then:
        reached = inside


-- Breaking a rock scores its worth, and its pieces join the belt.
test breaking_a_rock_scores_and_leaves_pieces
        covers break_up:
    given:
        mutable game = flying()
    when:
        break_up(mutable game, still_rock(100.0, 100.0, rock_size.medium))
    then:
        scored = (game.score == 60)
        two_small = (game.rocks.count() == 2)


-- A large rock breaks into two medium ones.
test a_large_rock_breaks_in_two
        covers pieces_of > broken.large:
    given:
        mutable game = flying()
    when:
        pieces = pieces_of(mutable game, still_rock(100.0, 100.0, rock_size.large))
    then:
        two_medium = (pieces.count() == 2)
        medium = (pieces[0].size == rock_size.medium)


-- A medium rock breaks into two small ones.
test a_medium_rock_breaks_in_two
        covers pieces_of > broken.medium:
    given:
        mutable game = flying()
    when:
        pieces = pieces_of(mutable game, still_rock(100.0, 100.0, rock_size.medium))
    then:
        two_small = ((pieces.count() == 2) and (pieces[1].size == rock_size.small))


-- A small rock is destroyed.
test a_small_rock_is_destroyed
        covers pieces_of > broken.small:
    given:
        mutable game = flying()
    when:
        pieces = pieces_of(mutable game, still_rock(100.0, 100.0, rock_size.small))
    then:
        nothing = pieces.is_empty()


-- A piece flies off at its size's least speed, or up to half again as fast.
test a_piece_flies_off
        covers piece:
    given:
        mutable game = flying()
    when:
        made = piece(mutable game, vector(x: 10.0, y: 20.0), rock_size.small, material.stone)
    then:
        where_it_broke = (made.at == vector(x: 10.0, y: 20.0))
        fast_enough = ((length(made.velocity) >= 100.0) and (length(made.velocity) <= 150.0))


-- A crystal rock breaks into three pieces of crystal.
test crystal_splits_in_three
        covers split > three:
    given:
        mutable game = flying()
        mutable crystal = still_rock(100.0, 100.0, rock_size.large)
        crystal.made_of := material.crystal
    when:
        pieces = split(mutable game, crystal, rock_size.medium)
    then:
        three = (pieces.count() == 3)
        crystal_still = (pieces.at_number(3).made_of == material.crystal)
        medium = (pieces.at_number(3).size == rock_size.medium)


-- A stone rock breaks into two pieces of stone.
test stone_splits_in_two
        covers split > two:
    given:
        mutable game = flying()
    when:
        pieces = split(mutable game, still_rock(100.0, 100.0, rock_size.medium), rock_size.small)
    then:
        two = (pieces.count() == 2)
        stone_still = (pieces.at_number(2).made_of == material.stone)


-- Crystal is worth double.
test crystal_is_worth_double
        covers worth_times > crystal:
    when:
        times = worth_times(material.crystal)
    then:
        double = (times == 2)


-- Stone is worth what its size is worth.
test stone_is_worth_its_size
        covers worth_times > not_crystal > stone:
    when:
        times = worth_times(material.stone)
    then:
        single = (times == 1)


-- Iron is worth triple.
test iron_is_worth_triple
        covers worth_times > not_crystal > iron:
    when:
        times = worth_times(material.iron)
    then:
        triple = (times == 3)


-- A new iron rock takes two hits.
test iron_takes_two_hits
        covers hits_for > iron:
    when:
        hits = hits_for(material.iron)
    then:
        two = (hits == 2)


-- A new rock of anything else breaks at the first hit.
test crystal_takes_one_hit
        covers hits_for > brittle:
    when:
        hits = hits_for(material.crystal)
    then:
        one = (hits == 1)


-- A shot that hits an iron rock with two hits left leaves it in the field with one, and scores nothing.
test a_hit_dents_iron
        covers hit > dented:
    given:
        mutable game = flying()
        mutable iron = still_rock(100.0, 100.0, rock_size.large)
        iron.made_of := material.iron
        iron.hits_left := 2
    when:
        hit(mutable game, iron)
    then:
        still_there = (game.rocks.count() == 1)
        one_left = (game.rocks.at_number(1).hits_left == 1)
        nothing_scored = (game.score == 0)


-- A shot that hits a rock with one hit left breaks it.
test a_last_hit_breaks
        covers hit > broken:
    given:
        mutable game = flying()
    when:
        hit(mutable game, still_rock(100.0, 100.0, rock_size.large))
    then:
        two_pieces = (game.rocks.count() == 2)
        scored = (game.score == 25)


-- Large rock is slow and worth 25.
test large_rock_is_worth_25
        covers kind_of > sized.large:
    when:
        kind = kind_of(rock_size.large)
    then:
        worth = (kind.worth == 25)


-- Medium rock is worth 60.
test medium_rock_is_worth_60
        covers kind_of > sized.medium:
    when:
        kind = kind_of(rock_size.medium)
    then:
        worth = (kind.worth == 60)


-- Small rock is fast and worth 120.
test small_rock_is_worth_120
        covers kind_of > sized.small:
    when:
        kind = kind_of(rock_size.small)
    then:
        worth = (kind.worth == 120)


-- A rock that touches an unguarded ship destroys it, and breaks.
test a_rock_destroys_an_unguarded_ship
        covers ram_rocks > exposed'2eq:
    given:
        mutable game = flying()
        game.rocks := [still_rock(640.0, 400.0, rock_size.large)]
    when:
        ram_rocks(mutable game)
    then:
        lost = (not game.flying)
        coming_back = game.coming_back
        broken = (game.rocks.count() == 2)
        scored = (game.score == 25)


-- A ship whose guard has run out is exposed.
test a_ship_past_its_guard_is_exposed
        covers ram_rocks > exposed'2lt:
    given:
        mutable game = flying()
        game.ship.guarded := -1.0
        game.rocks := [still_rock(640.0, 400.0, rock_size.small)]
    when:
        ram_rocks(mutable game)
    then:
        lost = (not game.flying)


-- No rock can hurt a ship that is not in the field.
test no_rock_hurts_a_ship_not_in_the_field
        covers ram_rocks > safe'1:
    given:
        mutable game = flying()
        game.flying := false
        game.rocks := [still_rock(640.0, 400.0, rock_size.large)]
    when:
        ram_rocks(mutable game)
    then:
        whole = (game.rocks.count() == 1)


-- No rock can hurt a new ship while it is guarded.
test no_rock_hurts_a_guarded_ship
        covers ram_rocks > safe'2:
    given:
        mutable game = flying()
        game.ship.guarded := 1.0
        game.rocks := [still_rock(640.0, 400.0, rock_size.large)]
    when:
        ram_rocks(mutable game)
    then:
        still_flying = game.flying
        whole = (game.rocks.count() == 1)


-- With no rock, nothing crashes.
test with_no_rock_nothing_crashes
        covers crash > no_rock:
    given:
        mutable game = flying()
    when:
        crash(mutable game)
    then:
        still_flying = game.flying


-- A rock clear of a ship that is not in the field stays whole.
test a_rock_stays_whole_without_a_ship
        covers crash > one > clear'1:
    given:
        mutable game = flying()
        game.flying := false
        game.rocks := [still_rock(640.0, 400.0, rock_size.large)]
    when:
        crash(mutable game)
    then:
        whole = (game.rocks.count() == 1)


-- A rock away from the ship stays whole.
test a_rock_away_from_the_ship_stays_whole
        covers crash > one > clear'2:
    given:
        mutable game = flying()
        game.rocks := [still_rock(100.0, 100.0, rock_size.large)]
    when:
        crash(mutable game)
    then:
        whole = (game.rocks.count() == 1)
        still_flying = game.flying


-- A rock on the ship destroys it.
test a_rock_on_the_ship_destroys_it
        covers crash > one > rammed:
    given:
        mutable game = flying()
        game.rocks := [still_rock(650.0, 400.0, rock_size.small)]
    when:
        crash(mutable game)
    then:
        lost = (not game.flying)
        destroyed = game.rocks.is_empty()


-- Only the first rock on the ship destroys it; the second stays whole.
test only_the_first_rock_destroys_the_ship
        covers crash > one'many > clear'1:
    given:
        mutable game = flying()
        game.rocks := [still_rock(640.0, 400.0, rock_size.small), still_rock(645.0, 400.0, rock_size.small)]
    when:
        crash(mutable game)
    then:
        one_left = (game.rocks.count() == 1)
        lost = (not game.flying)


-- Rocks away from the ship stay whole.
test rocks_away_from_the_ship_stay_whole
        covers crash > one'many > clear'2:
    given:
        mutable game = flying()
        game.rocks := [still_rock(100.0, 100.0, rock_size.large), still_rock(900.0, 100.0, rock_size.large)]
    when:
        crash(mutable game)
    then:
        whole = (game.rocks.count() == 2)


-- The second of two rocks is on the ship, and destroys it.
test the_second_rock_destroys_the_ship
        covers crash > one'many > rammed:
    given:
        mutable game = flying()
        game.rocks := [still_rock(100.0, 100.0, rock_size.large), still_rock(640.0, 410.0, rock_size.small)]
    when:
        crash(mutable game)
    then:
        lost = (not game.flying)
        one_left = (game.rocks.count() == 1)
