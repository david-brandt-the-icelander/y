module shatterbelt.game

from standard.random import random
from standard.store import record_failure, store, store_error
from standard.time import clock, duration, instant
from standard.wait import forever
from standard.window import colour, key, window


-- The rules of the belt and of the best ten: what `solo_flight` and `best_ten` work with. None of it holds a
-- capability.
toolbox belt_rules:
    includes:
        facet shatterbelt.game.rules
        facet shatterbelt.game.ranking


-- The window a pilot flies in, and the best ten as this computer keeps them.
public facet devices:
    -- The window's size, in pixels: the field's.
    constants screen:
        width is int32 = 1280
        height is int32 = 800


    -- How long a step of the game is, as the clock counts it: 1/60 s, to the microsecond.
    constants pacing:
        step_time is duration = 16667us


    -- The colours of what is drawn.
    constants palette:
        space is colour = colour(red: 8, green: 10, blue: 20)
        rock is colour = colour(red: 120, green: 112, blue: 102)
        rock_core is colour = colour(red: 86, green: 80, blue: 74)
        crystal is colour = colour(red: 110, green: 176, blue: 255)
        crystal_core is colour = colour(red: 64, green: 120, blue: 210)
        iron is colour = colour(red: 224, green: 112, blue: 74)
        iron_core is colour = colour(red: 48, green: 22, blue: 16)
        ship is colour = colour(red: 230, green: 236, blue: 245)
        shot is colour = colour(red: 255, green: 214, blue: 120)
        text is colour = colour(red: 220, green: 224, blue: 232)
        marked is colour = colour(red: 255, green: 214, blue: 120)
        rapid is colour = colour(red: 255, green: 120, blue: 90)
        spread is colour = colour(red: 120, green: 230, blue: 140)
        shield is colour = colour(red: 120, green: 200, blue: 255)
        drone is colour = colour(red: 255, green: 59, blue: 59)


    ------------------------------------------------------------------------------------------------------------------------
    The game's window, narrowed to what Shatterbelt needs: drawing a frame, reading the keys, and waiting for the next
    frame.

    window: Where the game is drawn and the keys are read, as window.

    clock: What paces the steps, as clock.

    forever: The right to wait for the next frame as long as it takes, as forever.
    ------------------------------------------------------------------------------------------------------------------------
    capability cockpit:
        window is window
        clock is clock
        forever is forever


        ----------------------------------------------------------------------------------------------------------------
        Gives the keys held down now, of those a game reads: the arrows, W, A, S and D, Space and Enter.

        held: The keys held, as list<element_type=key>.
        ----------------------------------------------------------------------------------------------------------------
        operation keys_held(me) returns held:
            return held = me.window.keys_held()


        ----------------------------------------------------------------------------------------------------------------
        Gives the time now, to pace the steps by.

        now: The time now, as instant.
        ----------------------------------------------------------------------------------------------------------------
        operation now(me) returns now:
            return now = me.clock.now()


        ----------------------------------------------------------------------------------------------------------------
        Draws one frame of a game, and waits for the window to show it.

        game: The game to draw, as game.
        ----------------------------------------------------------------------------------------------------------------
        operation show(me, game):
            inject(window = me.window, forever = me.forever):
                draw_game(game)

                region frame_shown is forever because "a hidden window shows no frames, and the game waits until it is shown":
                    window.next_frame()


        ----------------------------------------------------------------------------------------------------------------
        Tells whether the player has closed the window.

        closed: Whether the window was closed, as boolean.
        ----------------------------------------------------------------------------------------------------------------
        operation closed(me) returns closed:
            return closed = me.window.close_requested()


        ----------------------------------------------------------------------------------------------------------------
        Shows the title screen, with how to play and the best ten, until the player presses Space or Enter, or closes
        the window.

        best: The best ten, best first, as list<element_type=kept_score>.

        asked: Whether the player asked for a game; false when the window was closed, as boolean.
        ----------------------------------------------------------------------------------------------------------------
        operation title(me, best) returns asked:
            inject(window = me.window, forever = me.forever):
                while waiting = (not window.close_requested()):
                    if starting = pressed_go(window.keys_pressed()):
                        return asked = true
                    else idle:
                        draw_title(best)

                        region frame_shown is forever because "a hidden window shows no frames, and the title waits until it is shown":
                            window.next_frame()
                else closed_at_once
                return asked = false


        ----------------------------------------------------------------------------------------------------------------
        Shows how a game ended, and where its score stands among the best ten, until the player presses Space or
        Enter, or closes the window.

        ended: What the game ended with, as summary.
        best: The best ten to show, best first, as list<element_type=kept_score>.
        place: Where the game's score is among them, if it is, as optional<value_type=uint32>.
        warning: What went wrong keeping the score, or nothing, as string.

        open: Whether the window is still open, as boolean.
        ----------------------------------------------------------------------------------------------------------------
        operation after(me, ended, best, place, warning) returns open:
            inject(window = me.window, forever = me.forever):
                while waiting = (not window.close_requested()):
                    if going_on = pressed_go(window.keys_pressed()):
                        return open = true
                    else idle:
                        draw_standing(ended, best, place, warning)

                        region frame_shown is forever because "a hidden window shows no frames, and the scores wait until they are shown":
                            window.next_frame()
                else closed_at_once
                return open = false


    ------------------------------------------------------------------------------------------------------------------------
    The best ten as this computer keeps them, and nothing else that is stored.

    kept: The stored scores, as store<schema_type=kept_score>.
    ------------------------------------------------------------------------------------------------------------------------
    capability best_ten_store:
        kept is store<schema_type=kept_score>


        ----------------------------------------------------------------------------------------------------------------
        Reads the kept scores, best first.

        scores: The kept scores, as list<element_type=kept_score>.

        fails best_ten_error.unreadable: A kept score could not be read.
        ----------------------------------------------------------------------------------------------------------------
        operation read(me) returns scores fails best_ten_error:
            mutable found = list.new()

            for record in me.kept.read_all():
                conditional stored = record:
                    condition stored.readable = (stored == result.ok):
                        found.push(stored.value)
                    else stored.unreadable:
                        fail best_ten_error.unreadable(failure: stored.failure)
            else nothing_kept
            return scores = found.sorted()


        ----------------------------------------------------------------------------------------------------------------
        Keeps these scores, each under its place, and saves them.

        scores: The scores to keep, best first, as list<element_type=kept_score>.

        fails best_ten_error.unwritable: The scores could not be saved.
        ----------------------------------------------------------------------------------------------------------------
        operation write(me, scores) fails best_ten_error:
            for one in scores:
                me.kept.put(one)
            else none_to_keep

            conditional saved = me.kept.save():
                condition saved.done = (saved == result.ok):
                    return
                else saved.failed:
                    fail best_ten_error.unwritable(error: saved.failure())


