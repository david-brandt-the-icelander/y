//! The purpose rules, each broken once in a copy of the Shatterbelt example: the copy must not pass, and the error
//! must be the rule's. The example itself passes; and `fix` keeps identities, carries one over a declared rename,
//! and refuses an edit it cannot read.
use std::fs;
use std::path::{Path, PathBuf};
use y_purpose::{check::check, identity, model::Example};

fn example() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../examples/shatterbelt")
}

fn copy(from: &Path, to: &Path) {
    fs::create_dir_all(to).unwrap();
    for f in fs::read_dir(from).unwrap() {
        let p = f.unwrap().path();
        let t = to.join(p.file_name().unwrap());
        if p.is_dir() {
            copy(&p, &t);
        } else {
            fs::copy(&p, &t).unwrap();
        }
    }
}

/// A copy of the example's `y/src` with each edit `(file, old, new)` applied, in a folder of its own.
fn broken(name: &str, edits: &[(&str, &str, &str)]) -> PathBuf {
    let dir = std::env::temp_dir().join(format!("y-purpose-{}-{name}", std::process::id()));
    let _ = fs::remove_dir_all(&dir);
    copy(&example().join("y/src"), &dir.join("y/src"));
    for (file, old, new) in edits {
        let p = dir.join("y/src").join(file);
        let s = fs::read_to_string(&p).unwrap();
        assert!(s.contains(old), "{file} has no `{old}`");
        fs::write(&p, s.replacen(old, new, 1)).unwrap();
    }
    dir
}

/// The example, broken by the edits, fails with an error of `code` whose message has `says`.
fn refused(name: &str, edits: &[(&str, &str, &str)], code: &str, says: &str) {
    let dir = broken(name, edits);
    let found = check(&Example::load(&dir).unwrap());
    let _ = fs::remove_dir_all(&dir);
    assert!(found.iter().any(|f| f.code == code && f.message.contains(says)), "{name}: wanted {code} `{says}`, found:\n{}", found.iter().map(|f| f.to_string()).collect::<Vec<_>>().join("\n"));
}

const FLYING: &str = "shatterbelt/flying.y";
const STANDING: &str = "shatterbelt/standing.y";
const TOP: &str = "shatterbelt.y";

#[test]
fn the_example_passes() {
    let found = check(&Example::load(&example()).unwrap());
    assert!(found.is_empty(), "{}", found.iter().map(|f| f.to_string()).collect::<Vec<_>>().join("\n"));
}

#[test]
fn p1_a_journey_its_domain_does_not_list() {
    refused("p1", &[(STANDING, "    journeys:\n        beat_my_best\n", "    journeys:\n        fly_alone\n")], "P1", "no journey of it");
}

#[test]
fn p2_a_journey_of_one_stage() {
    refused("p2", &[(FLYING, "        fly uses fly_a_game\n", "")], "P2", "fewer than two stages");
}

#[test]
fn p3_a_use_case_no_journey_uses() {
    refused("p3", &[(STANDING, "        look uses look_up_the_best_ten\n", "        look by player.onlooker\n")], "P3", "look_up_the_best_ten` is used by no current journey");
}

#[test]
fn p4_a_feature_no_use_case_uses() {
    refused(
        "p4",
        &[(STANDING, "        show uses best_ten.show_best\n", "        show by player.onlooker\n"), (STANDING, "        keep uses best_ten.keep_score\n", "        keep by player.pilot\n")],
        "P4",
        "best_ten` is used by no current use case",
    );
}

#[test]
fn p5_a_capability_no_feature_holds() {
    refused("p5", &[(FLYING, "    capabilities:\n        shatterbelt.game.devices.devices.cockpit\n", "    capabilities:\n        random\n")], "P5", "cockpit` is used by no current feature");
}

#[test]
fn p7_code_that_belongs_to_nothing() {
    refused("p7", &[("shatterbelt/game/flight.y", "    -- Why a game ended", "    structure stray:\n        x is uint32\n\n\n    -- Why a game ended")], "P7", "stray` belongs to no feature");
}

#[test]
fn p6_a_tool_nothing_reaches() {
    refused(
        "p6",
        &[(
            "shatterbelt/game/piloting.y",
            "    function either(held, one, other) returns down:",
            "    function unused_tool(n) returns m:\n        return m = n\n\n\n    function either(held, one, other) returns down:",
        )],
        "P6",
        "unused_tool` of `shatterbelt.game.step.belt_rules` is reached from no feature",
    );
}

#[test]
fn l4_a_tool_that_holds_a_capability() {
    refused(
        "l4",
        &[(
            "shatterbelt/game/piloting.y",
            "    function either(held, one, other) returns down:",
            "    function either(held, one, other, injected cockpit) returns down:",
        )],
        "tool_holds_capability",
        "tool `shatterbelt.game.piloting.steering.either`",
    );
}

