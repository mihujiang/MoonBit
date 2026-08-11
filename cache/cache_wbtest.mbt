///|
/// White-box tests for cache module.

///|
test "InMemoryCache starts empty" {
  let c = InMemoryCache::new(max_entries=0)
  inspect(c.has("key1"), content="false")
  inspect(c.hit_count(), content="0")
  inspect(c.miss_count(), content="0")
}

///|
test "InMemoryCache set and get" {
  let c = InMemoryCache::new(max_entries=0)
  c.set("key1", "value1")
  inspect(c.has("key1"), content="true")
  let val = c.get("key1")
  match val {
    Some(v) => inspect(v, content="value1")
    None => inspect("fail", content="value1")
  }
}

///|
test "InMemoryCache tracks hits and misses" {
  let c = InMemoryCache::new(max_entries=0)
  c.set("a", "1")
  let _ = c.get("a")
  let _ = c.get("b")
  let _ = c.get("a")
  inspect(c.hit_count(), content="2")
  inspect(c.miss_count(), content="1")
}

///|
test "InMemoryCache clear resets everything" {
  let c = InMemoryCache::new(max_entries=0)
  c.set("x", "y")
  c.clear()
  inspect(c.has("x"), content="false")
  inspect(c.hit_count(), content="0")
  inspect(c.miss_count(), content="0")
}

///|
test "InMemoryCache respects max_entries" {
  let c = InMemoryCache::new(max_entries=2)
  c.set("k1", "v1")
  c.set("k2", "v2")
  c.set("k3", "v3")
  inspect(c.has("k1"), content="true")
  inspect(c.has("k2"), content="true")
  inspect(c.has("k3"), content="false")
}

///|
test "cache_key_from_messages produces consistent keys" {
  let k1 = cache_key_from_messages(["hello", "world"], "gpt-4")
  let k2 = cache_key_from_messages(["hello", "world"], "gpt-4")
  inspect(k1, content=k2)
}

///|
test "cache_key_from_messages differs by model" {
  let k1 = cache_key_from_messages(["hi"], "gpt-4")
  let k2 = cache_key_from_messages(["hi"], "deepseek-chat")
  assert_true(k1 != k2)
}

///|
test "cache_key_from_messages differs by content" {
  let k1 = cache_key_from_messages(["hello"], "gpt-4")
  let k2 = cache_key_from_messages(["world"], "gpt-4")
  assert_true(k1 != k2)
}

///|
test "InMemoryCache format_stats shows status" {
  let c = InMemoryCache::new(max_entries=0)
  let stats = c.format_stats()
  assert_true(stats.contains("no queries"))
  c.set("k", "v")
  let _ = c.get("k")
  let stats2 = c.format_stats()
  assert_true(stats2.contains("1/1 hits"))
}
