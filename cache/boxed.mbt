///|
/// Boxed cache: wraps any `LLMCache` implementation so it can be stored
/// as a field in structs. Delegates `get`, `set`, `has` calls.
pub struct BoxedCache {
  inner : &LLMCache
}

///|
pub fn BoxedCache::new(inner : &LLMCache) -> BoxedCache {
  { inner, }
}

///|
pub fn BoxedCache::get(self : BoxedCache, key : String) -> String? {
  self.inner.get(key)
}

///|
pub fn BoxedCache::set(self : BoxedCache, key : String, value : String) -> Unit {
  self.inner.set(key, value)
}

///|
pub fn BoxedCache::has(self : BoxedCache, key : String) -> Bool {
  self.inner.has(key)
}
