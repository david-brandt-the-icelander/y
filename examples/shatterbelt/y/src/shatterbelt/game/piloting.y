module shatterbelt.game.piloting

from standard.window import key
from shatterbelt.game.space import geometry.length, geometry.plus, geometry.scaled, geometry.unit, geometry.vector
from shatterbelt.game.space import geometry.wrapped
from shatterbelt.game.state import world.game, world.gun, world.ship, world.shot


-- What the pilot holds down, and how the ship turns and thrusts.
public facet steering:
    -- How a ship handles, and how it fires. A step is 1/60 s.
    constants handling:
        -- The length of a step, in seconds.
        step is float64 = 0.016666666666666666

        -- The cosine of the turn in one step: 4.4 radians a second, for a step.
        turn_cosine is float64 = 0.9973123159156969

        -- The sine of the turn in one step.
        turn_sine is float64 = 0.07326762260964392

        -- What thrust adds to the speed in a second, in pixels a second.
        thrust is float64 = 340.0

        -- The fastest a ship flies, in pixels a second.
        top_speed is float64 = 430.0

        -- What the speed is multiplied by in a step without thrust: e^(-0.6/60).
        drag is float64 = 0.9900498337491681

        -- How far from its centre a ship is hit, in pixels.
        ship_radius is float64 = 14.0

        -- How fast a shot flies, in pixels a second.
        shot_speed is float64 = 640.0

        -- How long a shot lasts, in seconds.
        shot_life is float64 = 0.95

        -- The least time between two shots of fresh presses, in seconds.
        fresh_fire is float64 = 0.1

        -- The time between two shots while Space is held, in seconds.
        held_fire is float64 = 0.24

        -- The most shots of one ship in flight.
        most_shots is uint32 = 5

        -- The time between two shots while Space is held, with rapid fire, in seconds.
        rapid_fire is float64 = 0.075

        -- The most shots in flight with rapid fire.
        most_rapid_shots is uint32 = 8

        -- The most shots in flight with spread shot.
        most_spread_shots is uint32 = 9

        -- The cosine of the angle between a spread's shots: 0.2 radians.
        spread_cosine is float64 = 0.9800665778412416

        -- The sine of that angle.
        spread_sine is float64 = 0.19866933079506122


    -- What the pilot holds down in a step.
    structure controls:
        left is boolean
        right is boolean
        thrust is boolean
        fire is boolean
        blink is boolean


    ------------------------------------------------------------------------------------------------------------------------
    What the pilot holds down, from the keys held: Left or A, Right or D, Up or W, Space, and Down or S.

    held: The keys held, as list<element_type=key>.

    read: The controls, as controls.
    ------------------------------------------------------------------------------------------------------------------------
    function controls_from(held) returns read:
        return read = controls(
            left: either(held, key.left, key.a),
            right: either(held, key.right, key.d),
            thrust: either(held, key.up, key.w),
            fire: held.contains(key.space),
            blink: either(held, key.down, key.s),
        )


    ------------------------------------------------------------------------------------------------------------------------
    Whether either of two keys is held.

    held: The keys held, as list<element_type=key>.
    one: A key, as key.
    other: Another key, as key.

    down: Whether one of them is held, as boolean.
    ------------------------------------------------------------------------------------------------------------------------
    function either(held, one, other) returns down:
        return down = (held.contains(one) or held.contains(other))


    ------------------------------------------------------------------------------------------------------------------------
    Turns, thrusts and moves the ship, if it is in the field.

    game: The game, which changes, as game.
    controls: What the pilot holds down, as controls.
    ------------------------------------------------------------------------------------------------------------------------
    function steer(mutable game, controls):
        if aboard = game.flying:
            game.ship := handled(game.ship, controls)
        else waiting:
            return


    ------------------------------------------------------------------------------------------------------------------------
    A ship one step on: turned, thrust or slowed, moved across edges that wrap, and a step less guarded.

    before: The ship, as ship.
    controls: What the pilot holds down, as controls.

    moved: The ship a step on, as ship.
    ------------------------------------------------------------------------------------------------------------------------
    function handled(before, controls) returns moved:
        heading = turned_right(turned_left(before.heading, controls.left), controls.right)
        velocity = thrusted(before.velocity, heading, controls.thrust)
        return moved = ship(
            at: wrapped(plus(before.at, scaled(velocity, handling.step))),
            velocity: velocity,
            heading: heading,
            guarded: (before.guarded - handling.step).max(0.0),
        )


    ------------------------------------------------------------------------------------------------------------------------
    A heading turned left by a step's turn, when the pilot turns left.

    heading: The way the ship points, as vector.
    turning: Whether the pilot turns left, as boolean.

    now: The way it points after the step, as vector.
    ------------------------------------------------------------------------------------------------------------------------
    function turned_left(heading, turning) returns now:
        if left = turning:
            c = handling.turn_cosine
            s = handling.turn_sine
            return now = unit(vector(x: heading.x * c + heading.y * s, y: heading.y * c - heading.x * s))
        else straight:
            return now = heading


    ------------------------------------------------------------------------------------------------------------------------
    A heading turned right by a step's turn, when the pilot turns right.

    heading: The way the ship points, as vector.
    turning: Whether the pilot turns right, as boolean.

    now: The way it points after the step, as vector.
    ------------------------------------------------------------------------------------------------------------------------
    function turned_right(heading, turning) returns now:
        if right = turning:
            c = handling.turn_cosine
            s = handling.turn_sine
            return now = unit(vector(x: heading.x * c - heading.y * s, y: heading.y * c + heading.x * s))
        else straight:
            return now = heading


    ------------------------------------------------------------------------------------------------------------------------
    A ship's velocity after a step: thrust adds to it, up to the top speed; without thrust it slows.

    velocity: The velocity, as vector.
    heading: The way the ship points, as vector.
    thrusting: Whether the pilot thrusts, as boolean.

    now: The velocity after the step, as vector.
    ------------------------------------------------------------------------------------------------------------------------
    function thrusted(velocity, heading, thrusting) returns now:
        if pushing = thrusting:
            return now = capped(plus(velocity, scaled(heading, handling.thrust * handling.step)))
        else coasting:
            return now = scaled(velocity, handling.drag)


    ------------------------------------------------------------------------------------------------------------------------
    A velocity no faster than the top speed.

    velocity: The velocity, as vector.

    now: The velocity, slowed to the top speed if it is faster, as vector.
    ------------------------------------------------------------------------------------------------------------------------
    function capped(velocity) returns now:
        speed = length(velocity)

        if too_fast = (speed > handling.top_speed):
            return now = scaled(velocity, handling.top_speed / speed)
        else within:
            return now = velocity