-- What the cockpit draws: the capability's own code, which holds the window.
facet drawing:
    ------------------------------------------------------------------------------------------------------------------------
    Whether Space or Enter is among the keys pressed: what starts a game, and goes back to the title screen.

    pressed: The keys pressed, as list<element_type=key>.

    go: Whether one of them is Space or Enter, as boolean.
    ------------------------------------------------------------------------------------------------------------------------
    function pressed_go(pressed) returns go:
        return go = (pressed.contains(key.space) or pressed.contains(key.enter))


    ------------------------------------------------------------------------------------------------------------------------
    Draws a game: the rock, the shots, the ship while it is in the field, the score, the wave and the ships left, and
    the blink bar.

    game: The game, as game.

    window: Where it is drawn, as window.
    ------------------------------------------------------------------------------------------------------------------------
    function draw_game(game, injected window):
        window.clear(palette.space)
        draw_rocks(game.rocks)
        draw_pods(game.pods)
        draw_drones(game.drones)
        draw_shots(game.shots)
        draw_zaps(game.zaps)
        window.write(text: "Score {game.score}   Wave {game.wave}   Ships {game.spare}", x: 16, y: 32, size: 28, colour: palette.text)
        draw_blink_bar(game)
        draw_ship_if_shown(game)


    ------------------------------------------------------------------------------------------------------------------------
    Draws a bar under the score when the ship can blink.

    game: The game, as game.

    window: Where it is drawn, as window.
    ------------------------------------------------------------------------------------------------------------------------
    function draw_blink_bar(game, injected window):
        if ready = (game.flying and (game.blink_steps == 0)):
            window.fill(x: 16, y: 44, width: 120, height: 6, colour: palette.marked)
        else charging:
            return


    ------------------------------------------------------------------------------------------------------------------------
    Draws every rock.

    rocks: The rocks, as list<element_type=rock>.

    window: Where they are drawn, as window.
    ------------------------------------------------------------------------------------------------------------------------
    function draw_rocks(rocks, injected window):
        for one in rocks:
            draw_rock(one)
        else no_rock


    ------------------------------------------------------------------------------------------------------------------------
    Draws every shot: a small dot.

    shots: The shots, as list<element_type=shot>.

    window: Where they are drawn, as window.
    ------------------------------------------------------------------------------------------------------------------------
    function draw_shots(shots, injected window):
        for one in shots:
            window.circle(x: one.at.x.to_int32_nearest(), y: one.at.y.to_int32_nearest(), radius: 2, colour: palette.shot)
        else no_shots


    ------------------------------------------------------------------------------------------------------------------------
    Draws the ship, while it is in the field and not blinked out.

    game: The game, as game.

    window: Where it is drawn, as window.
    ------------------------------------------------------------------------------------------------------------------------
    function draw_ship_if_shown(game, injected window):
        if aboard = (game.flying and shown_now(game.ship)):
            draw_ship(game.ship)
            draw_shield(game)
        else unseen:
            return


    ------------------------------------------------------------------------------------------------------------------------
    Draws a line under the ship, in the shield's colour, while it has a shield.

    game: The game, as game.

    window: Where it is drawn, as window.
    ------------------------------------------------------------------------------------------------------------------------
    function draw_shield(game, injected window):
        if ringed = game.shielded:
            x = game.ship.at.x.to_int32_nearest()
            y = game.ship.at.y.to_int32_nearest()
            window.line(from_x: x - 20, from_y: y + 20, to_x: x + 20, to_y: y + 20, thickness: 2, colour: palette.shield)
        else bare:
            return


    ------------------------------------------------------------------------------------------------------------------------
    Draws every drone: a red disc of its size.

    crossing: The drones, as list<element_type=drone>.

    window: Where they are drawn, as window.
    ------------------------------------------------------------------------------------------------------------------------
    function draw_drones(crossing, injected window):
        for one in crossing:
            window.circle(x: one.at.x.to_int32_nearest(), y: one.at.y.to_int32_nearest(), radius: kind_of_drone(one.hunter).radius.to_int32_nearest(), colour: palette.drone)
        else no_drone


    ------------------------------------------------------------------------------------------------------------------------
    Draws every drone's shot: a red dot.

    zaps: The shots, as list<element_type=shot>.

    window: Where they are drawn, as window.
    ------------------------------------------------------------------------------------------------------------------------
    function draw_zaps(zaps, injected window):
        for one in zaps:
            window.circle(x: one.at.x.to_int32_nearest(), y: one.at.y.to_int32_nearest(), radius: 3, colour: palette.drone)
        else no_zap


    ------------------------------------------------------------------------------------------------------------------------
    Draws every pod: a disc in the colour of what it holds.

    pods: The pods, as list<element_type=pod>.

    window: Where they are drawn, as window.
    ------------------------------------------------------------------------------------------------------------------------
    function draw_pods(pods, injected window):
        for one in pods:
            window.circle(x: one.at.x.to_int32_nearest(), y: one.at.y.to_int32_nearest(), radius: 9, colour: pod_colour(one.holds))
        else no_pod


    ------------------------------------------------------------------------------------------------------------------------
    The colour of a pod, by what it holds.

    holds: What it holds, as pod_kind.

    colour: Its colour, as colour.
    ------------------------------------------------------------------------------------------------------------------------
    function pod_colour(holds) returns colour:
        if rapid = (holds == pod_kind.rapid):
            return colour = palette.rapid
        else not_rapid:
            if spread = (holds == pod_kind.spread):
                return colour = palette.spread
            else shield:
                return colour = palette.shield


    ------------------------------------------------------------------------------------------------------------------------
    Draws a rock: a disc of its size, with a darker core; crystal is blue, and iron is rust with a crack once hit.

    rock: The rock, as rock.

    window: Where it is drawn, as window.
    ------------------------------------------------------------------------------------------------------------------------
    function draw_rock(rock, injected window):
        radius = kind_of(rock.size).radius.to_int32_nearest()
        x = rock.at.x.to_int32_nearest()
        y = rock.at.y.to_int32_nearest()

        if blue = (rock.made_of == material.crystal):
            window.circle(x: x, y: y, radius: radius, colour: palette.crystal)
            window.circle(x: x, y: y, radius: radius - 4, colour: palette.crystal_core)
        else not_blue:
            if rust = (rock.made_of == material.iron):
                window.circle(x: x, y: y, radius: radius, colour: palette.iron)
                window.circle(x: x, y: y, radius: radius - 4, colour: palette.iron_core)
                draw_crack(rock, x, y, radius)
            else grey:
                window.circle(x: x, y: y, radius: radius, colour: palette.rock)
                window.circle(x: x, y: y, radius: radius - 4, colour: palette.rock_core)


    ------------------------------------------------------------------------------------------------------------------------
    Draws a crack across an iron rock that has been hit and not yet broken.

    rock: The rock, as rock.
    x: Its centre across, as int32.
    y: Its centre down, as int32.
    radius: Its radius, as int32.

    window: Where it is drawn, as window.
    ------------------------------------------------------------------------------------------------------------------------
    function draw_crack(rock, x, y, radius, injected window):
        taken = belt.iron_hits - rock.hits_left.min(belt.iron_hits)

        if whole = (taken == 0):
            return
        else cracked:
            window.line(from_x: x - radius, from_y: y - radius / 2, to_x: x + radius / 2, to_y: y + radius, thickness: 2, colour: palette.iron)


    ------------------------------------------------------------------------------------------------------------------------
    Draws the ship: a triangle pointing the way it heads.

    ship: The ship, as ship.

    window: Where it is drawn, as window.
    ------------------------------------------------------------------------------------------------------------------------
    function draw_ship(ship, injected window):
        across = vector(x: 0.0 - ship.heading.y, y: ship.heading.x)
        nose = plus(ship.at, scaled(ship.heading, 18.0))
        back = plus(ship.at, scaled(ship.heading, -12.0))
        left = plus(back, scaled(across, -11.0))
        right = plus(back, scaled(across, 11.0))
        edge(nose, left)
        edge(left, right)
        edge(right, nose)


    ------------------------------------------------------------------------------------------------------------------------
    Draws one edge of the ship.

    from: Where it starts, as vector.
    to: Where it ends, as vector.

    window: Where it is drawn, as window.
    ------------------------------------------------------------------------------------------------------------------------
    function edge(from, to, injected window):
        window.line(from_x: from.x.to_int32_nearest(), from_y: from.y.to_int32_nearest(), to_x: to.x.to_int32_nearest(), to_y: to.y.to_int32_nearest(), thickness: 2, colour: palette.ship)


    ------------------------------------------------------------------------------------------------------------------------
    Whether a ship is drawn in this frame: a guarded ship blinks, four times a second.

    ship: The ship, as ship.

    shown: Whether it is drawn, as boolean.
    ------------------------------------------------------------------------------------------------------------------------
    function shown_now(ship) returns shown:
        if guarded = (ship.guarded > 0.0):
            return shown = ((ship.guarded * 8.0).to_int32_nearest() % 2 == 0)
        else unguarded:
            return shown = true


    ------------------------------------------------------------------------------------------------------------------------
    Draws the title screen: the name, how to play, and the best ten.

    best: The best ten, best first, as list<element_type=kept_score>.

    window: Where it is drawn, as window.
    ------------------------------------------------------------------------------------------------------------------------
    function draw_title(best, injected window):
        window.clear(palette.space)
        window.write(text: "SHATTERBELT", x: 460, y: 160, size: 64, colour: palette.text)
        window.write(text: "Left and Right, or A and D, turn. Up or W thrusts. Space fires.", x: 300, y: 230, size: 26, colour: palette.text)
        window.write(text: "Press Space or Enter to launch.", x: 470, y: 280, size: 26, colour: palette.marked)
        draw_best(best, optional.none, 360)


    ------------------------------------------------------------------------------------------------------------------------
    Draws how a game ended, and the best ten with its score marked.

    ended: What the game ended with, as summary.
    best: The best ten to show, best first, as list<element_type=kept_score>.
    place: Where the game's score is among them, if it is, as optional<value_type=uint32>.
    warning: What went wrong keeping the score, or nothing, as string.

    window: Where it is drawn, as window.
    ------------------------------------------------------------------------------------------------------------------------
    function draw_standing(ended, best, place, warning, injected window):
        window.clear(palette.space)
        window.write(text: "GAME OVER", x: 500, y: 160, size: 56, colour: palette.text)
        window.write(text: "Score {ended.score}, in wave {ended.wave}. Press Space or Enter.", x: 400, y: 220, size: 28, colour: palette.text)
        window.write(text: warning, x: 400, y: 260, size: 24, colour: palette.marked)
        draw_best(best, place, 320)


    ------------------------------------------------------------------------------------------------------------------------
    Draws the best ten, one line each, from a height down, marking one place.

    best: The best ten, best first, as list<element_type=kept_score>.
    place: The place to mark, if any, as optional<value_type=uint32>.
    top: The height of the first line, in pixels from the top, as int32.

    window: Where it is drawn, as window.
    ------------------------------------------------------------------------------------------------------------------------
    function draw_best(best, place, top, injected window):
        mutable y = top

        for one in best:
            window.write(text: "{one.place}.  {one.score}   wave {one.wave}", x: 540, y: y, size: 26, colour: shade_of(one, place))
            y := y + 32
        else none_kept


    ------------------------------------------------------------------------------------------------------------------------
    The colour a line of the best ten is written in: the place just won stands out.

    one: The kept score, as kept_score.
    place: The place just won, if any, as optional<value_type=uint32>.

    shade: The colour, as colour.
    ------------------------------------------------------------------------------------------------------------------------
    function shade_of(one, place) returns shade:
        if won = (place == optional.some(one.place)):
            return shade = palette.marked
        else others:
            return shade = palette.text


