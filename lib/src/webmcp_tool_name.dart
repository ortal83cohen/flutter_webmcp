final RegExp _toolNamePattern = RegExp(r'^[A-Za-z0-9_.-]{1,128}$');

/// Whether [name] satisfies the WebMCP tool-name grammar.
bool isValidWebMcpToolName(String name) => _toolNamePattern.hasMatch(name);
