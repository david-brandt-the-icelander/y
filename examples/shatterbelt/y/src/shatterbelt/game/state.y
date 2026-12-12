module shatterbelt.game.state

from shatterbelt.game.space import geometry.vector


-- Everything a game holds: the ship, the rock, the shots, the pods and the drones, and the game itself.
public facet world:
    -- The sizes of rock.
    constants rock_size:
        large = "large"
        medium = "medium"
        small = "small"


    -- What rock is made of.
    constants material:
        stone = "stone"
        crystal = "crystal"
        iron = "iron"


    -- What a pod holds.
    constants pod_kind:
        rapid = "rapid"
        spread = "spread"
        shield = "shield"


    -- How the ship's gun fires.
    constants gun:
        plain = "plain"
        rapid = "rapid"
        spread = "spread"


    -- A rock in the belt.
    structure rock:
        at is vector
        velocity is vector
        size is rock_size
        made_of is material
        hits_left is uint32


    -- A shot in flight.
    structure shot:
        at is vector
        velocity is vector

        -- How long it has left, in seconds.
        left is float64


    -- A pod drifting in the field.
    structure pod:
        at is vector
        velocity is vector
        holds is pod_kind

        -- How many steps it lasts yet.
        steps_left is uint32


    -- A drone crossing the field.
    structure drone:
        at is vector
        velocity is vector

        -- Whether it is a hunter, which aims at the ship, or a large drone, which fires in any direction.
        hunter is boolean

        -- How many steps until it may fire: 0 when it may.
        fire_steps is uint32


    -- A ship.
    structure ship:
        at is vector
        velocity is vector

        -- The way it points, as a vector of length 1.
        heading is vector

        -- How long nothing can hurt it yet, in seconds.
        guarded is float64


    -- The game's own source of random numbers: a Park and Miller generator, which gives the same numbers on every
    -- machine.
    structure dice:
        -- Its state, from 1 to 2,147,483,646.
        state is uint64


    -- A game in progress.
    structure game:
        -- The seed the game started from.
        seed is uint64

        -- What draws the belt's random numbers, from the seed.
        dice is dice

        ship is ship

        -- Whether the ship is in the field.
        flying is boolean

        -- The ships left besides the one in the field, or the one coming back.
        spare is uint32

        score is uint32

        -- The score that earns the next ship.
        next_extra is uint32

        -- The wave reached: 0 before the first.
        wave is uint32

        -- Whether a wave is on its way, and how long it takes yet, in seconds.
        wave_due is boolean
        wave_in is float64

        -- Whether a lost ship is coming back, and how long it takes yet, in seconds.
        coming_back is boolean
        back_in is float64

        -- How long since the last shot, in seconds.
        since_shot is float64

        -- Whether Space was held in the step before.
        trigger_held is boolean

        -- How many steps until the ship can blink again: 0 when it can.
        blink_steps is uint32

        -- Whether Down was held in the step before.
        blink_held is boolean

        shots is list<element_type=shot>
        rocks is list<element_type=rock>
        pods is list<element_type=pod>

        -- How the ship's gun fires, and for how many steps yet when it is not plain.
        gun is gun
        power_steps is uint32

        -- Whether the ship has a shield.
        shielded is boolean

        drones is list<element_type=drone>

        -- The drones' shots in flight.
        zaps is list<element_type=shot>

        -- How long until the next drone comes, in seconds, once a wave is in the field and no drone is.
        drone_in is float64

        -- The hits in the current streak: 0 when there is none.
        streak is uint32

        -- How many steps since the last hit.
        since_hit is uint32

        -- Whether every ship is lost.
        over is boolean


    -- What a game ended with.
    structure summary:
        -- The points scored.
        score is uint32

        -- The wave the game reached.
        wave is uint32


-- The game's dice: every random number a game uses comes from them, so a seed gives the same game.
public facet rolling:
    ------------------------------------------------------------------------------------------------------------------------
    Rolls the game's dice: a number from 0 up to 1, and the dice moved on.

    game: The game, whose dice move on, as game.

    value: The number, as float64.
    ------------------------------------------------------------------------------------------------------------------------
    function rolled(mutable game) returns value:
        next = (game.dice.state * 48271) % 2147483647
        game.dice := dice(state: next)
        return value = (next - 1).to_float64() / 2147483646.0


    ------------------------------------------------------------------------------------------------------------------------
    A random direction.

    game: The game, whose dice are rolled, as game.

    direction: A vector of length 1, as vector.
    ------------------------------------------------------------------------------------------------------------------------
    function random_direction(mutable game) returns direction:
        across = rolled(mutable game) * 2.0 - 1.0
        down = (1.0 - across * across).square_root()

        if upward = (rolled(mutable game) < 0.5):
            return direction = vector(x: across, y: 0.0 - down)
        else downward:
            return direction = vector(x: across, y: down)