-- The rules of the belt: how a ship handles, how rock moves and breaks, and how waves, ships and points go.
public facet rules:
    -- The field the game is flown in, in pixels.
    constants field:
        width is float64 = 1280.0
        height is float64 = 800.0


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


    -- How a ship blinks.
    constants jumping:
        -- How far ahead a blink puts the ship, in pixels.
        distance is float64 = 230.0

        -- How many steps a blink takes to recharge: 3 s.
        recharge is uint32 = 180

        -- How long nothing can hurt the ship after a blink, in seconds.
        guard is float64 = 0.5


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


    -- How hits in quick succession are worth more.
    constants streaking:
        -- The most steps between two hits of a streak: 1.6 s.
        window is uint32 = 96

        -- How many hits raise the multiplier by one.
        hits_a_level is uint32 = 5


    -- How a pilot's ships go.
    constants lives:
        -- The ships a game starts with.
        ships is uint32 = 3

        -- How long a lost ship takes to come back, in seconds.
        back_after is float64 = 2.0

        -- How long nothing can hurt a new ship, in seconds.
        guarded_for is float64 = 3.0

        -- The points that earn another ship.
        extra_every is uint32 = 10000


    -- The sizes of rock.
    constants rock_size:
        large = "large"
        medium = "medium"
        small = "small"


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


    -- What rock is made of.
    constants material:
        stone = "stone"
        crystal = "crystal"
        iron = "iron"


    -- A point or a velocity in the field: in pixels, or in pixels a second, x to the right and y down.
    structure vector:
        x is float64
        y is float64


    -- What a size of rock is like.
    structure rock_kind:
        -- How far from its centre it is hit, in pixels.
        radius is float64

        -- What breaking it is worth.
        worth is uint32

        -- How fast its pieces fly at the least, in pixels a second.
        speed is float64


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


    -- What a drone is like: how big, how fast, what it is worth, and how many steps it waits between two shots.
    structure drone_kind:
        radius is float64
        speed is float64
        worth is uint32
        reload is uint32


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


    -- What the pilot holds down in a step.
    structure controls:
        left is boolean
        right is boolean
        thrust is boolean
        fire is boolean
        blink is boolean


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
    A new ship: at the centre, still, pointing up, and guarded.

    made: The ship, as ship.
    ------------------------------------------------------------------------------------------------------------------------
    function new_ship() returns made:
        return made = ship(
            at: vector(x: field.width / 2.0, y: field.height / 2.0),
            velocity: vector(x: 0.0, y: 0.0),
            heading: vector(x: 0.0, y: -1.0),
            guarded: lives.guarded_for,
        )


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
    Moves the shots and the rock a step on, across edges that wrap; shots whose time is up are gone.

    game: The game, which changes, as game.
    ------------------------------------------------------------------------------------------------------------------------
    function drift(mutable game):
        game.shots := flown(game.shots)
        game.rocks := drifted(game.rocks)
        game.pods := pods_on(game.pods)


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
    Scores a hit: it goes on the streak if it came within 1.6 s of the last, and starts a new one otherwise, and its
    worth is multiplied by what the streak has reached.

    game: The game, which changes, as game.
    worth: What the hit is worth alone, as uint32.
    ------------------------------------------------------------------------------------------------------------------------
    function score_hit(mutable game, worth):
        if going_on = (game.since_hit <= streaking.window):
            game.streak := game.streak + 1
        else ended:
            game.streak := 1
        game.since_hit := 0
        game.score := game.score + worth * multiplier(game.streak)


    ------------------------------------------------------------------------------------------------------------------------
    What a streak multiplies a hit's worth by: one more for every five hits, up to four.

    streak: The hits in the streak, as uint32.

    times: The multiplier, as uint32.
    ------------------------------------------------------------------------------------------------------------------------
    function multiplier(streak) returns times:
        if fourth = (streak > 3 * streaking.hits_a_level):
            return times = 4
        else below_fourth:
            if third = (streak > 2 * streaking.hits_a_level):
                return times = 3
            else below_third:
                if second = (streak > streaking.hits_a_level):
                    return times = 2
                else first:
                    return times = 1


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
    Earns another ship for every 10,000 points.

    game: The game, which changes, as game.
    ------------------------------------------------------------------------------------------------------------------------
    function award_ships(mutable game):
        if earned = (game.score >= game.next_extra):
            game.spare := game.spare + 1
            game.next_extra := game.next_extra + lives.extra_every
        else not_yet:
            return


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


    ------------------------------------------------------------------------------------------------------------------------
    Whether something can hurt the ship: it is in the field and no longer guarded.

    game: The game, as game.

    open: Whether it can, as boolean.
    ------------------------------------------------------------------------------------------------------------------------
    function exposed(game) returns open:
        return open = (game.flying and (game.ship.guarded <= 0.0))


    ------------------------------------------------------------------------------------------------------------------------
    Hurts the ship: a shield takes the hit and is gone, and nothing hurts the ship for 1 s; without one, the ship is
    lost.

    game: The game, which changes, as game.
    ------------------------------------------------------------------------------------------------------------------------
    function hurt(mutable game):
        if shielded = game.shielded:
            game.shielded := false
            game.ship.guarded := pods.shield_guard
        else bare:
            lose_ship(mutable game)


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


    ------------------------------------------------------------------------------------------------------------------------
    Takes the ship out of the field, ending its streak: another comes back 2 s later if one is left, and otherwise the
    game is over.

    game: The game, which changes, as game.
    ------------------------------------------------------------------------------------------------------------------------
    function lose_ship(mutable game):
        game.flying := false
        game.streak := 0
        game.gun := gun.plain
        game.power_steps := 0
        game.shielded := false

        if spare_left = (game.spare > 0):
            game.spare := game.spare - 1
            game.coming_back := true
            game.back_in := lives.back_after
        else last:
            game.over := true


    ------------------------------------------------------------------------------------------------------------------------
    Brings a lost ship back at the centre, when it is due.

    game: The game, which changes, as game.
    ------------------------------------------------------------------------------------------------------------------------
    function bring_back(mutable game):
        if returning = game.coming_back:
            game.back_in := game.back_in - handling.step

            if due = (game.back_in <= 0.0):
                game.coming_back := false
                game.flying := true
                game.ship := new_ship()
            else not_yet:
                return
        else in_the_field:
            return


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
    A point in the field: one past an edge comes back at the opposite one.

    point: The point, as vector.

    inside: The point in the field, as vector.
    ------------------------------------------------------------------------------------------------------------------------
    function wrapped(point) returns inside:
        return inside = vector(x: wrapped_across(point.x, field.width), y: wrapped_across(point.y, field.height))


    ------------------------------------------------------------------------------------------------------------------------
    A position along one side of the field, wrapped into it.

    value: The position, as float64.
    size: The side's length, as float64.

    inside: The position from 0 up to the side's length, as float64.
    ------------------------------------------------------------------------------------------------------------------------
    function wrapped_across(value, size) returns inside:
        conditional beyond = value:
            condition beyond.before = (beyond < 0.0):
                return inside = beyond + size
            condition beyond.after = (beyond >= size):
                return inside = beyond - size
            else beyond.within:
                return inside = beyond


    ------------------------------------------------------------------------------------------------------------------------
    The sum of two vectors.

    a: One, as vector.
    b: The other, as vector.

    sum: Their sum, as vector.
    ------------------------------------------------------------------------------------------------------------------------
    function plus(a, b) returns sum:
        return sum = vector(x: a.x + b.x, y: a.y + b.y)


    ------------------------------------------------------------------------------------------------------------------------
    A vector multiplied by a number.

    v: The vector, as vector.
    by: The number, as float64.

    product: The vector, that many times as long, as vector.
    ------------------------------------------------------------------------------------------------------------------------
    function scaled(v, by) returns product:
        return product = vector(x: v.x * by, y: v.y * by)


    ------------------------------------------------------------------------------------------------------------------------
    How long a vector is.

    v: The vector, as vector.

    size: Its length, as float64.
    ------------------------------------------------------------------------------------------------------------------------
    function length(v) returns size:
        return size = (v.x * v.x + v.y * v.y).square_root()


    ------------------------------------------------------------------------------------------------------------------------
    A vector of length 1, the same way as one that is longer than nothing.

    v: The vector, as vector.

    one: The vector of length 1, as vector.
    ------------------------------------------------------------------------------------------------------------------------
    function unit(v) returns one:
        return one = scaled(v, 1.0 / length(v))


    ------------------------------------------------------------------------------------------------------------------------
    The distance between two points, straight across the field.

    a: One, as vector.
    b: The other, as vector.

    apart: The distance, in pixels, as float64.
    ------------------------------------------------------------------------------------------------------------------------
    function distance(a, b) returns apart:
        return apart = length(vector(x: a.x - b.x, y: a.y - b.y))


