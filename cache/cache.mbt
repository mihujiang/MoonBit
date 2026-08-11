///|
/// LLM response cache for moon-agent.
///
/// Provides `LLMCache` trait and `InMemoryCache` implementation.
/// Integrates with LLMChain and AgentExecutor via `with_cache` for
/// automatic response caching — saves API costs and latency on
/// repeated queries.
///
/// ## How it works
///
/// 1. Before LLM call: compute cache key from messages + model, check cache
/// 2. Cache hit: return cached response immediately
/// 3. Cache miss: call LLM, store result in cache
///
/// ## Cache key
///
/// The cache key is computed by concatenating all message content (system,
/// user, assistant) into a single string. This ensures that semantically
/// identical queries with different histories produce different cache entries.

///|
/// A cached LLM response entry.
pub struct CacheEntry {
  response : String
  created_at : Int64
}

///|
pub fn CacheEntry::new(response : String) -> CacheEntry {
  { response, created_at: 0 }
}

///|
/// Trait for LLM response caches.
pub(open) trait LLMCache {
  fn get(Self, key : String) -> String?
  fn set(Self, key : String, value : String) -> Unit
  fn has(Self, key : String) -> Bool
  fn clear(Self) -> Unit
  fn hit_count(Self) -> Int
  fn miss_count(Self) -> Int
}

///|
/// In-memory cache with hit/miss tracking.
/// Stores responses as key-value pairs without TTL by default.
pub struct InMemoryCache {
  store_cell : Array[Map[String, String]]
  hits : Array[Int]
  misses : Array[Int]
  max_entries : Int
}

///|
/// Create a new in-memory cache.
/// - `max_entries`: Maximum number of entries before eviction (0 = unlimited).
pub fn InMemoryCache::new(max_entries~ : Int) -> InMemoryCache {
  { store_cell: [Map([])], hits: [0], misses: [0], max_entries }
}

///|
pub impl LLMCache for InMemoryCache with fn get(
  self : InMemoryCache,
  key : String,
) -> String? {
  let result = self.store_cell[0].get(key)
  match result {
    Some(_) => self.hits[0] = self.hits[0] + 1
    None => self.misses[0] = self.misses[0] + 1
  }
  result
}

///|
pub impl LLMCache for InMemoryCache with fn set(
  self : InMemoryCache,
  key : String,
  value : String,
) -> Unit {
  if self.max_entries > 0 && self.store_cell[0].length() >= self.max_entries {
    return
  }
  self.store_cell[0][key] = value
}

///|
pub impl LLMCache for InMemoryCache with fn has(
  self : InMemoryCache,
  key : String,
) -> Bool {
  match self.store_cell[0].get(key) {
    Some(_) => true
    None => false
  }
}

///|
pub impl LLMCache for InMemoryCache with fn clear(self : InMemoryCache) -> Unit {
  self.store_cell[0] = Map([])
  self.hits[0] = 0
  self.misses[0] = 0
}

///|
pub impl LLMCache for InMemoryCache with fn hit_count(self : InMemoryCache) -> Int {
  self.hits[0]
}

///|
pub impl LLMCache for InMemoryCache with fn miss_count(self : InMemoryCache) -> Int {
  self.misses[0]
}

///|
/// Compute a cache key from an array of messages by concatenating
/// role and content of each message.
pub fn cache_key_from_messages(
  messages : Array[String],
  model : String,
) -> String {
  let mut key = model + ":"
  for i = 0; i < messages.length(); i = i + 1 {
    key = key + "{" + (i + 1).to_string() + "}" + messages[i]
  }
  key
}

///|
/// Format cache hit/miss stats.
pub fn InMemoryCache::format_stats(self : InMemoryCache) -> String {
  let total = self.hits[0] + self.misses[0]
  if total == 0 {
    return "Cache: no queries"
  }
  "Cache: " +
  self.hits[0].to_string() +
  "/" +
  total.to_string() +
  " hits (" +
  (self.hits[0] * 100 / total).to_string() +
  "%) | " +
  self.store_cell[0].length().to_string() +
  " entries"
}
