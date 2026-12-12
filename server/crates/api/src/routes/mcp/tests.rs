//! Unit tests for the MCP endpoint's helpers.

use super::split_resource;

#[test]
fn splits_the_resource_into_origin_and_path() {
    assert_eq!(
        split_resource("https://schplitt.example/mcp"),
        ("https://schplitt.example", "/mcp")
    );
    assert_eq!(
        split_resource("https://example.com/schplitt/mcp"),
        ("https://example.com", "/schplitt/mcp")
    );
    assert_eq!(
        split_resource("http://localhost:8080/mcp"),
        ("http://localhost:8080", "/mcp")
    );
}