-- Flying one game alone.
public facet flight:
    -- What a game ended with.
    structure summary:
        -- The points scored.
        score is uint32

        -- The wave the game reached.
        wave is uint32


    -- Why a game ended before its last ship was lost.
    type flight_end:
        case window_closed


    -- A game just started, and the player who now flies it.
    structure launched:
        -- The new game.
        game is game

        -- The player, now its pilot.
        pilot is acting<role=player.pilot>


    ------------------------------------------------------------------------------------------------------------------------
    Starts a game alone, from a new seed: wave 1 comes 1.5 s later, with three ships and no score.

    onlooker: The player, at the title screen, as acting<role=player.onlooker>.
    random: Where the seed comes from, as random.

    started: The new game and its pilot, as launched.
    ------------------------------------------------------------------------------------------------------------------------
    function launch(injected onlooker, injected random) returns started:
        seed = random.index_below(2147483646).to_uint64() + 1
        return started = launched(game: new_game(seed), pilot: onlooker.turned_into(player.pilot))


    ------------------------------------------------------------------------------------------------------------------------
    Flies a game, a step of 1/60 s at a time, each step drawn, until every ship is lost.

    game: The game, which changes, as game.

    pilot: The player flying it, as acting<role=player.pilot>.
    cockpit: Where it is drawn and the keys are read, as cockpit.

    ended: What the game ended with, as summary.

    fails flight_end.window_closed: The window was closed during the game.
    ------------------------------------------------------------------------------------------------------------------------
    function fly(mutable game, injected pilot, injected cockpit) returns ended fails flight_end:
        mutable last_step = cockpit.now()

        while going = (not game.over):
            if closed = cockpit.closed():
                fail flight_end.window_closed
            else open:
                held = controls_from(cockpit.keys_held())
                last_step := catch_up(mutable game, held, last_step, cockpit.now())
                cockpit.show(game)
        else over_already
        return ended = summary(score: game.score, wave: game.wave)


    ------------------------------------------------------------------------------------------------------------------------
    Moves a game on one step for each step time that has passed since its last step, so that a slow frame does not
    slow the game.

    game: The game, which changes, as game.
    held: What the pilot holds down, as controls.
    last_step: When the game last stepped, as instant.
    now: The time now, as instant.

    stepped: When the game last stepped once it has caught up, as instant.
    ------------------------------------------------------------------------------------------------------------------------
    function catch_up(mutable game, held, last_step, now) returns stepped:
        mutable step = last_step

        while due = ((not game.over) and (now - step >= pacing.step_time)):
            advance(mutable game, held)
            step := step + pacing.step_time
        else not_due
        return stepped = step


