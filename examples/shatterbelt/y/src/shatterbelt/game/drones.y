module shatterbelt.game.drones

from shatterbelt.game.piloting import guns.flown, steering.handling
from shatterbelt.game.pods import pickups.new_pod
from shatterbelt.game.scoring import losing.exposed, losing.hurt, scoring.award_ships, scoring.score_hit
from shatterbelt.game.space import geometry.distance, geometry.field, geometry.plus, geometry.scaled, geometry.unit
from shatterbelt.game.space import geometry.vector
from shatterbelt.game.state import rolling.random_direction, rolling.rolled, world.drone, world.game, world.shot


-- How drones come, fly, fire and are shot down, and what they do to the ship.
public facet raids:
    -- The drones that cross the field and shoot.
    constants drones:
        -- How far from its centre a large drone is hit, in pixels.
        large_radius is float64 = 20.0

        -- How far from its centre a hunter is hit, in pixels.
        hunter_radius is float64 = 11.0

        -- How fast a large drone crosses, in pixels a second.
        large_speed is float64 = 110.0

        -- How fast a hunter crosses, in pixels a second.
        hunter_speed is float64 = 165.0

        -- What shooting down a large drone is worth.
        large_worth is uint32 = 250

        -- What shooting down a hunter is worth.
        hunter_worth is uint32 = 700

        -- How many steps a large drone waits between two shots: 1.3 s.
        large_reload is uint32 = 78

        -- How many steps a hunter waits between two shots: 1 s.
        hunter_reload is uint32 = 60

        -- How many steps a new drone waits before its first shot: 0.8 s.
        first_shot is uint32 = 48

        -- How fast a drone's shot flies, in pixels a second.
        shot_speed is float64 = 330.0

        -- How long a drone's shot lasts, in seconds.
        shot_life is float64 = 1.8

        -- The first wave a hunter may come in.
        hunter_from is uint32 = 3

        -- The share of that wave's drones that are hunters, in hundredths.
        hunter_first is uint32 = 20

        -- How many hundredths more of each later wave's drones are hunters.
        hunter_more is uint32 = 8

        -- The most of a wave's drones that are hunters, in hundredths.
        hunter_most is uint32 = 70

        -- The share of drones shot down that leave a pod.
        pod_share is float64 = 0.5

        -- The least time a wave waits for a drone, before the pace of later waves, in seconds.
        shortest_wait is float64 = 13.0

        -- How much longer it may wait, in seconds.
        longer_wait is float64 = 9.0

        -- How far beyond its side of the field a drone comes in, in pixels.
        coming_in is float64 = 30.0

        -- How far beyond the other side a drone is gone, in pixels.
        gone_beyond is float64 = 40.0

        -- The widest a hunter misses the ship, as the tangent of the angle, and the narrowest it gets in later waves.
        widest_miss is float64 = 0.45
        narrowest_miss is float64 = 0.06


    -- What a drone is like: how big, how fast, what it is worth, and how many steps it waits between two shots.
    structure drone_kind:
        radius is float64
        speed is float64
        worth is uint32
        reload is uint32


    ------------------------------------------------------------------------------------------------------------------------
    How long a wave waits for its next drone: 13 to 22 s in wave 1, six hundredths less each wave after, down to 0.45 of
    that.

    game: The game, whose dice are rolled, as game.

    wait: The wait, in seconds, as float64.
    ------------------------------------------------------------------------------------------------------------------------
    function drone_wait(mutable game) returns wait:
        sooner = (6 * (game.wave.max(1) - 1)).min(55)
        pace = (100 - sooner).to_float64() / 100.0
        return wait = (drones.shortest_wait + rolled(mutable game) * drones.longer_wait) * pace


    ------------------------------------------------------------------------------------------------------------------------
    The share of a wave's drones that are hunters: none before wave 3, a fifth in wave 3, and eight hundredths more each
    wave after, to at most seven tenths.

    wave: The wave, from 1, as uint32.

    share: The share, from 0 up to 1, as float64.
    ------------------------------------------------------------------------------------------------------------------------
    function hunter_share(wave) returns share:
        if early = (wave < drones.hunter_from):
            return share = 0.0
        else hunting:
            hundredths = (drones.hunter_first + drones.hunter_more * (wave - drones.hunter_from)).min(drones.hunter_most)
            return share = hundredths.to_float64() / 100.0


    ------------------------------------------------------------------------------------------------------------------------
    What a drone is like: a hunter is small, fast, worth 700 and fires every second; a large drone is worth 250 and fires
    every 1.3 s.

    hunter: Whether it is a hunter, as boolean.

    kind: What it is like, as drone_kind.
    ------------------------------------------------------------------------------------------------------------------------
    function kind_of_drone(hunter) returns kind:
        if hunting = hunter:
            return kind = drone_kind(radius: drones.hunter_radius, speed: drones.hunter_speed, worth: drones.hunter_worth, reload: drones.hunter_reload)
        else large:
            return kind = drone_kind(radius: drones.large_radius, speed: drones.large_speed, worth: drones.large_worth, reload: drones.large_reload)


    ------------------------------------------------------------------------------------------------------------------------
    Sends a drone, moves the drones and their shots a step on, and lets the drones fire. A drone flies straight across;
    one past the far side is gone.

    game: The game, which changes, as game.
    ------------------------------------------------------------------------------------------------------------------------
    function fly_drones(mutable game):
        send_drone(mutable game)
        game.zaps := flown(game.zaps)
        crossing = game.drones
        game.drones := list.new()

        for one in crossing:
            moved = drone(at: plus(one.at, scaled(one.velocity, handling.step)), velocity: one.velocity, hunter: one.hunter, fire_steps: one.fire_steps.max(1) - 1)

            if gone = ((moved.at.x < 0.0 - drones.gone_beyond) or (moved.at.x > field.width + drones.gone_beyond)):
                continue
            else across:
                fired = drone_fire(mutable game, moved)
                game.drones.push(fired)
        else no_drone


    ------------------------------------------------------------------------------------------------------------------------
    Sends a drone in from one side when no drone is in the field, a wave's rock is, and the wave has waited long
    enough.

    game: The game, which changes, as game.
    ------------------------------------------------------------------------------------------------------------------------
    function send_drone(mutable game):
        if waiting = (game.drones.is_empty() and (not game.wave_due) and (not game.rocks.is_empty())):
            game.drone_in := game.drone_in - handling.step

            if due = (game.drone_in <= 0.0):
                sent = new_drone(mutable game)
                game.drones.push(sent)
                game.drone_in := drone_wait(mutable game)
            else not_yet:
                return
        else busy:
            return


    ------------------------------------------------------------------------------------------------------------------------
    A new drone, a hunter for the wave's share of rolls, coming in from the left or the right at a random height
    between 15% and 85% of the field's.

    game: The game, whose dice are rolled, as game.

    made: The drone, as drone.
    ------------------------------------------------------------------------------------------------------------------------
    function new_drone(mutable game) returns made:
        hunter = (rolled(mutable game) < hunter_share(game.wave))
        speed = kind_of_drone(hunter).speed
        y = field.height * (0.15 + 0.7 * rolled(mutable game))

        if from_left = (rolled(mutable game) < 0.5):
            return made = drone(at: vector(x: 0.0 - drones.coming_in, y: y), velocity: vector(x: speed, y: 0.0), hunter: hunter, fire_steps: drones.first_shot)
        else from_right:
            return made = drone(at: vector(x: field.width + drones.coming_in, y: y), velocity: vector(x: 0.0 - speed, y: 0.0), hunter: hunter, fire_steps: drones.first_shot)


    ------------------------------------------------------------------------------------------------------------------------
    Lets a drone fire, when it has waited long enough and is over the field: then it waits again.

    game: The game, which changes, as game.
    one: The drone, as drone.

    ready: The drone, as drone.
    ------------------------------------------------------------------------------------------------------------------------
    function drone_fire(mutable game, one) returns ready:
        if firing = ((one.fire_steps == 0) and (one.at.x > 0.0) and (one.at.x < field.width)):
            direction = aim(mutable game, one)
            game.zaps.push(shot(at: one.at, velocity: scaled(direction, drones.shot_speed), left: drones.shot_life))
            mutable reloaded = one
            reloaded.fire_steps := kind_of_drone(one.hunter).reload
            return ready = reloaded
        else holding:
            return ready = one


    ------------------------------------------------------------------------------------------------------------------------
    Which way a drone fires: a hunter at the ship, if it is in the field, missing by up to 0.45 less 0.04 a wave, and at
    least 0.06; otherwise in a random direction. The miss is the tangent of the angle off, since Y has no trigonometry.

    game: The game, whose dice are rolled, as game.
    one: The drone, as drone.

    direction: A vector of length 1, as vector.
    ------------------------------------------------------------------------------------------------------------------------
    function aim(mutable game, one) returns direction:
        if hunting = (one.hunter and game.flying):
            towards = unit(vector(x: game.ship.at.x - one.at.x, y: game.ship.at.y - one.at.y))
            widest = (drones.widest_miss - 0.04 * game.wave.to_float64()).max(drones.narrowest_miss)
            off = (rolled(mutable game) * 2.0 - 1.0) * widest
            return direction = unit(plus(towards, scaled(vector(x: 0.0 - towards.y, y: towards.x), off)))
        else anywhere:
            return direction = random_direction(mutable game)


    ------------------------------------------------------------------------------------------------------------------------
    Shoots down every drone a shot touches, and uses the shots up.

    game: The game, which changes, as game.
    ------------------------------------------------------------------------------------------------------------------------
    function shoot_drones(mutable game):
        crossing = game.drones
        game.drones := list.new()

        for one in crossing:
            reach = kind_of_drone(one.hunter).radius

            if struck = shot_near(game.shots, one.at, reach):
                game.shots := shots_away(game.shots, one.at, reach)
                down(mutable game, one)
            else missed:
                game.drones.push(one)
        else no_drone


    ------------------------------------------------------------------------------------------------------------------------
    Whether any of the shots is near a point.

    shots: The shots, as list<element_type=shot>.
    at: The point, as vector.
    reach: How near, in pixels, as float64.

    near: Whether one is, as boolean.
    ------------------------------------------------------------------------------------------------------------------------
    function shot_near(shots, at, reach) returns near:
        for one in shots:
            if close = (distance(one.at, at) < reach):
                return near = true
            else far:
                continue
        else no_shots
        return near = false


    ------------------------------------------------------------------------------------------------------------------------
    The shots that are not near a point.

    shots: The shots, as list<element_type=shot>.
    at: The point, as vector.
    reach: How near, in pixels, as float64.

    left: The shots further off, as list<element_type=shot>.
    ------------------------------------------------------------------------------------------------------------------------
    function shots_away(shots, at, reach) returns left:
        mutable kept = list.new()

        for one in shots:
            if close = (distance(one.at, at) < reach):
                continue
            else far:
                kept.push(one)
        else no_shots
        return left = kept


    ------------------------------------------------------------------------------------------------------------------------
    Shoots a drone down: its worth is scored, and it leaves a pod for half the rolls of the dice.

    game: The game, which changes, as game.
    one: The drone, as drone.
    ------------------------------------------------------------------------------------------------------------------------
    function down(mutable game, one):
        score_hit(mutable game, kind_of_drone(one.hunter).worth)
        award_ships(mutable game)

        if dropped = (rolled(mutable game) < drones.pod_share):
            left_behind = new_pod(mutable game, one.at)
            game.pods.push(left_behind)
        else kept:
            return


    ------------------------------------------------------------------------------------------------------------------------
    Hurts the ship with every drone that touches it, and downs the drone, as if shot.

    game: The game, which changes, as game.
    ------------------------------------------------------------------------------------------------------------------------
    function ram_drones(mutable game):
        crossing = game.drones
        game.drones := list.new()

        for one in crossing:
            if rammed = (exposed(game) and (distance(game.ship.at, one.at) < kind_of_drone(one.hunter).radius + handling.ship_radius)):
                hurt(mutable game)
                down(mutable game, one)
            else clear:
                game.drones.push(one)
        else no_drone


    ------------------------------------------------------------------------------------------------------------------------
    Hurts the ship with a drone's shot that touches it, which is used up.

    game: The game, which changes, as game.
    ------------------------------------------------------------------------------------------------------------------------
    function zap_ship(mutable game):
        flying = game.zaps
        game.zaps := list.new()

        for one in flying:
            if struck = (exposed(game) and (distance(game.ship.at, one.at) < handling.ship_radius)):
                hurt(mutable game)
            else missed:
                game.zaps.push(one)
        else no_zap
