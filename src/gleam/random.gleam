/// Random numbers.
///
/// `Random` is an ambient effect (see `EFFECTS.md` in gleamx): it appears in
/// the types of functions that use randomness, such as `int.random` and
/// `list.shuffle`, but never needs handling. With no handler active numbers
/// come from the runtime's generator. Use `with_seed` to make them repeatable,
/// for example in tests.
///
pub effect Random {
  /// Generates a random float at least zero and less than one.
  ///
  /// On Erlang this updates the random state in the process dictionary.
  /// See: <https://www.erlang.org/doc/man/rand.html#uniform-0>
  ///
  @external(erlang, "rand", "uniform")
  @external(javascript, "../gleam_stdlib.mjs", "random_uniform")
  uniform() -> Float
}

/// Runs a function with random numbers from a generator seeded with `seed`,
/// so the same seed always gives the same numbers.
///
/// The sequence for a given seed may differ between Erlang and JavaScript.
///
/// ## Example
///
/// ```gleam
/// let roll = fn() { int.random(6) + 1 }
/// assert random.with_seed(42, roll) == random.with_seed(42, roll)
/// ```
///
pub fn with_seed(seed: Int, action: fn() -> a uses {Random, ..e}) -> a uses e {
  let generator = new_generator(seed)
  handle action() {
    uniform(resume) -> resume(next(generator))
  }
}

type Generator

@external(erlang, "gleam_stdlib", "seeded_generator_new")
@external(javascript, "../gleam_stdlib.mjs", "seeded_generator_new")
fn new_generator(seed: Int) -> Generator

@external(erlang, "gleam_stdlib", "seeded_generator_next")
@external(javascript, "../gleam_stdlib.mjs", "seeded_generator_next")
fn next(generator: Generator) -> Float