-- The best ten, as this computer keeps them.
public facet scores:
    -- A score as kept, version 1.
    schema kept_score v1:
        key place is uint32
        score is uint32
        wave is uint32


    -- Why the best ten could not be used.
    type best_ten_error:
        case unreadable(failure is record_failure)
        case unwritable(error is store_error)


    -- The best ten after a game, and where the game's score is among them.
    structure standing:
        -- The best ten, best first.
        best is list<element_type=kept_score>

        -- Where the game's score is among them, if it was kept.
        place is optional<value_type=uint32>


    ------------------------------------------------------------------------------------------------------------------------
    Reads the best ten, best first, to show on the title screen.

    onlooker: The player, at the title screen, as acting<role=player.onlooker>.
    store: The kept scores, as best_ten_store.

    best: The best ten, best first, as list<element_type=kept_score>.

    fails best_ten_error.unreadable: A kept score could not be read.
    ------------------------------------------------------------------------------------------------------------------------
    function show_best(injected onlooker, injected store) returns best fails best_ten_error:
        return best = store.read() or fail


    ------------------------------------------------------------------------------------------------------------------------
    Keeps a game's score among the best ten, if it is above zero and beats the tenth best, and gives the best ten with
    its place among them.

    ended: What the game ended with, as summary.

    pilot: The player whose game it was, as acting<role=player.pilot>.
    store: The kept scores, as best_ten_store.

    after: The best ten after the game, and the score's place among them, as standing.

    changes: The kept scores, when the game's score is good enough.

    fails best_ten_error.unreadable: A kept score could not be read.
    fails best_ten_error.unwritable: The best ten could not be written.
    ------------------------------------------------------------------------------------------------------------------------
    function keep_score(ended, injected pilot, injected store) returns after fails best_ten_error:
        best = store.read() or fail
        now = placed(best, ended)

        if improved = (now.place != optional.none):
            store.write(now.best) or fail
            return after = now
        else unchanged:
            return after = now


