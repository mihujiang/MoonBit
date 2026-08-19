///|
/// LLMChain combines a prompt template, a model (Provider), and optional
/// memory into a single unit.
///
/// This is moon-agent's equivalent of LangChain's `LLMChain`. It is the
/// simplest non-trivial chain: render prompt → call model → return text.
///
/// Memory is optional. When present, history is prepended to the rendered
/// prompt messages, and both the user input and assistant output are
/// appended to memory after each invocation.
pub struct LLMChain {
  provider : @llm.BoxedProvider
  prompt : @prompts.ChatPromptTemplate
  memory : @memory.BoxedMemory?
  output_parser : @parsers.BoxedOutputParser?
  cache : @cache.BoxedCache?
  error_logger : @observability.ErrorLogger?
}

///|
/// Create a new LLMChain with the given provider and prompt template.
pub fn LLMChain::new(
  provider : @llm.BoxedProvider,
  prompt : @prompts.ChatPromptTemplate,
) -> LLMChain {
  {
    provider,
    prompt,
    memory: None,
    output_parser: None,
    cache: None,
    error_logger: None,
  }
}

///|
/// Attach a Memory to the chain. Accepts any `Memory` implementation
/// (BufferMemory, BufferWindowMemory, etc.). History will be loaded
/// before each invocation and saved after.
pub fn LLMChain::with_memory(
  self : LLMChain,
  memory : &@memory.Memory,
) -> LLMChain {
  { ..self, memory: Some(@memory.BoxedMemory::new(memory)) }
}

///|
/// Attach an OutputParser to the chain. Accepts any `OutputParser`
/// implementation (JsonOutputParser, etc.). Use `invoke_and_parse` to
/// get the parsed result; `invoke` still returns raw text.
pub fn LLMChain::with_output_parser(
  self : LLMChain,
  parser : &@parsers.OutputParser,
) -> LLMChain {
  { ..self, output_parser: Some(@parsers.BoxedOutputParser::new(parser)) }
}

///|
/// Attach a response cache to the chain. Before each LLM call, the
/// cache is checked for a matching (messages + model) key. On hit,
/// the cached response is returned immediately without an API call.
/// On miss, the LLM response is stored for future use.
pub fn LLMChain::with_cache(
  self : LLMChain,
  cache : &@cache.LLMCache,
) -> LLMChain {
  { ..self, cache: Some(@cache.BoxedCache::new(cache)) }
}

///|
/// Attach an ErrorLogger to the chain. When set, parse failures in
/// `invoke_and_parse` and API stream errors in `invoke_stream` are
/// automatically recorded with structured error codes.
pub fn LLMChain::with_error_logger(
  self : LLMChain,
  error_logger : @observability.ErrorLogger,
) -> LLMChain {
  { ..self, error_logger: Some(error_logger) }
}

///|
/// Run the chain: render the prompt with `vars`, optionally prepend
/// memory history, call the model, and return the assistant text.
pub fn LLMChain::invoke(self : LLMChain, vars : Map[String, String]) -> String {
  let rendered = self.prompt.render(vars)
  let messages : Array[@llm.Message] = []
  // Prepend memory history if present
  match self.memory {
    Some(m) =>
      for msg in m.load_messages() {
        messages.push(msg)
      }
    None => ()
  }
  // Append rendered prompt messages
  for msg in rendered {
    messages.push(msg)
  }
  // Check cache before LLM call
  let model = self.provider.inner.name()
  let cache_key = LLMChain::build_cache_key(vars, model)
  match self.cache {
    Some(c) =>
      match c.get(cache_key) {
        Some(cached) => {
          // Hit: return cached response, still save to memory
          match self.memory {
            Some(m) => {
              for msg in rendered {
                match msg.role {
                  @llm.Role::User => m.save_message(msg)
                  _ => ()
                }
              }
              m.save_message(@llm.Message::assistant(cached))
            }
            None => ()
          }
          return cached
        }
        None => ()
      }
    None => ()
  }
  // Cache miss: call the model
  let result = @llm.collect_text(self.provider.inner, messages)
  // Store in cache
  match self.cache {
    Some(c) => c.set(cache_key, result)
    None => ()
  }
  // Save user input (last rendered user message) and assistant reply
  match self.memory {
    Some(m) => {
      // Find last user message in rendered
      for msg in rendered {
        match msg.role {
          @llm.Role::User => m.save_message(msg)
          _ => ()
        }
      }
      m.save_message(@llm.Message::assistant(result))
    }
    None => ()
  }
  result
}

