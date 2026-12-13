-- A new game, and what one step does to it, in order.
component shatterbelt.game.step


import:
    shatterbelt.game:
        drones: drones, fly_drones, ram_drones, shoot_drones, zap_ship
        piloting: blink, controls, fire, flown, steer
        pods: collect_pods, pods_on, wear_off
        rocks: belt, drifted, ram_rocks, shoot_rocks
        scoring: bring_back, lives, new_ship
        state: dice, game, gun
        waves: clear_wave, start_wave_when_due


-- The rules of the belt and of the best ten: what `solo_flight` and `best_ten` work with. None of it holds a
-- capability.
toolbox belt_rules:
    includes:
        component shatterbelt.game.space
        component shatterbelt.game.state
        component shatterbelt.game.piloting
        component shatterbelt.game.pods
        component shatterbelt.game.scoring
        component shatterbelt.game.rocks
        component shatterbelt.game.drones
        component shatterbelt.game.waves
        component shatterbelt.game.step
        component shatterbelt.game.ranking


public:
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


private:
    ------------------------------------------------------------------------------------------------------------------------
    Moves the shots and the rock a step on, across edges that wrap; shots whose time is up are gone.

    game: The game, which changes, as game.
    ------------------------------------------------------------------------------------------------------------------------
    function drift(mutable game):
        game.shots := flown(game.shots)
        game.rocks := drifted(game.rocks)
        game.pods := pods_on(game.pods)