-- How the ship blinks ahead, and recharges.
public facet blinks:
    -- How a ship blinks.
    constants jumping:
        -- How far ahead a blink puts the ship, in pixels.
        distance is float64 = 230.0

        -- How many steps a blink takes to recharge: 3 s.
        recharge is uint32 = 180

        -- How long nothing can hurt the ship after a blink, in seconds.
        guard is float64 = 0.5


    ------------------------------------------------------------------------------------------------------------------------
    Blinks the ship ahead when Down is pressed afresh, the ship is in the field and its blink has recharged; otherwise
    the blink recharges a step.

    game: The game, which changes, as game.
    controls: What the pilot holds down, as controls.
    ------------------------------------------------------------------------------------------------------------------------
    function blink(mutable game, controls):
        if blinking = (controls.blink and (not game.blink_held) and game.flying and (game.blink_steps == 0)):
            game.ship := blinked(game.ship)
            game.blink_steps := jumping.recharge
        else recharging:
            game.blink_steps := game.blink_steps.max(1) - 1
        game.blink_held := controls.blink


    ------------------------------------------------------------------------------------------------------------------------
    A ship blinked: 230 pixels ahead of where it points, across edges that wrap, and guarded for at least 0.5 s.

    before: The ship, as ship.

    moved: The ship, blinked, as ship.
    ------------------------------------------------------------------------------------------------------------------------
    function blinked(before) returns moved:
        return moved = ship(
            at: wrapped(plus(before.at, scaled(before.heading, jumping.distance))),
            velocity: before.velocity,
            heading: before.heading,
            guarded: before.guarded.max(jumping.guard),
        )


