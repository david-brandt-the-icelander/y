module shatterbelt.game.waves

from shatterbelt.game.drones import raids.drone_wait
from shatterbelt.game.piloting import steering.handling
from shatterbelt.game.rocks import breaking.belt, breaking.piece
from shatterbelt.game.space import geometry.distance, geometry.field, geometry.vector, geometry.wrapped_across
from shatterbelt.game.state import rolling.rolled, world.game, world.material, world.rock, world.rock_size


-- How a wave is cleared, when the next comes, and where its rock appears.
public facet waves:
    ------------------------------------------------------------------------------------------------------------------------
    When no rock is left and no wave is on its way, the next wave is due 2.5 s later.

    game: The game, which changes, as game.
    ------------------------------------------------------------------------------------------------------------------------
    function clear_wave(mutable game):
        if cleared = (game.rocks.is_empty() and (not game.wave_due)):
            game.wave_due := true
            game.wave_in := belt.next_delay
        else rock_left:
            return


    ------------------------------------------------------------------------------------------------------------------------
    Starts the wave on its way, when it is due.

    game: The game, which changes, as game.
    ------------------------------------------------------------------------------------------------------------------------
    function start_wave_when_due(mutable game):
        if coming = game.wave_due:
            game.wave_in := game.wave_in - handling.step

            if due = (game.wave_in <= 0.0):
                game.wave_due := false
                game.wave := game.wave + 1
                made = new_rocks(mutable game, rocks_in_wave(game.wave))
                game.rocks.extend(made)
                game.drone_in := drone_wait(mutable game)
            else not_yet:
                return
        else none_coming:
            return


    ------------------------------------------------------------------------------------------------------------------------
    How many large rocks a wave has: four in wave 1, and one more each wave, up to fourteen.

    wave: The wave, from 1, as uint32.

    count: The large rocks, as uint32.
    ------------------------------------------------------------------------------------------------------------------------
    function rocks_in_wave(wave) returns count:
        return count = (belt.first_rocks + wave - 1).min(belt.most_rocks)


    ------------------------------------------------------------------------------------------------------------------------
    New large rocks at the edges of the field, of stone, crystal or iron for the wave the game is in.

    game: The game, whose dice are rolled, as game.
    count: How many, as uint32.

    made: The rocks, as list<element_type=rock>.
    ------------------------------------------------------------------------------------------------------------------------
    function new_rocks(mutable game, count) returns made:
        mutable out = list.new()

        for each in range(from: 0, below: count):
            spot = edge_spot(mutable game)
            made_of = material_of(rolled(mutable game), iron_share(game.wave))
            out.push(piece(mutable game, clear_of(spot, game.ship.at), rock_size.large, made_of))
        else none
        return made = out


    ------------------------------------------------------------------------------------------------------------------------
    What a wave's rock is made of, from a roll of the dice: iron for the wave's share of rolls, crystal for the next 18
    in a hundred, and stone otherwise.

    roll: The roll, from 0 up to 1, as float64.
    iron: The wave's share of iron, from 0 up to 1, as float64.

    made_of: What the rock is made of, as material.
    ------------------------------------------------------------------------------------------------------------------------
    function material_of(roll, iron) returns made_of:
        if ferrous = (roll < iron):
            return made_of = material.iron
        else not_ferrous:
            if crystal = (roll < iron + belt.crystal_share):
                return made_of = material.crystal
            else stone:
                return made_of = material.stone


    ------------------------------------------------------------------------------------------------------------------------
    The share of a wave's rocks that is iron: none before wave 3, a tenth in wave 3, and four hundredths more each wave
    after, to at most three tenths.

    wave: The wave, from 1, as uint32.

    share: The share, from 0 up to 1, as float64.
    ------------------------------------------------------------------------------------------------------------------------
    function iron_share(wave) returns share:
        if early = (wave < belt.iron_from):
            return share = 0.0
        else ferrous:
            hundredths = (belt.iron_first + belt.iron_more * (wave - belt.iron_from)).min(belt.iron_most)
            return share = hundredths.to_float64() / 100.0


    ------------------------------------------------------------------------------------------------------------------------
    A random point on the top or the left edge of the field.

    game: The game, whose dice are rolled, as game.

    spot: The point, as vector.
    ------------------------------------------------------------------------------------------------------------------------
    function edge_spot(mutable game) returns spot:
        along = rolled(mutable game)

        if top = (rolled(mutable game) < 0.5):
            return spot = vector(x: along * field.width, y: 0.0)
        else left:
            return spot = vector(x: 0.0, y: along * field.height)


    ------------------------------------------------------------------------------------------------------------------------
    A point on an edge where a rock may appear: the one given, unless it is within 240 pixels of the ship; then the
    point on the top edge half the field across from the ship.

    spot: The point, as vector.
    ship: Where the ship is, as vector.

    placed: Where the rock appears, as vector.
    ------------------------------------------------------------------------------------------------------------------------
    function clear_of(spot, ship) returns placed:
        if too_close = (distance(spot, ship) < belt.clear_distance):
            return placed = vector(x: wrapped_across(ship.x + field.width / 2.0, field.width), y: 0.0)
        else far_enough:
            return placed = spot
