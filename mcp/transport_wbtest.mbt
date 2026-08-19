///|
/// White-box tests for concrete MCP transports.

///|
test "sse_transport posts request and returns body on success" {
  let seen_method : Array[String] = [""]
  let seen_body : Array[String] = [""]
  let transport = sse_transport_with("https://mcp.example.com/mcp", 30, fn(
    _url,
    m,
    _headers,
    body,
    _timeout,
    ok,
    _err,
  ) {
    seen_method[0] = m
    seen_body[0] = body
    ok("{\"result\":\"ok\"}")
  })
  let out = transport("{\"jsonrpc\":\"2.0\"}")
  inspect(out, content="{\"result\":\"ok\"}")
  inspect(seen_method[0], content="POST")
  inspect(seen_body[0], content="{\"jsonrpc\":\"2.0\"}")
}

///|
test "sse_transport prefixes errors" {
  let transport = sse_transport_with("https://mcp.example.com/mcp", 30, fn(
    _url,
    _method,
    _headers,
    _body,
    _timeout,
    _ok,
    err,
  ) {
    err("connection refused")
  })
  let out = transport("{}")
  inspect(out, content="Error: connection refused")
}

///|
test "sse_transport forwards timeout and url" {
  let seen_url : Array[String] = [""]
  let seen_timeout : Array[Int] = [0]
  let transport = sse_transport_with("https://mcp.example.com/mcp", 15, fn(
    url,
    _method,
    _headers,
    _body,
    timeout,
    _ok,
    _err,
  ) {
    seen_url[0] = url
    seen_timeout[0] = timeout
  })
  let _ = transport("{}")
  inspect(seen_url[0], content="https://mcp.example.com/mcp")
  inspect(seen_timeout[0], content="15")
}
