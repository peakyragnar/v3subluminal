package testharness

import (
	"context"
	"io"
	"strings"
	"testing"
	"time"
)

// setupStdioPipes creates a client/server pair connected via pipes for stdio round-trip testing.
// This exercises true JSON encoding/decoding and line framing across the wire.
func setupStdioPipes(t *testing.T, ctx context.Context) *MCPClientDriver {
	t.Helper()

	// Create pipes: client writes to serverIn, server writes to clientIn
	serverInReader, serverInWriter := io.Pipe()
	clientInReader, clientInWriter := io.Pipe()

	server := NewFakeMCPServer()

	// Run server in background goroutine
	go func() {
		err := server.RunStdio(ctx, serverInReader, clientInWriter)
		// Close writer when done so client reads EOF
		clientInWriter.Close()
		if err != nil && ctx.Err() == nil {
			t.Logf("server error: %v", err)
		}
	}()

	// Cleanup on test completion
	t.Cleanup(func() {
		serverInWriter.Close()
		serverInReader.Close()
		clientInReader.Close()
	})

	return NewMCPClientDriver(clientInReader, serverInWriter)
}

// TestMCP_ToolsList tests that the fake MCP server returns a tools list.
// This exercises true stdio round-trip: request is JSON-encoded, sent over pipe,
// parsed by server, response JSON-encoded, sent back, and parsed by client.
func TestMCP_ToolsList(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	client := setupStdioPipes(t, ctx)

	resp, err := client.Call(ctx, "tools/list", nil)
	if err != nil {
		t.Fatalf("tools/list failed: %v", err)
	}

	result, ok := resp.Result.(map[string]any)
	if !ok {
		t.Fatalf("expected result to be map, got %T", resp.Result)
	}

	tools, ok := result["tools"].([]any)
	if !ok {
		t.Fatalf("expected tools array, got %T", result["tools"])
	}

	if len(tools) == 0 {
		t.Fatal("expected at least one tool in tools/list response")
	}

	// Check that the echo tool exists
	found := false
	for _, tool := range tools {
		toolMap, ok := tool.(map[string]any)
		if !ok {
			continue
		}
		if toolMap["name"] == "echo" {
			found = true
			break
		}
	}
	if !found {
		t.Error("expected to find 'echo' tool in tools/list")
	}
}

// TestMCP_ToolsCall_Echo tests a round-trip tools/call with the deterministic echo tool.
// This exercises true stdio round-trip: request is JSON-encoded, sent over pipe,
// parsed by server, response JSON-encoded, sent back, and parsed by client.
func TestMCP_ToolsCall_Echo(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	client := setupStdioPipes(t, ctx)

	// Call the echo tool with a message
	params := map[string]any{
		"name": "echo",
		"arguments": map[string]any{
			"message": "hello",
		},
	}

	resp, err := client.Call(ctx, "tools/call", params)
	if err != nil {
		t.Fatalf("tools/call failed: %v", err)
	}

	if resp.Error != nil {
		t.Fatalf("unexpected error in response: %+v", resp.Error)
	}

	result, ok := resp.Result.(map[string]any)
	if !ok {
		t.Fatalf("expected result to be map, got %T", resp.Result)
	}

	content, ok := result["content"].([]any)
	if !ok {
		t.Fatalf("expected content array, got %T", result["content"])
	}

	if len(content) == 0 {
		t.Fatal("expected non-empty content array")
	}

	// Check that the echo response contains our message
	contentItem, ok := content[0].(map[string]any)
	if !ok {
		t.Fatalf("expected content item to be map, got %T", content[0])
	}

	text, ok := contentItem["text"].(string)
	if !ok {
		t.Fatalf("expected text to be string, got %T", contentItem["text"])
	}

	if !strings.Contains(text, "hello") {
		t.Errorf("expected echo response to contain 'hello', got: %s", text)
	}
}

// TestMCP_ToolsCall_UnknownTool tests that calling an unknown tool returns an error.
func TestMCP_ToolsCall_UnknownTool(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	client := setupStdioPipes(t, ctx)

	params := map[string]any{
		"name":      "nonexistent_tool",
		"arguments": map[string]any{},
	}

	resp, err := client.Call(ctx, "tools/call", params)
	if err != nil {
		t.Fatalf("tools/call failed: %v", err)
	}

	if resp.Error == nil {
		t.Fatal("expected error for unknown tool, got nil")
	}
}

// TestMCP_InvalidMethod tests that an invalid method returns an error.
func TestMCP_InvalidMethod(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	client := setupStdioPipes(t, ctx)

	resp, err := client.Call(ctx, "invalid/method", nil)
	if err != nil {
		t.Fatalf("call failed: %v", err)
	}

	if resp.Error == nil {
		t.Fatal("expected error for invalid method, got nil")
	}

	// JSON-RPC method not found error code is -32601
	if resp.Error.Code != -32601 {
		t.Errorf("expected error code -32601, got %d", resp.Error.Code)
	}
}
