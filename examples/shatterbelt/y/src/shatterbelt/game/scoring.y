module shatterbelt.game.scoring

from shatterbelt.game.piloting import steering.handling
from shatterbelt.game.pods import pickups.pods
from shatterbelt.game.space import geometry.field, geometry.vector
from shatterbelt.game.state import world.game, world.gun, world.ship


-- What hits are worth, streaks included, and the ships high scores earn.
public facet scoring:
    -- How hits in quick succession are worth more.
    constants streaking:
        -- The most steps between two hits of a streak: 1.6 s.
        window is uint32 = 96

        -- How many hits raise the multiplier by one.
        hits_a_level is uint32 = 5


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
    Earns another ship for every 10,000 points.

    game: The game, which changes, as game.
    ------------------------------------------------------------------------------------------------------------------------
    function award_ships(mutable game):
        if earned = (game.score >= game.next_extra):
            game.spare := game.spare + 1
            game.next_extra := game.next_extra + lives.extra_every
        else not_yet:
            return


-- How the ship is hurt, lost and brought back.
public facet losing:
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
