//! Y's `acting<role=…>`: the capability of an actor in a role (behaviour in the language § 6). The role is checked
//! where the program is compiled, by `y-purpose`; at run time the value carries the role's name, for the purpose trace
//! (§ 13), and nothing more.
//!
//! It cannot be made from nothing: the root capability gives the program's starting role (`system.acting(…)`), a
//! test is given one (`acting.given(…)`), and a feature that `turns … into` a role makes it from the one it held
//! (`turned_into`).

/// An actor in a role. It is `Clone` because the lowering derives `Clone` for every structure, and a structure may
/// hold a role (`launched`); Y itself never copies a capability.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Acting {
    role: &'static str,
}

impl Acting {
    /// The actor in a role, as the root capability or a test gives it.
    pub fn given(role: &'static str) -> Acting {
        Acting { role }
    }

    /// The same actor in another role: what a feature that `turns … into` it makes.
    pub fn turned_into(&self, role: &'static str) -> Acting {
        Acting { role }
    }

    /// The role's name, `actor.role`.
    pub fn role(&self) -> &'static str {
        self.role
    }
}
