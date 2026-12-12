module shatterbelt.game.drawing

from standard.window import colour, key, window
from shatterbelt.game.drones import raids.kind_of_drone
from shatterbelt.game.ranking import ranking.kept_score
from shatterbelt.game.rocks import breaking.belt, breaking.kind_of
from shatterbelt.game.space import geometry.plus, geometry.scaled, geometry.vector
from shatterbelt.game.state import world.drone, world.game, world.material, world.pod, world.pod_kind, world.rock
from shatterbelt.game.state import world.ship, world.shot, world.summary


-- What is drawn in the window: the field in flight, the title screen and the scores.
public facet drawing:
    -- The window's size, in pixels: the field's.
    constants screen:
        width is int32 = 1280
        height is int32 = 800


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
