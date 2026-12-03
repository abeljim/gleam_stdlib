//// Effectful callbacks passed through the standard library's higher-order
//// functions, on both targets. These only compile if every function used
//// here accepts callbacks that perform effects.

import gleam/bool
import gleam/dict
import gleam/int
import gleam/io
import gleam/list
import gleam/option.{None, Some}
import gleam/random
import gleam/result
import gleam/set
import gleam/string

pub effect Log {
  log(message: String) -> Nil
}

pub effect Raise {
  raise(message: String) -> a
}

pub effect Choose {
  flip() -> Bool
}

/// Runs `action`, returning its value and every message it logged, in order.
fn collect_logs(
  action: fn() -> a uses {Log, ..e},
) -> #(a, List(String)) uses e {
  let run = handle action() {
    log(message, resume) -> fn(logged) { resume(Nil)([message, ..logged]) }
    value -> fn(logged) { #(value, list.reverse(logged)) }
  }
  run([])
}

fn catch(action: fn() -> a uses {Raise, ..e}) -> Result(a, String) uses e {
  handle action() {
    raise(message, _resume) -> Error(message)
    value -> Ok(value)
  }
}

/// Every result `action` can produce, trying both answers to each `flip`.
fn all_choices(action: fn() -> a uses {Choose, ..e}) -> List(a) uses e {
  handle [action()] {
    flip(resume) -> list.append(resume(True), resume(False))
  }
}

fn logged(value: Int) -> Int uses {Log} {
  log(int.to_string(value))
  value
}

// list

pub fn list_map_test() {
  assert collect_logs(fn() { list.map([1, 2, 3], fn(x) { logged(x) * 2 }) })
    == #([2, 4, 6], ["1", "2", "3"])
}

pub fn list_filter_test() {
  assert collect_logs(fn() {
      list.filter([1, 2, 3, 4], fn(x) { logged(x) % 2 == 0 })
    })
    == #([2, 4], ["1", "2", "3", "4"])
}

pub fn list_fold_test() {
  assert collect_logs(fn() {
      list.fold([1, 2, 3], 0, fn(sum, x) { sum + logged(x) })
    })
    == #(6, ["1", "2", "3"])
}

pub fn list_fold_right_test() {
  assert collect_logs(fn() {
      list.fold_right([1, 2, 3], 0, fn(sum, x) { sum + logged(x) })
    })
    == #(6, ["3", "2", "1"])
}

pub fn list_each_test() {
  assert collect_logs(fn() { list.each([1, 2], logged) }) == #(Nil, ["1", "2"])
}

pub fn list_find_aborts_test() {
  assert catch(fn() {
      list.find([1, 2, 3], fn(x) {
        case x {
          2 -> raise("found two")
          _ -> False
        }
      })
    })
    == Error("found two")
}

pub fn list_all_any_test() {
  assert collect_logs(fn() {
      #(
        list.all([1, 2, 3], fn(x) { logged(x) < 2 }),
        list.any([4, 5], fn(x) { logged(x) == 4 }),
      )
    })
    == #(#(False, True), ["1", "2", "4"])
}

pub fn list_flat_map_test() {
  assert collect_logs(fn() { list.flat_map([1, 2], fn(x) { [logged(x), x] }) })
    == #([1, 1, 2, 2], ["1", "2"])
}

pub fn list_filter_map_test() {
  assert collect_logs(fn() {
      list.filter_map([1, 2, 3], fn(x) {
        case logged(x) {
          2 -> Error(Nil)
          x -> Ok(x)
        }
      })
    })
    == #([1, 3], ["1", "2", "3"])
}

pub fn list_try_map_test() {
  assert catch(fn() {
      list.try_map([1, 2, 3], fn(x) {
        case x {
          3 -> raise("three")
          _ -> Ok(x)
        }
      })
    })
    == Error("three")
}

