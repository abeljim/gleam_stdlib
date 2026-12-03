/// Text written to standard output and standard error.
///
/// `Console` is an ambient effect (see `EFFECTS.md` in gleamx): it appears in
/// the types of functions that print, but never needs handling. With no
/// handler active, output goes to the terminal. A handler can redirect or
/// silence it:
///
/// ```gleam
/// handle greet("world") {
///   io.print(text, resume) -> {
///     io.print(">> " <> text)
///     resume(Nil)
///   }
///   io.print_error(text, resume) -> {
///     io.print_error(text)
///     resume(Nil)
///   }
/// }
/// ```
///
pub effect Console {
  /// Writes a string to standard output (stdout).
  ///
  /// If you want your output to be printed on its own line see `println`.
  ///
  /// ## Example
  ///
  /// ```gleam
  /// assert io.print("Hi mum") == Nil
  /// // Hi mum
  /// ```
  ///
  @external(erlang, "gleam_stdlib", "print")
  @external(javascript, "../gleam_stdlib.mjs", "print")
  print(string: String) -> Nil

  /// Writes a string to standard error (stderr).
  ///
  /// If you want your output to be printed on its own line see
  /// `println_error`.
  ///
  /// ## Example
  ///
  /// ```gleam
  /// assert io.print_error("Hi pop") == Nil
  /// // Hi pop
  /// ```
  ///
  @external(erlang, "gleam_stdlib", "print_error")
  @external(javascript, "../gleam_stdlib.mjs", "print_error")
  print_error(string: String) -> Nil
}

/// Writes a string to standard output (stdout), appending a newline to the end.
///
/// ## Example
///
/// ```gleam
/// assert io.println("Hi mum") == Nil
/// // Hi mum
/// ```
///
pub fn println(string: String) -> Nil {
  print(string <> "\n")
}

/// Writes a string to standard error (stderr), appending a newline to the end.
///
/// ## Example
///
/// ```gleam
/// assert io.println_error("Hi pop") == Nil
/// // Hi pop
/// ```
///
pub fn println_error(string: String) -> Nil {
  print_error(string <> "\n")
}

/// Runs a function, collecting everything it writes to standard output and
/// standard error instead of printing it. Useful in tests.
///
/// Output from other processes isn't captured. If the function's effects are
/// handled with a continuation resumed more than once, output from every
/// resumption is collected together.
///
/// ## Example
///
/// ```gleam
/// assert io.capture(fn() { io.println("Hi mum") }) == #(Nil, "Hi mum\n")
/// ```
///
pub fn capture(action: fn() -> a uses {Console, ..e}) -> #(a, String) uses e {
  let buffer = new_buffer()
  let value = handle action() {
    print(string, resume) -> {
      append(buffer, string)
      resume(Nil)
    }
    print_error(string, resume) -> {
      append(buffer, string)
      resume(Nil)
    }
  }
  #(value, buffer_contents(buffer))
}

type Buffer

@external(erlang, "gleam_stdlib", "capture_buffer_new")
@external(javascript, "../gleam_stdlib.mjs", "capture_buffer_new")
fn new_buffer() -> Buffer

@external(erlang, "gleam_stdlib", "capture_buffer_append")
@external(javascript, "../gleam_stdlib.mjs", "capture_buffer_append")
fn append(buffer: Buffer, string: String) -> Nil

@external(erlang, "gleam_stdlib", "capture_buffer_contents")
@external(javascript, "../gleam_stdlib.mjs", "capture_buffer_contents")
fn buffer_contents(buffer: Buffer) -> String