-- How the ship fires, and how its shots fly.
public facet guns:
    ------------------------------------------------------------------------------------------------------------------------
    Fires a shot when Space is held and the ship may fire.

    game: The game, which changes, as game.
    controls: What the pilot holds down, as controls.
    ------------------------------------------------------------------------------------------------------------------------
    function fire(mutable game, controls):
        if shooting = (controls.fire and may_shoot(game)):
            game.shots.extend(volley(game.ship, game.gun))
            game.since_shot := 0.0
        else holding_fire:
            game.since_shot := game.since_shot + handling.step
        game.trigger_held := controls.fire


    ------------------------------------------------------------------------------------------------------------------------
    Whether the ship may fire in this step: it is in the field, its next volley keeps it within the most shots its gun
    has in flight, and it has waited long enough since its last.

    game: The game, as game.

    ready: Whether it may, as boolean.
    ------------------------------------------------------------------------------------------------------------------------
    function may_shoot(game) returns ready:
        waited = game.since_shot + handling.step
        room = (game.shots.count() <= most_in_flight(game.gun) - volley_size(game.gun))
        return ready = (game.flying and (waited >= reload_time(game.trigger_held, game.gun)) and room)


    ------------------------------------------------------------------------------------------------------------------------
    How many shots a gun fires at once: three with spread shot, and one otherwise.

    firing: The gun, as gun.

    size: The shots, as uint32.
    ------------------------------------------------------------------------------------------------------------------------
    function volley_size(firing) returns size:
        if three = (firing == gun.spread):
            return size = 3
        else one:
            return size = 1


    ------------------------------------------------------------------------------------------------------------------------
    The most shots a gun has in flight: eight with rapid fire, nine with spread shot, and five otherwise.

    firing: The gun, as gun.

    most: The shots, as uint32.
    ------------------------------------------------------------------------------------------------------------------------
    function most_in_flight(firing) returns most:
        if rapid = (firing == gun.rapid):
            return most = handling.most_rapid_shots
        else not_rapid:
            if spread = (firing == gun.spread):
                return most = handling.most_spread_shots
            else plain:
                return most = handling.most_shots


    ------------------------------------------------------------------------------------------------------------------------
    The shots a ship fires at once: with spread shot one straight ahead and one 0.2 radians to each side, and
    otherwise one straight ahead.

    ship: The ship, as ship.
    firing: The gun, as gun.

    fired: The shots, as list<element_type=shot>.
    ------------------------------------------------------------------------------------------------------------------------
    function volley(ship, firing) returns fired:
        if spread = (firing == gun.spread):
            left = turned_by(ship, handling.spread_cosine, 0.0 - handling.spread_sine)
            right = turned_by(ship, handling.spread_cosine, handling.spread_sine)
            return fired = [shot_from(left), shot_from(ship), shot_from(right)]
        else straight:
            return fired = [shot_from(ship)]


    ------------------------------------------------------------------------------------------------------------------------
    A ship turned by an angle, clockwise on the screen for a positive sine.

    before: The ship, as ship.
    cosine: The angle's cosine, as float64.
    sine: The angle's sine, as float64.

    turned: The ship, pointing the new way, as ship.
    ------------------------------------------------------------------------------------------------------------------------
    function turned_by(before, cosine, sine) returns turned:
        h = before.heading
        return turned = ship(at: before.at, velocity: before.velocity, heading: vector(x: h.x * cosine - h.y * sine, y: h.y * cosine + h.x * sine), guarded: before.guarded)


    ------------------------------------------------------------------------------------------------------------------------
    How long a ship waits between two shots: less for a fresh press than while Space is held, unless it has rapid fire.

    held: Whether Space was held in the step before, as boolean.
    firing: The gun, as gun.

    wait: The time between shots, in seconds, as float64.
    ------------------------------------------------------------------------------------------------------------------------
    function reload_time(held, firing) returns wait:
        if holding = held:
            if rapid = (firing == gun.rapid):
                return wait = handling.rapid_fire
            else steady:
                return wait = handling.held_fire
        else pressed:
            return wait = handling.fresh_fire


    ------------------------------------------------------------------------------------------------------------------------
    A shot fired from a ship: from its nose, forward.

    ship: The ship, as ship.

    fired: The shot, as shot.
    ------------------------------------------------------------------------------------------------------------------------
    function shot_from(ship) returns fired:
        return fired = shot(
            at: plus(ship.at, scaled(ship.heading, handling.ship_radius)),
            velocity: scaled(ship.heading, handling.shot_speed),
            left: handling.shot_life,
        )


    ------------------------------------------------------------------------------------------------------------------------
    Shots a step on, without those whose time is up.

    shots: The shots, as list<element_type=shot>.

    flying: The shots still flying, as list<element_type=shot>.
    ------------------------------------------------------------------------------------------------------------------------
    function flown(shots) returns flying:
        mutable kept = list.new()

        for one in shots:
            moved = shot(at: wrapped(plus(one.at, scaled(one.velocity, handling.step))), velocity: one.velocity, left: one.left - handling.step)

            if spent = (moved.left <= 0.0):
                continue
            else lasting:
                kept.push(moved)
        else no_shots
        return flying = kept
