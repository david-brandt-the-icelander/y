module shatterbelt.game.pods

from shatterbelt.game.piloting import steering.handling
from shatterbelt.game.space import geometry.distance, geometry.plus, geometry.scaled, geometry.vector, geometry.wrapped
from shatterbelt.game.state import rolling.random_direction, rolling.rolled, world.game, world.gun, world.material
from shatterbelt.game.state import world.pod, world.pod_kind, world.rock


-- How a pod is dropped, drifts, is collected and wears off.
public facet pickups:
    -- What broken crystal leaves behind.
    constants pods:
        -- The share of broken crystal rocks that leaves a pod.
        drop_share is float64 = 0.22

        -- How far from its centre a pod is collected, in pixels.
        radius is float64 = 13.0

        -- How fast a pod drifts, in pixels a second.
        speed is float64 = 25.0

        -- How many steps a pod lasts: 9 s.
        lasts is uint32 = 540

        -- How many steps rapid fire or spread shot lasts: 10 s.
        power_lasts is uint32 = 600

        -- How long nothing can hurt a ship after its shield takes a hit, in seconds.
        shield_guard is float64 = 1.0


    ------------------------------------------------------------------------------------------------------------------------
    Leaves a pod where a broken crystal rock was, for 22 rolls of the dice in a hundred; other rock leaves none and rolls
    nothing.

    game: The game, which changes, as game.
    rock: The rock broken, as rock.
    ------------------------------------------------------------------------------------------------------------------------
    function drop_pod(mutable game, rock):
        if crystal = (rock.made_of == material.crystal):
            if dropped = (rolled(mutable game) < pods.drop_share):
                dropped_pod = new_pod(mutable game, rock.at)
                game.pods.push(dropped_pod)
            else kept:
                return
        else not_crystal:
            return


    ------------------------------------------------------------------------------------------------------------------------
    A new pod, drifting off from a point in a random direction, and holding what the dice say.

    game: The game, whose dice are rolled, as game.
    at: Where it is, as vector.

    made: The pod, as pod.
    ------------------------------------------------------------------------------------------------------------------------
    function new_pod(mutable game, at) returns made:
        velocity = scaled(random_direction(mutable game), pods.speed)
        holds = pod_kind_of(rolled(mutable game))
        return made = pod(at: at, velocity: velocity, holds: holds, steps_left: pods.lasts)


    ------------------------------------------------------------------------------------------------------------------------
    What a pod holds, from a roll of the dice: rapid fire, spread shot or a shield, a third of the rolls each.

    roll: The roll, from 0 up to 1, as float64.

    holds: What it holds, as pod_kind.
    ------------------------------------------------------------------------------------------------------------------------
    function pod_kind_of(roll) returns holds:
        thirds = roll * 3.0

        if first = (thirds < 1.0):
            return holds = pod_kind.rapid
        else not_first:
            if second = (thirds < 2.0):
                return holds = pod_kind.spread
            else third:
                return holds = pod_kind.shield


    ------------------------------------------------------------------------------------------------------------------------
    Pods a step on, across edges that wrap, without those whose time is up.

    pods: The pods, as list<element_type=pod>.

    lasting: The pods still in the field, as list<element_type=pod>.
    ------------------------------------------------------------------------------------------------------------------------
    function pods_on(pods) returns lasting:
        mutable kept = list.new()

        for one in pods:
            left = one.steps_left.max(1) - 1

            if gone = (left == 0):
                continue
            else drifting:
                kept.push(pod(at: wrapped(plus(one.at, scaled(one.velocity, handling.step))), velocity: one.velocity, holds: one.holds, steps_left: left))
        else no_pod
        return lasting = kept


    ------------------------------------------------------------------------------------------------------------------------
    Collects every pod the ship touches.

    game: The game, which changes, as game.
    ------------------------------------------------------------------------------------------------------------------------
    function collect_pods(mutable game):
        drifting = game.pods
        game.pods := list.new()

        for one in drifting:
            if touched = (game.flying and (distance(game.ship.at, one.at) < pods.radius + handling.ship_radius)):
                take(mutable game, one.holds)
            else missed:
                game.pods.push(one)
        else no_pod


    ------------------------------------------------------------------------------------------------------------------------
    Gives the ship what a pod holds: a shield, or rapid fire or spread shot for 10 s in place of any power it had.

    game: The game, which changes, as game.
    holds: What the pod holds, as pod_kind.
    ------------------------------------------------------------------------------------------------------------------------
    function take(mutable game, holds):
        if shield = (holds == pod_kind.shield):
            game.shielded := true
        else power:
            game.power_steps := pods.power_lasts

            if rapid = (holds == pod_kind.rapid):
                game.gun := gun.rapid
            else spread:
                game.gun := gun.spread


    ------------------------------------------------------------------------------------------------------------------------
    Wears a power down a step: when its 10 s are up, the gun is plain again.

    game: The game, which changes, as game.
    ------------------------------------------------------------------------------------------------------------------------
    function wear_off(mutable game):
        game.power_steps := game.power_steps.max(1) - 1

        if worn = (game.power_steps == 0):
            game.gun := gun.plain
        else lasting:
            return
