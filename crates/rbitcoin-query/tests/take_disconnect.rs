use rbitcoin_query::testutil::tiny_query;
use rbitcoin_query::{set_take_disconnect_hook_for_test, Query};

/// Poll until nothing is new, as `(generation, height)` per poll.
fn drain(q: &Query, seen: &mut u64) -> Vec<(u64, u32)> {
    std::iter::from_fn(|| q.take_disconnect(seen).map(|h| (*seen, h))).collect()
}

/// A disconnect at 11 (after a reconnect) lands while a reader is between
/// its read of the record and its return. The reader still reports 8 for
/// the first generation, then 11 for the second, so the layers from 8 up
/// are dropped.
#[test]
fn take_disconnect_keeps_each_height_with_its_generation() {
    let (_dir, q) = tiny_query();
    let mut seen = 0;
    q.note_disconnect_height(8);
    set_take_disconnect_hook_for_test(Some(|q| q.note_disconnect_height(11)));
    let got = drain(&q, &mut seen);
    set_take_disconnect_hook_for_test(None);
    assert_eq!(got, [(1, 8), (2, 11)]);
}
