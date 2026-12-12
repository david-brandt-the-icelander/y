module shatterbelt.game.step

from shatterbelt.game.drones import raids.drones, raids.fly_drones, raids.ram_drones, raids.shoot_drones, raids.zap_ship
from shatterbelt.game.piloting import blinks.blink, guns.fire, guns.flown, steering.controls, steering.steer
from shatterbelt.game.pods import pickups.collect_pods, pickups.pods_on, pickups.wear_off
from shatterbelt.game.rocks import breaking.belt, breaking.drifted, breaking.ram_rocks, breaking.shoot_rocks
from shatterbelt.game.scoring import losing.bring_back, losing.lives, losing.new_ship
from shatterbelt.game.state import world.dice, world.game, world.gun
from shatterbelt.game.waves import waves.clear_wave, waves.start_wave_when_due


-- The rules of the belt and of the best ten: what `solo_flight` and `best_ten` work with. None of it holds a
-- capability.
toolbox belt_rules:
    includes:
        facet shatterbelt.game.space.geometry
        facet shatterbelt.game.state.world
        facet shatterbelt.game.state.rolling
        facet shatterbelt.game.piloting.steering
        facet shatterbelt.game.piloting.blinks
        facet shatterbelt.game.piloting.guns
        facet shatterbelt.game.pods.pickups
        facet shatterbelt.game.scoring.scoring
        facet shatterbelt.game.scoring.losing
        facet shatterbelt.game.rocks.breaking
        facet shatterbelt.game.drones.raids
        facet shatterbelt.game.waves.waves
        facet shatterbelt.game.step.stepping
        facet shatterbelt.game.ranking.ranking


-- A new game, and what one step does to it, in order.
public facet stepping:
    ------------------------------------------------------------------------------------------------------------------------
    A new game from a seed: wave 1 is 1.5 s away, the ship is at the centre, and two more ships are waiting.

    seed: The seed, from 1 to 2,147,483,646, as uint64.

    started: The game, as game.
    ------------------------------------------------------------------------------------------------------------------------
    function new_game(seed) returns started:
        return started = game(
            seed: seed,
            dice: dice(state: seed),
            ship: new_ship(),
            flying: true,
            spare: lives.ships - 1,
            score: 0,
            next_extra: lives.extra_every,
            wave: 0,
            wave_due: true,
            wave_in: belt.first_delay,
            coming_back: false,
            back_in: 0.0,
            since_shot: 1.0,
            trigger_held: false,
            blink_steps: 0,
            blink_held: false,
            shots: [],
            rocks: [],
            pods: [],
            gun: gun.plain,
            power_steps: 0,
            shielded: false,
            drones: [],
            zaps: [],
            drone_in: drones.shortest_wait + drones.longer_wait,
            streak: 0,
            since_hit: 0,
            over: false,
        )


    ------------------------------------------------------------------------------------------------------------------------
    Moves a game on by one step: the ship handles, fires, blinks and moves; the shots and the rock move; shots break rock,
    rock breaks the ship; and lost ships and new waves come when they are due.

    game: The game, which changes, as game.
    controls: What the pilot holds down in this step, as controls.
    ------------------------------------------------------------------------------------------------------------------------
    function advance(mutable game, controls)
            where playing = (not game.over):
        game.since_hit := game.since_hit + 1
        steer(mutable game, controls)
        fire(mutable game, controls)
        blink(mutable game, controls)
        drift(mutable game)
        fly_drones(mutable game)
        shoot_rocks(mutable game)
        shoot_drones(mutable game)
        ram_rocks(mutable game)
        ram_drones(mutable game)
        zap_ship(mutable game)
        collect_pods(mutable game)
        wear_off(mutable game)
        bring_back(mutable game)
        clear_wave(mutable game)
        start_wave_when_due(mutable game)


    ------------------------------------------------------------------------------------------------------------------------
    Moves the shots and the rock a step on, across edges that wrap; shots whose time is up are gone.

    game: The game, which changes, as game.
    ------------------------------------------------------------------------------------------------------------------------
    function drift(mutable game):
        game.shots := flown(game.shots)
        game.rocks := drifted(game.rocks)
        game.pods := pods_on(game.pods)