pub fn list_index_map_and_map_fold_test() {
  assert collect_logs(fn() {
      #(
        list.index_map([10, 20], fn(x, i) { logged(x) + i }),
        list.map_fold([1, 2], 0, fn(acc, x) { #(acc + logged(x), x) }),
      )
    })
    == #(#([10, 21], #(3, [1, 2])), ["10", "20", "1", "2"])
}

pub fn list_reduce_and_scan_test() {
  assert collect_logs(fn() {
      #(
        list.reduce([1, 2, 3], fn(a, b) { a + logged(b) }),
        list.scan([1, 2], 0, fn(acc, x) { acc + logged(x) }),
      )
    })
    == #(#(Ok(6), [1, 3]), ["2", "3", "1", "2"])
}

pub fn list_sort_test() {
  let #(sorted, messages) =
    collect_logs(fn() {
      list.sort([3, 1, 2], fn(a, b) {
        log("compare")
        int.compare(a, b)
      })
    })
  assert sorted == [1, 2, 3]
  assert messages != []
}

pub fn list_take_drop_while_and_partition_test() {
  assert collect_logs(fn() {
      #(
        list.take_while([1, 2, 3], fn(x) { logged(x) < 2 }),
        list.drop_while([1, 2, 3], fn(x) { x < 2 }),
        list.partition([1, 2, 3], fn(x) { logged(x) > 1 }),
      )
    })
    == #(#([1], [2, 3], #([2, 3], [1])), ["1", "2", "1", "2", "3"])
}

pub fn list_group_test() {
  assert collect_logs(fn() { list.group([1, 2, 3], fn(x) { logged(x) % 2 }) })
    == #(dict.from_list([#(1, [3, 1]), #(0, [2])]), ["1", "2", "3"])
}

pub fn list_multi_shot_test() {
  assert all_choices(fn() {
      list.map([1, 2], fn(x) {
        case flip() {
          True -> x
          False -> -x
        }
      })
    })
    == [[1, 2], [1, -2], [-1, 2], [-1, -2]]
}

// dict