///|
/// Run the chain and parse the result with the attached OutputParser.
///
/// Calls `invoke` to get the raw text, then parses it with the
/// configured `output_parser`. Returns `Err` if no parser is attached
/// or parsing fails.
///
/// The parser's `format_instructions` are NOT auto-injected into the
/// prompt; include them manually if needed (e.g. as a system message).
pub fn LLMChain::invoke_and_parse(
  self : LLMChain,
  vars : Map[String, String],
) -> Result[Json, String] {
  let text = self.invoke(vars)
  match self.output_parser {
    Some(p) =>
      match p.parse(text) {
        Ok(json) => Ok(json)
        Err(msg) => {
          let full = "LLMChain output parsing failed: " + msg
          match self.error_logger {
            Some(l) => l.log_parse_error(full, "invoke_and_parse")
            None => ()
          }
          Err(full)
        }
      }
    None =>
      Err(
        "No output parser configured. Use LLMChain::with_output_parser to set one.",
      )
  }
}

///|
/// Run the chain with streaming, calling `on_delta` for each text chunk
/// as it arrives from the model. Returns the full text after completion.
///
/// This is the streaming version of `invoke`. Memory is loaded and saved
/// the same way (user input + full assistant text appended after the
/// stream completes). The `on_delta` callback is invoked for every
/// `TextDelta` event; other stream events are ignored.
///
/// Example:
/// ```moonbit nocheck
/// let result = chain.invoke_stream(vars, fn(delta) {
///   print(delta) // stream to stdout as text arrives
/// })
/// ```
pub fn LLMChain::invoke_stream(
  self : LLMChain,
  vars : Map[String, String],
  on_delta : (String) -> Unit,
) -> String {
  let rendered = self.prompt.render(vars)
  let messages : Array[@llm.Message] = []
  match self.memory {
    Some(m) =>
      for msg in m.load_messages() {
        messages.push(msg)
      }
    None => ()
  }
  for msg in rendered {
    messages.push(msg)
  }
  let buf = StringBuilder::new()
  let handler : @llm.StreamHandler = {
    on_event: fn(event) {
      match event {
        @llm.StreamEvent::TextDelta(s) => {
          buf.write_string(s)
          on_delta(s)
        }
        @llm.StreamEvent::Error(msg) =>
          match self.error_logger {
            Some(l) => l.log_api_error(msg, "LLMChain stream")
            None => ()
          }
        _ => ()
      }
    },
  }
  self.provider.stream(messages, [], handler)
  let result = buf.to_string()
  match self.memory {
    Some(m) => {
      for msg in rendered {
        match msg.role {
          @llm.Role::User => m.save_message(msg)
          _ => ()
        }
      }
      m.save_message(@llm.Message::assistant(result))
    }
    None => ()
  }
  result
}

///|
/// Convert this LLMChain into a `RunnableWrapper[Map[String, String], String]`,
/// enabling LCEL-style composition with other RunnableWrappers via `pipe`.
///
/// Example:
/// ```moonbit nocheck
/// let chain = LLMChain::new(provider, prompt).as_runnable()
/// let post = RunnableWrapper::new(fn(s : String) -> String { s })
/// let composed = chain.pipe(post)
/// composed.invoke(vars)
/// ```
pub fn LLMChain::as_runnable(
  self : LLMChain,
) -> @core.RunnableWrapper[Map[String, String], String] {
  let chain = self
  @core.RunnableWrapper::new(fn(vars : Map[String, String]) -> String {
    chain.invoke(vars)
  })
}

///|
/// Build a cache key from template variables and model name.
fn LLMChain::build_cache_key(
  vars : Map[String, String],
  model : String,
) -> String {
  let entry_count = vars.length()
  if entry_count == 0 {
    return model + ":empty"
  }
  model +
  ":" +
  entry_count.to_string() +
  ":" +
  LLMChain::map_values_concat(vars)
}

///|
/// Concatenate all values from a string map into a single string.
fn LLMChain::map_values_concat(vars : Map[String, String]) -> String {
  let result : Array[String] = [""]
  vars.each(fn(_k : String, v : String) -> Unit { result[0] = result[0] + v })
  result[0]
}