-- Where a score stands among the best ten.
public facet ranking:
    ------------------------------------------------------------------------------------------------------------------------
    The best ten after a game: with its score in its place, if it is above zero and beats the tenth best or fewer
    than ten are kept.

    best: The best ten before the game, best first, as list<element_type=kept_score>.
    ended: What the game ended with, as summary.

    after: The best ten after it, and the score's place among them, as standing.
    ------------------------------------------------------------------------------------------------------------------------
    function placed(best, ended) returns after:
        position = place_among(best, ended.score)

        if kept = ((ended.score > 0) and (position <= 10)):
            return after = standing(best: inserted(best, position, ended), place: optional.some(position))
        else not_kept:
            return after = standing(best: best, place: optional.none)


    ------------------------------------------------------------------------------------------------------------------------
    The place a score would take among the best ten: below every kept score as good or better, so that a tie places
    it below the older one.

    best: The best ten, best first, as list<element_type=kept_score>.
    score: The score, as uint32.

    position: Its place, from 1, as uint32.
    ------------------------------------------------------------------------------------------------------------------------
    function place_among(best, score) returns position:
        mutable place = 1

        for one in best:
            if ahead = (one.score >= score):
                place := place + 1
            else behind:
                continue
        else none_kept
        return position = place


    ------------------------------------------------------------------------------------------------------------------------
    The best ten with a game's score put in at its place: those below move down one, and the eleventh drops out.

    best: The best ten, best first, as list<element_type=kept_score>.
    position: The game's place, as uint32.
    ended: What the game ended with, as summary.

    now: The best ten, best first, as list<element_type=kept_score>.
    ------------------------------------------------------------------------------------------------------------------------
    function inserted(best, position, ended) returns now:
        mutable out = list.new()

        for one in best:
            moved = kept_score(place: moved_down(one.place, position), score: one.score, wave: one.wave)

            if within = (moved.place <= 10):
                out.push(moved)
            else dropped:
                continue
        else none_kept
        out.push(kept_score(place: position, score: ended.score, wave: ended.wave))
        return now = out.sorted()


    ------------------------------------------------------------------------------------------------------------------------
    A kept score's place once a new score is put in: one lower if it is at the new score's place or below.

    place: The kept score's place, as uint32.
    position: The new score's place, as uint32.

    now: Its place after, as uint32.
    ------------------------------------------------------------------------------------------------------------------------
    function moved_down(place, position) returns now:
        if below = (place >= position):
            return now = place + 1
        else above:
            return now = place


