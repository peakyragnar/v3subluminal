package testharness

import (
	"context"
)

// JSONRPCRequest represents a JSON-RPC 2.0 request.
type JSONRPCRequest struct {
	JSONRPC string         `json:"jsonrpc"`
	ID      int            `json:"id"`
	Method  string         `json:"method"`
	Params  map[string]any `json:"params,omitempty"`
}

// JSONRPCResponse represents a JSON-RPC 2.0 response.
type JSONRPCResponse struct {
	JSONRPC string        `json:"jsonrpc"`
	ID      int           `json:"id"`
	Result  any           `json:"result,omitempty"`
	Error   *JSONRPCError `json:"error,omitempty"`
}

// JSONRPCError represents a JSON-RPC 2.0 error.
type JSONRPCError struct {
	Code    int    `json:"code"`
	Message string `json:"message"`
	Data    any    `json:"data,omitempty"`
}

// MCPClientDriver is a client driver for communicating with an MCP server.
// For testing, it directly invokes the server's HandleRequest method.
// In production, this would use stdio to communicate with a subprocess.
type MCPClientDriver struct {
	server *FakeMCPServer
	nextID int
}

// NewMCPClientDriver creates a new MCP client driver.
func NewMCPClientDriver(server *FakeMCPServer) *MCPClientDriver {
	return &MCPClientDriver{
		server: server,
		nextID: 1,
	}
}

// Call makes a JSON-RPC call to the server.
func (c *MCPClientDriver) Call(ctx context.Context, method string, params map[string]any) (*JSONRPCResponse, error) {
	// Check context cancellation
	select {
	case <-ctx.Done():
		return nil, ctx.Err()
	default:
	}

	// Invoke the server directly (for testing)
	resp := c.server.HandleRequest(method, params)
	if resp != nil {
		resp.ID = c.nextID
	}
	c.nextID++

	return resp, nil
}
