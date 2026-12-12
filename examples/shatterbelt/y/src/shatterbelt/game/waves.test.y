from shatterbelt.game.space import geometry.distance, geometry.vector
from shatterbelt.game.state import world.dice, world.game, world.material, world.rock, world.rock_size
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


-- A roll under the wave's share of iron makes iron.
test a_roll_under_the_iron_share_makes_iron
        covers material_of > ferrous:
    when:
        made_of = material_of(0.09, 0.1)
    then:
        iron = (made_of == material.iron)


-- Crystal comes after iron: with a tenth iron, a roll of 0.27 makes crystal.
test crystal_comes_after_iron
        covers material_of > not_ferrous > crystal:
    when:
        made_of = material_of(0.27, 0.1)
    then:
        crystal = (made_of == material.crystal)


-- Waves 1 and 2 have no iron.
test no_iron_before_wave_three
        covers iron_share > early:
    when:
        share = iron_share(2)
    then:
        none = (share == 0.0)


-- Wave 3 is a tenth iron.
test wave_three_is_a_tenth_iron
        covers iron_share > ferrous'eq:
    when:
        share = iron_share(3)
    then:
        a_tenth = (share == 0.1)


-- Each wave after 3 has four hundredths more iron.
test wave_five_is_eighteen_hundredths_iron
        covers iron_share > ferrous'gt:
    when:
        share = iron_share(5)
    then:
        eighteen = (share == 0.18)


-- From wave 8 on, three tenths of the rocks are iron.
test iron_stops_at_three_tenths
        covers iron_share > ferrous'gt:
    when:
        share = iron_share(20)
    then:
        three_tenths = (share == 0.3)


-- A roll under 0.18 makes crystal.
test a_low_roll_makes_crystal
        covers material_of > not_ferrous > crystal:
    when:
        made_of = material_of(0.17, 0.0)
    then:
        crystal = (made_of == material.crystal)


-- A roll of 0.18 or more makes stone.
test a_roll_of_018_makes_stone
        covers material_of > not_ferrous > stone:
    when:
        made_of = material_of(0.18, 0.0)
    then:
        stone = (made_of == material.stone)


-- When the last rock is gone, the next wave is due 2.5 s later.
test a_cleared_wave_brings_the_next
        covers clear_wave > cleared:
    given:
        mutable game = flying()
    when:
        clear_wave(mutable game)
    then:
        due = (game.wave_due and (game.wave_in == 2.5))


-- While rock is left, no wave is due.
test rock_left_no_wave_due
        covers clear_wave > rock_left'1:
    given:
        mutable game = flying()
        game.rocks := [still_rock(100.0, 100.0, rock_size.small)]
    when:
        clear_wave(mutable game)
    then:
        none_due = (not game.wave_due)


-- A wave already on its way is not put off.
test a_wave_on_its_way_is_not_put_off
        covers clear_wave > rock_left'2:
    given:
        mutable game = flying()
        game.wave_due := true
        game.wave_in := 1.0
    when:
        clear_wave(mutable game)
    then:
        as_it_was = (game.wave_in == 1.0)


-- No wave comes while none is due.
test no_wave_comes_while_none_is_due
        covers start_wave_when_due > none_coming:
    given:
        mutable game = flying()
    when:
        start_wave_when_due(mutable game)
    then:
        same_wave = (game.wave == 1)


-- A wave does not come before its time.
test a_wave_does_not_come_early
        covers start_wave_when_due > coming > not_yet:
    given:
        mutable game = new_game(7)
    when:
        start_wave_when_due(mutable game)
    then:
        no_wave = (game.wave == 0)
        nearer = (game.wave_in < 1.5)


-- Wave 1 comes when its time is up exactly, with four large rocks.
test wave_one_comes_on_time
        covers start_wave_when_due > coming > due'eq:
    given:
        mutable game = new_game(7)
        game.wave_in := 0.016666666666666666
    when:
        start_wave_when_due(mutable game)
    then:
        wave_one = (game.wave == 1)
        four_rocks = (game.rocks.count() == 4)
        not_due = (not game.wave_due)


-- A wave whose time is past comes.
test a_late_wave_comes
        covers start_wave_when_due > coming > due'lt:
    given:
        mutable game = new_game(7)
        game.wave_in := 0.01
    when:
        start_wave_when_due(mutable game)
    then:
        wave_one = (game.wave == 1)


-- Each wave has one more large rock than the last, up to fourteen.
test each_wave_has_one_more_rock
        covers rocks_in_wave:
    when:
        first = rocks_in_wave(1)
    then:
        four = (first == 4)
        five_next = (rocks_in_wave(2) == 5)
        fourteen_at_most = (rocks_in_wave(30) == 14)


-- No rocks are made when none are asked for.
test no_new_rocks
        covers new_rocks > none:
    given:
        mutable game = flying()
    when:
        made = new_rocks(mutable game, 0)
    then:
        none = made.is_empty()


-- One new large rock appears at an edge.
test one_new_rock
        covers new_rocks > each:
    given:
        mutable game = flying()
    when:
        made = new_rocks(mutable game, 1)
    then:
        one_large = ((made.count() == 1) and (made[0].size == rock_size.large))
        at_an_edge = ((made[0].at.x == 0.0) or (made[0].at.y == 0.0))


-- New rocks appear clear of the ship.
test new_rocks_are_clear_of_the_ship
        covers new_rocks > each'many:
    given:
        mutable game = flying()
    when:
        made = new_rocks(mutable game, 4)
    then:
        four = (made.count() == 4)
        clear = (distance(made[3].at, game.ship.at) >= 240.0)


-- A low second roll puts the spot on the top edge.
test a_spot_on_the_top_edge
        covers edge_spot > top:
    given:
        mutable game = flying()
        game.dice := dice(state: 1)
    when:
        spot = edge_spot(mutable game)
    then:
        top = (spot.y == 0.0)


-- A second roll of exactly a half puts the spot on the left edge.
test a_half_puts_the_spot_on_the_left
        covers edge_spot > left'eq:
    given:
        mutable game = flying()
        game.dice := dice(state: 112685717)
    when:
        spot = edge_spot(mutable game)
    then:
        left = (spot.x == 0.0)


-- A high second roll puts the spot on the left edge.
test a_spot_on_the_left_edge
        covers edge_spot > left'gt:
    given:
        mutable game = flying()
        game.dice := dice(state: 7)
    when:
        spot = edge_spot(mutable game)
    then:
        left = (spot.x == 0.0)


-- A spot within 240 pixels of the ship moves to the top edge, half the field across.
test a_spot_near_the_ship_moves_across
        covers clear_of > too_close:
    when:
        placed = clear_of(vector(x: 100.0, y: 0.0), vector(x: 100.0, y: 100.0))
    then:
        across = (placed == vector(x: 740.0, y: 0.0))


-- A spot far from the ship stays.
test a_spot_far_from_the_ship_stays
        covers clear_of > far_enough:
    when:
        placed = clear_of(vector(x: 0.0, y: 0.0), vector(x: 640.0, y: 400.0))
    then:
        stays = (placed == vector(x: 0.0, y: 0.0))