#[test]
fn l3_a_tool_that_calls_a_capability() {
    refused(
        "l3-tool",
        &[(
            "shatterbelt/game/piloting.y",
            "    function either(held, one, other) returns down:",
            "    function peek(window) returns seen:\n        return seen = window.keys_held()\n\n\n    function either(held, one, other) returns down:",
        )],
        "layer_inverted",
        "calls the capability's operation `keys_held`",
    );
}

#[test]
fn l3_a_capability_that_calls_a_feature() {
    refused(
        "l3-capability",
        &[
            ("shatterbelt/game/devices.y", "from shatterbelt.game.drawing", "from shatterbelt.game.flight import flight.launch\nfrom shatterbelt.game.drawing"),
            ("shatterbelt/game/devices.y", "            return held = me.window.keys_held()", "            started = launch()\n            return held = me.window.keys_held()"),
        ],
        "layer_inverted",
        "calls the feature's operation `launch`",
    );
}

#[test]
fn a_feature_that_does_not_turn_its_role_in_code() {
    refused(
        "turns",
        &[(
            "shatterbelt/game/flight.y",
            "onlooker.turned_into(player.pilot)",
            "onlooker",
        )],
        "role_not_turned",
        "feature `shatterbelt.flying.solo_flight` turns `player.onlooker` into `player.pilot`",
    );
}

#[test]
fn p8_a_topic_with_no_steward() {
    refused("p8", &[(TOP, "example_maintainers for code, security and\n  operations.", "example_maintainers for code and\n  operations.")], "P8", "no steward for `security`");
}

#[test]
fn p9_a_current_requirement_realised_by_a_planned_use_case() {
    refused("p9", &[(STANDING, "    realised by:\n        keep_a_best_score\n        best_ten\n", "    realised by:\n        enter_the_public_table\n")], "P9", "only planned");
}

#[test]
fn p10_a_cycle_of_groups() {
    refused("p10", &[(TOP, "    contains:\n        shatterbelt.flying.fly_alone\n        shatterbelt.standing.beat_my_best\n", "    contains:\n        shatterbelt.flying.fly_alone\n        playing\n")], "containment_cycle", "contains or runs itself");
}

#[test]
fn a_current_group_that_contains_a_planned_journey() {
    refused("planned", &[(TOP, "    contains:\n        shatterbelt.flying.fly_alone\n        shatterbelt.standing.beat_my_best\n", "    contains:\n        shatterbelt.flying.fly_alone\n        shatterbelt.standing.climb_the_table\n")], "planned_in_current", "only planned");
}

#[test]
fn y0910_a_stage_before_its_role() {
    // flying before launching: the onlooker is not yet a pilot
    refused("y0910", &[(FLYING, "        launch uses launch_a_game\n", "        launch uses fly_a_game\n")], "Y0910", "taken by `player.pilot`");
}

#[test]
fn y0910_an_actor_step_in_a_role_not_held() {
    refused("y0910-step", &[(FLYING, "        ask by player.onlooker\n", "        ask by player.pilot\n")], "Y0910", "step `ask`");
}

#[test]
fn l1_a_step_that_binds_a_capability() {
    refused("l1", &[(FLYING, "        play uses solo_flight.fly\n", "        play uses shatterbelt.game.devices.devices.cockpit.show\n")], "layer_bypassed", "capability");
}

#[test]
fn l1_a_step_that_binds_no_operation_of_its_feature() {
    refused("l1-op", &[(FLYING, "        play uses solo_flight.fly\n", "        play uses solo_flight.show_best\n")], "layer_bypassed", "not an operation");
}

#[test]
fn an_alternative_missing() {
    refused("alternative", &[(FLYING, "    alternatives:\n        -- The window was closed during the game: play ends, and no score is kept.\n        play.closed = flight_end.window_closed\n", "")], "alternatives_differ", "cover nothing");
}

#[test]
fn an_alternative_for_a_failure_the_operation_does_not_have() {
    refused("alternative-extra", &[(STANDING, "        show.unreadable = best_ten_error.unreadable\n", "        show.unreadable = best_ten_error.unreadable\n        show.unwritable = best_ten_error.unwritable\n")], "alternatives_differ", "show_best");
}

#[test]
fn a_documented_failure_its_type_does_not_have() {
    refused("failure", &[("shatterbelt/game/flight.y", "    fails flight_end.window_closed:", "    fails flight_end.crashed:")], "failure_undeclared", "no case `crashed`");
}

#[test]
fn a_role_the_actor_does_not_have() {
    refused("role", &[(FLYING, "use case fly_a_game by player.pilot:", "use case fly_a_game by player.captain:")], "unresolved", "no role `captain`");
}

#[test]
fn a_missing_ranking() {
    refused("ranking", &[(FLYING, "    ranking:\n        impact: major\n        frequency: regular\n    stages:", "    ranking:\n        impact: major\n    stages:")], "ranking_missing", "no `frequency`");
}

#[test]
fn a_citation_that_does_not_exist() {
    refused("cites", &[(STANDING, "cites: browser_game.high_score_table\n----", "cites: browser_game.leaderboard\n----")], "citation_unresolved", "leaderboard");
}