-- Playing in a window: the title screen, a game, and its score, one after another until the window is closed. What
-- strings the use cases together at the touchpoint; `main` calls it.
public facet session:
    ------------------------------------------------------------------------------------------------------------------------
    Plays Shatterbelt in a window, one game after another, until the window is closed.

    onlooker: The player, at the title screen, as acting<role=player.onlooker>.
    cockpit: Where the games are drawn and the keys are read, as cockpit.
    store: The kept scores, as best_ten_store.
    random: Where each game's seed comes from, as random.
    ------------------------------------------------------------------------------------------------------------------------
    function play(injected onlooker, injected cockpit, injected store, injected random):
        mutable open = true

        while again = open:
            open := one_round()


    ------------------------------------------------------------------------------------------------------------------------
    The title screen, and a game if the player asks for one.

    onlooker: The player, at the title screen, as acting<role=player.onlooker>.
    cockpit: Where the game is drawn and the keys are read, as cockpit.
    store: The kept scores, as best_ten_store.
    random: Where the game's seed comes from, as random.

    open: Whether the window is still open, as boolean.
    ------------------------------------------------------------------------------------------------------------------------
    function one_round(injected onlooker, injected cockpit, injected store, injected random) returns open:
        best = best_or_nothing()

        if asked = cockpit.title(best):
            return open = one_game()
        else closed:
            return open = false


    ------------------------------------------------------------------------------------------------------------------------
    The best ten for the title screen; none when they could not be read, and games play as usual.

    onlooker: The player, at the title screen, as acting<role=player.onlooker>.
    store: The kept scores, as best_ten_store.

    best: The best ten, best first, as list<element_type=kept_score>.
    ------------------------------------------------------------------------------------------------------------------------
    function best_or_nothing(injected onlooker, injected store) returns best:
        conditional read = show_best():
            condition read.shown = (read == result.ok):
                return best = read.value
            else read.unreadable:
                return best = []


    ------------------------------------------------------------------------------------------------------------------------
    Launches a game, flies it, and keeps its score.

    onlooker: The player, at the title screen, as acting<role=player.onlooker>.
    cockpit: Where the game is drawn and the keys are read, as cockpit.
    store: The kept scores, as best_ten_store.
    random: Where the game's seed comes from, as random.

    open: Whether the window is still open, as boolean.
    ------------------------------------------------------------------------------------------------------------------------
    function one_game(injected onlooker, injected cockpit, injected store, injected random) returns open:
        started = launch()
        mutable game = started.game
        pilot = started.pilot

        inject(pilot = pilot):
            conditional flown = fly(mutable game):
                condition flown.over = (flown == result.ok):
                    return open = afterwards(flown.value)
                else flown.closed:
                    return open = false


    ------------------------------------------------------------------------------------------------------------------------
    Keeps a game's score, and shows where it stands; when the best ten could not be read or written, the score is
    shown alone, and the pilot is told why.

    ended: What the game ended with, as summary.

    pilot: The player whose game it was, as acting<role=player.pilot>.
    cockpit: Where the scores are drawn, as cockpit.
    store: The kept scores, as best_ten_store.

    open: Whether the window is still open, as boolean.
    ------------------------------------------------------------------------------------------------------------------------
    function afterwards(ended, injected pilot, injected cockpit, injected store) returns open:
        conditional kept = keep_score(ended):
            condition kept.done = (kept == result.ok):
                return open = cockpit.after(ended, kept.value.best, kept.value.place, "")
            else kept.failed:
                return open = cockpit.after(ended, [], optional.none, complaint(kept.failure()))


    ------------------------------------------------------------------------------------------------------------------------
    What the pilot is told when the best ten could not be used.

    error: Why, as best_ten_error.

    said: The line to show, as string.
    ------------------------------------------------------------------------------------------------------------------------
    function complaint(error) returns said:
        conditional why = error:
            condition why.unreadable = (why == best_ten_error.unreadable):
                return said = "The best ten could not be read, so your score was not kept."
            else why.unwritable:
                return said = "The best ten could not be saved, so your score will not be there next time."
