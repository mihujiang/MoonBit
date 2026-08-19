///|
/// White-box tests for MCPClient error logging.

///|
test "MCPClient with_error_logger logs transport failures" {
  let logger = @observability.ErrorLogger::new()
  let client = MCPClient::new(fn(_request : String) -> String {
      "Error: connection refused"
    })
    |> MCPClient::with_error_logger(logger)
  let is_err = match client.initialize() {
    Ok(_) => false
    Err(_) => true
  }
  inspect(is_err, content="true")
  inspect(logger.total_errors(), content="1")
  inspect(logger.count(NetworkError), content="1")
}

///|
test "MCPClient with_error_logger logs malformed responses" {
  let logger = @observability.ErrorLogger::new()
  let client = MCPClient::new(fn(_request : String) -> String {
      "not json at all"
    })
    |> MCPClient::with_error_logger(logger)
  let _ = client.initialize()
  inspect(logger.total_errors(), content="1")
  inspect(logger.count(ApiError), content="1")
}

///|
test "MCPClient with_error_logger stays silent on success" {
  let logger = @observability.ErrorLogger::new()
  let client = MCPClient::new(fn(_request : String) -> String {
      "{\"jsonrpc\":\"2.0\",\"id\":1,\"result\":{\"protocolVersion\":\"2024-11-05\"}}"
    })
    |> MCPClient::with_error_logger(logger)
  let ok = match client.initialize() {
    Ok(_) => true
    Err(_) => false
  }
  inspect(ok, content="true")
  inspect(logger.total_errors(), content="0")
}

///|
test "MCPClient list_tools and call_tool work end to end" {
  let logger = @observability.ErrorLogger::new()
  let client = MCPClient::new(fn(request : String) -> String {
      if request.contains("tools/list") {
        "{\"jsonrpc\":\"2.0\",\"id\":1,\"result\":{\"tools\":[{\"name\":\"echo\",\"description\":\"Echo input\",\"inputSchema\":{}}]}}"
      } else if request.contains("tools/call") {
        "{\"jsonrpc\":\"2.0\",\"id\":2,\"result\":{\"content\":[{\"type\":\"text\",\"text\":\"hi\"}]}}"
      } else {
        "{\"jsonrpc\":\"2.0\",\"id\":0,\"result\":{}}"
      }
    })
    |> MCPClient::with_error_logger(logger)
  let tools = client.list_tools()
  let tool_count = match tools {
    Ok(defs) => defs.length()
    Err(_) => -1
  }
  inspect(tool_count, content="1")
  let called = client.call_tool(
    "echo",
    @json.parse("{\"text\":\"hi\"}") catch {
      _ => Json::null()
    },
  )
  let ok = match called {
    Ok(_) => true
    Err(_) => false
  }
  inspect(ok, content="true")
  inspect(logger.total_errors(), content="0")
}
