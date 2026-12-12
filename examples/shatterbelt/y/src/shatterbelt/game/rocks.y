module shatterbelt.game.rocks

from shatterbelt.game.piloting import steering.handling
from shatterbelt.game.pods import pickups.drop_pod
from shatterbelt.game.scoring import losing.exposed, losing.hurt, scoring.award_ships, scoring.score_hit
from shatterbelt.game.space import geometry.distance, geometry.plus, geometry.scaled, geometry.vector, geometry.wrapped
from shatterbelt.game.state import rolling.random_direction, rolling.rolled, world.game, world.material, world.rock
from shatterbelt.game.state import world.rock_size, world.shot


-- How rock drifts, is hit and breaks into smaller pieces, and what it does to a ship that rams it.
public facet breaking:
    -- How the belt comes.
    constants belt:
        -- How many large rocks wave 1 has.
        first_rocks is uint32 = 4

        -- The most large rocks a wave has.
        most_rocks is uint32 = 14

        -- The least distance from the ship a rock appears at, in pixels.
        clear_distance is float64 = 240.0

        -- How long after launch wave 1 comes, in seconds.
        first_delay is float64 = 1.5

        -- How long after a wave is cleared the next comes, in seconds.
        next_delay is float64 = 2.5

        -- The share of a wave's rocks that is crystal.
        crystal_share is float64 = 0.18

        -- The first wave with iron rock in it.
        iron_from is uint32 = 3

        -- The share of that wave's rocks that is iron, in hundredths.
        iron_first is uint32 = 10

        -- How many hundredths more of each later wave's rocks is iron.
        iron_more is uint32 = 4

        -- The most of a wave's rocks that is iron, in hundredths.
        iron_most is uint32 = 30

        -- The hits that break an iron rock.
        iron_hits is uint32 = 2


    -- What a size of rock is like.
    structure rock_kind:
        -- How far from its centre it is hit, in pixels.
        radius is float64

        -- What breaking it is worth.
        worth is uint32

        -- How fast its pieces fly at the least, in pixels a second.
        speed is float64


    ------------------------------------------------------------------------------------------------------------------------
    Rocks a step on.

    rocks: The rocks, as list<element_type=rock>.

    moved: The rocks moved, as list<element_type=rock>.
    ------------------------------------------------------------------------------------------------------------------------
    function drifted(rocks) returns moved:
        mutable out = list.new()

        for one in rocks:
            out.push(rock(at: wrapped(plus(one.at, scaled(one.velocity, handling.step))), velocity: one.velocity, size: one.size, made_of: one.made_of, hits_left: one.hits_left))
        else no_rock
        return moved = out


    ------------------------------------------------------------------------------------------------------------------------
    Breaks every rock a shot touches, and uses the shots up.

    game: The game, which changes, as game.
    ------------------------------------------------------------------------------------------------------------------------
    function shoot_rocks(mutable game):
        rocks = game.rocks
        game.rocks := list.new()

        for one in rocks:
            if struck = touched_by(game.shots, one):
                game.shots := missing(game.shots, one)
                hit(mutable game, one)
            else missed:
                game.rocks.push(one)
        else no_rock


    ------------------------------------------------------------------------------------------------------------------------
    Hits a rock with a shot: it breaks if that was its last hit, and is otherwise left in the field with a hit fewer to go.

    game: The game, which changes, as game.
    rock: The rock hit, as rock.
    ------------------------------------------------------------------------------------------------------------------------
    function hit(mutable game, rock):
        left = rock.hits_left.max(1) - 1

        if broken = (left == 0):
            break_up(mutable game, rock)
        else dented:
            mutable still = rock
            still.hits_left := left
            game.rocks.push(still)


    ------------------------------------------------------------------------------------------------------------------------
    Whether any of the shots touches a rock.

    shots: The shots, as list<element_type=shot>.
    rock: The rock, as rock.

    touched: Whether one does, as boolean.
    ------------------------------------------------------------------------------------------------------------------------
    function touched_by(shots, rock) returns touched:
        for one in shots:
            if hit = within_reach(one.at, rock, 0.0):
                return touched = true
            else passed:
                continue
        else no_shots
        return touched = false


    ------------------------------------------------------------------------------------------------------------------------
    The shots that do not touch a rock.

    shots: The shots, as list<element_type=shot>.
    rock: The rock, as rock.

    left: The shots that miss it, as list<element_type=shot>.
    ------------------------------------------------------------------------------------------------------------------------
    function missing(shots, rock) returns left:
        mutable kept = list.new()

        for one in shots:
            if hit = within_reach(one.at, rock, 0.0):
                continue
            else passed:
                kept.push(one)
        else no_shots
        return left = kept


    ------------------------------------------------------------------------------------------------------------------------
    Whether a point is within a rock, or within a distance of its edge.

    point: The point, as vector.
    rock: The rock, as rock.
    margin: How far outside its edge still counts, in pixels, as float64.

    inside: Whether the point is that close, as boolean.
    ------------------------------------------------------------------------------------------------------------------------
    function within_reach(point, rock, margin) returns inside:
        return inside = (distance(point, rock.at) < kind_of(rock.size).radius + margin)


    ------------------------------------------------------------------------------------------------------------------------
    Breaks a rock: its worth is scored, and its pieces join the belt.

    game: The game, which changes, as game.
    rock: The rock broken, as rock.
    ------------------------------------------------------------------------------------------------------------------------
    function break_up(mutable game, rock):
        score_hit(mutable game, kind_of(rock.size).worth * worth_times(rock.made_of))
        award_ships(mutable game)
        pieces = pieces_of(mutable game, rock)
        game.rocks.extend(pieces)
        drop_pod(mutable game, rock)


    ------------------------------------------------------------------------------------------------------------------------
    The pieces a broken rock leaves: a large one medium pieces, a medium one small pieces, and a small one nothing.

    game: The game, whose dice are rolled, as game.
    rock: The rock broken, as rock.

    pieces: The pieces, flying off in random directions, as list<element_type=rock>.
    ------------------------------------------------------------------------------------------------------------------------
    function pieces_of(mutable game, rock) returns pieces:
        conditional broken = rock.size:
            condition broken.large = (broken == rock_size.large):
                return pieces = split(mutable game, rock, rock_size.medium)
            condition broken.medium = (broken == rock_size.medium):
                return pieces = split(mutable game, rock, rock_size.small)
            else broken.small:
                return pieces = []


    ------------------------------------------------------------------------------------------------------------------------
    The pieces of a broken rock, a size smaller and of what it was made of: three of crystal, two of anything else.

    game: The game, whose dice are rolled, as game.
    rock: The rock broken, as rock.
    size: The pieces' size, as rock_size.

    pieces: The pieces, as list<element_type=rock>.
    ------------------------------------------------------------------------------------------------------------------------
    function split(mutable game, rock, size) returns pieces:
        first = piece(mutable game, rock.at, size, rock.made_of)
        second = piece(mutable game, rock.at, size, rock.made_of)

        if three = (rock.made_of == material.crystal):
            return pieces = [first, second, piece(mutable game, rock.at, size, rock.made_of)]
        else two:
            return pieces = [first, second]


    ------------------------------------------------------------------------------------------------------------------------
    What rock's worth is multiplied by for what it is made of: crystal is worth double, and iron triple.

    made_of: What the rock is made of, as material.

    times: The multiplier, as uint32.
    ------------------------------------------------------------------------------------------------------------------------
    function worth_times(made_of) returns times:
        if crystal = (made_of == material.crystal):
            return times = 2
        else not_crystal:
            if iron = (made_of == material.iron):
                return times = 3
            else stone:
                return times = 1


    ------------------------------------------------------------------------------------------------------------------------
    The hits a new rock takes to break, for what it is made of: two for iron, one for anything else.

    made_of: What the rock is made of, as material.

    hits: The hits, as uint32.
    ------------------------------------------------------------------------------------------------------------------------
    function hits_for(made_of) returns hits:
        if iron = (made_of == material.iron):
            return hits = belt.iron_hits
        else brittle:
            return hits = 1


    ------------------------------------------------------------------------------------------------------------------------
    A new rock of a size at a point, flying off in a random direction, at up to half again its size's least speed.

    game: The game, whose dice are rolled, as game.
    at: Where the rock is, as vector.
    size: Its size, as rock_size.
    made_of: What it is made of, as material.

    made: The rock, as rock.
    ------------------------------------------------------------------------------------------------------------------------
    function piece(mutable game, at, size, made_of) returns made:
        speed = kind_of(size).speed * (1.0 + 0.5 * rolled(mutable game))
        return made = rock(at: at, velocity: scaled(random_direction(mutable game), speed), size: size, made_of: made_of, hits_left: hits_for(made_of))


    ------------------------------------------------------------------------------------------------------------------------
    What a size of rock is like: large rock is slow, and small rock fast and worth the most.

    size: The size, as rock_size.

    kind: Its radius, worth and speed, as rock_kind.
    ------------------------------------------------------------------------------------------------------------------------
    function kind_of(size) returns kind:
        conditional sized = size:
            condition sized.large = (sized == rock_size.large):
                return kind = rock_kind(radius: 46.0, worth: 25, speed: 40.0)
            condition sized.medium = (sized == rock_size.medium):
                return kind = rock_kind(radius: 24.0, worth: 60, speed: 70.0)
            else sized.small:
                return kind = rock_kind(radius: 12.0, worth: 120, speed: 100.0)


    ------------------------------------------------------------------------------------------------------------------------
    Loses the ship to a rock that touches it, unless it is still guarded.

    game: The game, which changes, as game.
    ------------------------------------------------------------------------------------------------------------------------
    function ram_rocks(mutable game):
        if exposed = (game.flying and (game.ship.guarded <= 0.0)):
            crash(mutable game)
        else safe:
            return


    ------------------------------------------------------------------------------------------------------------------------
    Hurts the ship with the first rock that touches it, which breaks as if shot; a ship its shield has just guarded is
    hurt by no other rock in the same step.

    game: The game, which changes, as game.
    ------------------------------------------------------------------------------------------------------------------------
    function crash(mutable game):
        rocks = game.rocks
        game.rocks := list.new()

        for one in rocks:
            if rammed = (exposed(game) and within_reach(game.ship.at, one, handling.ship_radius)):
                hurt(mutable game)
                break_up(mutable game, one)
            else clear:
                game.rocks.push(one)
        else no_rock