#[test]
fn a_declaration_without_an_identity() {
    refused("identity", &[(STANDING, "requirement best_ten_kept:", "requirement best_ten_lasts:")], "identity_missing", "best_ten_lasts");
}

#[test]
fn fix_keeps_identities_and_refuses_an_unclear_rename() {
    let dir = broken("fix", &[(STANDING, "requirement best_ten_kept:", "requirement best_ten_lasts:")]);
    let ex = Example::load(&dir).unwrap();
    let before = identity::table(&ex);
    // a removed name and an added one of the same kind: a rename or a removal?
    let f = identity::fix(&ex, &[], &[]);
    assert!(f.errors.iter().any(|e| e.contains("identity_unclear") && e.contains("best_ten_kept")), "{:?}", f.errors);
    // said to be a rename: the identity carries over, and nothing else changes
    let old = "shatterbelt.standing.best_ten_kept".to_string();
    let new = "shatterbelt.standing.best_ten_lasts".to_string();
    let f = identity::fix(&ex, &[(old.clone(), new.clone())], &[]);
    assert!(f.errors.is_empty(), "{:?}", f.errors);
    for (p, t) in &f.files {
        fs::write(p, t).unwrap();
    }
    let after = identity::table(&Example::load(&dir).unwrap());
    assert_eq!(after[&new], before[&old]);
    assert!(before.iter().filter(|(n, _)| !n.starts_with(&old)).all(|(n, i)| after.get(n.as_str()) == Some(i)));
    // said to be a removal: the old identity is retired, never reused, and the new name gets a new one
    let dir2 = broken("fix-retire", &[(STANDING, "requirement best_ten_kept:", "requirement best_ten_lasts:")]);
    let ex2 = Example::load(&dir2).unwrap();
    let f = identity::fix(&ex2, &[], &[old.clone()]);
    assert!(f.errors.is_empty(), "{:?}", f.errors);
    let text = &f.files.iter().find(|(p, _)| p.ends_with("standing.identities")).unwrap().1;
    assert!(text.contains(&format!("{} retired {old}", before[&old])));
    let _ = fs::remove_dir_all(&dir);
    let _ = fs::remove_dir_all(&dir2);
}

/// The example's identities are pinned: `fix` would change nothing.
#[test]
fn the_example_is_fixed() {
    let ex = Example::load(&example()).unwrap();
    let f = identity::fix(&ex, &[], &[]);
    assert!(f.errors.is_empty() && f.added == 0, "{:?}", f.errors);
    for (p, t) in f.files {
        assert_eq!(fs::read_to_string(&p).unwrap(), t, "{}", p.display());
    }
}

/// The zspace committed for the example is what `zspace` writes from its Y files now.
#[test]
fn the_committed_zspace_is_current() {
    let repo = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../..");
    let tmp = std::env::temp_dir().join(format!("y-purpose-{}-zspace", std::process::id()));
    let _ = fs::remove_dir_all(&tmp);
    copy(&example().join("y"), &tmp.join("examples/shatterbelt/y"));
    let parts = tmp.join(".zazzcat-com/parts");
    fs::create_dir_all(&parts).unwrap();
    fs::copy(repo.join(".zazzcat-com/parts/actor.json"), parts.join("actor.json")).unwrap();
    let ex = Example::load(&tmp.join("examples/shatterbelt")).unwrap();
    let mut z = y_purpose::zspace::Z::new(&ex, &tmp).unwrap();
    z.run();
    for p in z.written.iter().chain([&parts.join("actor.json")]) {
        let rel = p.strip_prefix(&tmp).unwrap();
        let committed = fs::read_to_string(repo.join(rel)).unwrap_or_default();
        assert_eq!(fs::read_to_string(p).unwrap(), committed, "{} is stale: run `y-purpose zspace examples/shatterbelt --repo .`", rel.display());
    }
    let _ = fs::remove_dir_all(&tmp);
}

#[test]
fn acceptance_a_use_case_no_test_covers() {
    let edit = ("shatterbelt/standing.test.y", "covers use case keep_a_best_score > keep.unwritable", "covers use case keep_a_best_score");
    refused("untested", &[edit], "scenario_untested", "`use case shatterbelt.standing.keep_a_best_score > keep.unwritable`");
}

#[test]
fn acceptance_a_claim_that_names_no_scenario() {
    let edit = ("shatterbelt/flying.test.y", "covers requirement points > stone", "covers requirement points > crystal");
    refused("unresolved", &[edit], "claim_unresolved", "`requirement points > crystal`");
}

#[test]
fn acceptance_a_role_given_that_the_actor_does_not_start_in() {
    let edit = (
        "shatterbelt/flying.test.y",
        "        covers journey fly_alone:\n    inject:\n            onlooker = acting.given(player.onlooker)",
        "        covers journey fly_alone:\n    inject:\n            onlooker = acting.given(player.pilot)",
    );
    refused("forged", &[edit], "role_forged", "is given `player.pilot`");
}
