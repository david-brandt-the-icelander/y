-- Where a score stands among the best ten.
component shatterbelt.game.ranking


import:
    shatterbelt.game:
        state: summary


public:
    -- A score as kept, version 1.
    schema kept_score v1:
        key place is uint32
        score is uint32
        wave is uint32


    -- The best ten after a game, and where the game's score is among them.
    structure standing:
        -- The best ten, best first.
        best is list<element_type=kept_score>

        -- Where the game's score is among them, if it was kept.
        place is optional<value_type=uint32>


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


private:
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
        else none_kept:
            pass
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
        else none_kept:
            pass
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