pub fn dict_fold_test() {
  let #(sum, messages) =
    collect_logs(fn() {
      dict.from_list([#("a", 1), #("b", 2)])
      |> dict.fold(0, fn(sum, _key, value) { sum + logged(value) })
    })
  assert sum == 3
  assert list.sort(messages, string.compare) == ["1", "2"]
}

pub fn dict_map_values_test() {
  assert collect_logs(fn() {
      dict.from_list([#("a", 1)])
      |> dict.map_values(fn(_key, value) { logged(value) * 10 })
    })
    == #(dict.from_list([#("a", 10)]), ["1"])
}

pub fn dict_filter_test() {
  assert catch(fn() {
      dict.from_list([#("a", 1), #("b", 2)])
      |> dict.filter(fn(_key, value) {
        case value {
          2 -> raise("two")
          _ -> True
        }
      })
    })
    == Error("two")
}

pub fn dict_combine_and_upsert_test() {
  let a = dict.from_list([#("a", 1), #("b", 2)])
  let b = dict.from_list([#("a", 10)])
  assert collect_logs(fn() {
      dict.combine(a, b, fn(x, y) { logged(x + y) })
      |> dict.upsert("c", fn(existing) {
        case existing {
          Some(x) -> x
          None -> logged(100)
        }
      })
    })
    == #(dict.from_list([#("a", 11), #("b", 2), #("c", 100)]), ["11", "100"])
}

pub fn dict_each_test() {
  assert collect_logs(fn() {
      dict.each(dict.from_list([#(1, 2)]), fn(k, v) { logged(k + v) })
    })
    == #(Nil, ["3"])
}

/// Resuming twice must not let one branch see the other's updates.
pub fn dict_multi_shot_test() {
  let results =
    all_choices(fn() {
      dict.from_list([#("a", 1), #("b", 2)])
      |> dict.map_values(fn(_key, value) {
        case flip() {
          True -> value
          False -> value * 10
        }
      })
      |> dict.to_list
      |> list.sort(fn(a, b) { int.compare(a.1, b.1) })
      |> list.map(fn(pair) { pair.1 })
    })
  assert list.length(results) == 4
  assert list.sort(results, fn(a, b) { int.compare(int.sum(a), int.sum(b)) })
    == [[1, 2], [2, 10], [1, 20], [10, 20]]
}

pub fn dict_filter_multi_shot_test() {
  let results =
    all_choices(fn() {
      dict.from_list([#(1, Nil), #(2, Nil)])
      |> dict.filter(fn(_key, _value) { flip() })
      |> dict.size
    })
  assert list.sort(results, int.compare) == [0, 1, 1, 2]
}

// set

pub fn set_test() {
  assert collect_logs(fn() {
      set.from_list([1, 2])
      |> set.map(fn(x) { logged(x) * 2 })
      |> set.filter(fn(x) { x > 2 })
      |> set.fold(0, fn(sum, x) { sum + x })
    })
    |> fn(result) { result.0 }
    == 4
}

// option, result and bool

pub fn option_test() {
  assert collect_logs(fn() {
      #(
        option.map(Some(1), logged),
        option.then(Some(2), fn(x) { Some(logged(x)) }),
        option.lazy_unwrap(None, fn() { logged(3) }),
        option.lazy_or(None, fn() { Some(logged(4)) }),
      )
    })
    == #(#(Some(1), Some(2), 3, Some(4)), ["1", "2", "3", "4"])
}

pub fn result_test() {
  assert collect_logs(fn() {
      #(
        result.map(Ok(1), logged),
        result.try(Ok(2), fn(x) { Ok(logged(x)) }),
        result.map_error(Error(3), logged),
        result.lazy_unwrap(Error(Nil), fn() { logged(4) }),
        result.try_recover(Error(5), fn(x) { Ok(logged(x)) }),
      )
    })
    == #(#(Ok(1), Ok(2), Error(3), 4, Ok(5)), ["1", "2", "3", "4", "5"])
}

pub fn bool_lazy_guard_test() {
  assert collect_logs(fn() {
      bool.lazy_guard(False, fn() { logged(1) }, fn() { logged(2) })
    })
    == #(2, ["2"])
}

// Ambient effects: printing and randomness

fn greet(name: String) {
  io.println("Hello, " <> name <> "!")
}

/// Annotated as total, but may still print: `Console` never needs handling.
fn greet_total(name: String) -> Nil uses {} {
  greet(name)
}

pub fn capture_test() {
  assert io.capture(fn() {
      greet("world")
      io.print_error("oops")
      42
    })
    == #(42, "Hello, world!\noops")
}

pub fn capture_total_function_test() {
  assert io.capture(fn() { greet_total("total") }) == #(Nil, "Hello, total!\n")
}

pub fn redirect_test() {
  let #(Nil, output) =
    io.capture(fn() {
      handle greet("world") {
        io.print(text, resume) -> {
          io.print(">> " <> text)
          resume(Nil)
        }
        io.print_error(text, resume) -> {
          io.print_error(text)
          resume(Nil)
        }
      }
    })
  assert output == ">> Hello, world!\n"
}

pub fn capture_with_other_effects_test() {
  assert collect_logs(fn() {
      io.capture(fn() {
        io.println("printed")
        log("logged")
        io.println("printed again")
      })
    })
    == #(#(Nil, "printed\nprinted again\n"), ["logged"])
}

pub fn seeded_random_test() {
  let roll = fn() { list.map([1, 2, 3, 4, 5], fn(_) { int.random(6) + 1 }) }
  let first = random.with_seed(42, roll)
  assert first == random.with_seed(42, roll)
  assert first != random.with_seed(43, roll)
  assert list.all(first, fn(x) { x >= 1 && x <= 6 })
}

pub fn seeded_shuffle_test() {
  let shuffle = fn() { list.shuffle([1, 2, 3, 4, 5, 6, 7, 8, 9, 10]) }
  assert random.with_seed(7, shuffle) == random.with_seed(7, shuffle)
}
