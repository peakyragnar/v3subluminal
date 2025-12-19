package testharness

import (
	"bufio"
	"context"
	"encoding/json"
	"io"
)

// FakeMCPServer is a minimal fake MCP server for testing.
// It implements tools/list and tools/call with one deterministic "echo" tool.
type FakeMCPServer struct{}

// NewFakeMCPServer creates a new fake MCP server.
func NewFakeMCPServer() *FakeMCPServer {
	return &FakeMCPServer{}
}

// RunStdio runs the MCP server over stdio, reading newline-delimited JSON-RPC
// requests from r and writing responses to w. This enables true stdio round-trip
// testing that exercises JSON encoding/decoding and line framing.
func (s *FakeMCPServer) RunStdio(ctx context.Context, r io.Reader, w io.Writer) error {
	scanner := bufio.NewScanner(r)
	buf := make([]byte, MaxLineSize)
	scanner.Buffer(buf, MaxLineSize)

	for scanner.Scan() {
		select {
		case <-ctx.Done():
			return ctx.Err()
		default:
		}

		line := scanner.Text()
		if line == "" {
			continue
		}

		var req JSONRPCRequest
		if err := json.Unmarshal([]byte(line), &req); err != nil {
			resp := &JSONRPCResponse{
				JSONRPC: "2.0",
				Error: &JSONRPCError{
					Code:    -32700,
					Message: "Parse error: " + err.Error(),
				},
			}
			if err := s.writeResponse(w, resp); err != nil {
				return err
			}
			continue
		}

		resp := s.HandleRequest(req.Method, req.Params)
		resp.ID = req.ID

		if err := s.writeResponse(w, resp); err != nil {
			return err
		}
	}

	return scanner.Err()
}

// writeResponse writes a JSON-RPC response as a single line.
func (s *FakeMCPServer) writeResponse(w io.Writer, resp *JSONRPCResponse) error {
	data, err := json.Marshal(resp)
	if err != nil {
		return err
	}
	_, err = w.Write(append(data, '\n'))
	return err
}

// HandleRequest handles a JSON-RPC request and returns a response.
func (s *FakeMCPServer) HandleRequest(method string, params map[string]any) *JSONRPCResponse {
	switch method {
	case "tools/list":
		return s.handleToolsList()
	case "tools/call":
		return s.handleToolsCall(params)
	default:
		return &JSONRPCResponse{
			JSONRPC: "2.0",
			Error: &JSONRPCError{
				Code:    -32601, // Method not found
				Message: "Method not found: " + method,
			},
		}
	}
}

// handleToolsList returns the list of available tools.
func (s *FakeMCPServer) handleToolsList() *JSONRPCResponse {
	// Use []any to match JSON unmarshaling behavior
	tools := []any{
		map[string]any{
			"name":        "echo",
			"description": "Echoes the input message back",
			"inputSchema": map[string]any{
				"type": "object",
				"properties": map[string]any{
					"message": map[string]any{
						"type":        "string",
						"description": "The message to echo",
					},
				},
				"required": []string{"message"},
			},
		},
	}

	return &JSONRPCResponse{
		JSONRPC: "2.0",
		Result: map[string]any{
			"tools": tools,
		},
	}
}

// handleToolsCall handles a tools/call request.
func (s *FakeMCPServer) handleToolsCall(params map[string]any) *JSONRPCResponse {
	if params == nil {
		return &JSONRPCResponse{
			JSONRPC: "2.0",
			Error: &JSONRPCError{
				Code:    -32602, // Invalid params
				Message: "Missing params",
			},
		}
	}

	toolName, ok := params["name"].(string)
	if !ok {
		return &JSONRPCResponse{
			JSONRPC: "2.0",
			Error: &JSONRPCError{
				Code:    -32602,
				Message: "Missing tool name",
			},
		}
	}

	args, _ := params["arguments"].(map[string]any)

	switch toolName {
	case "echo":
		return s.handleEcho(args)
	default:
		return &JSONRPCResponse{
			JSONRPC: "2.0",
			Error: &JSONRPCError{
				Code:    -32602,
				Message: "Unknown tool: " + toolName,
			},
		}
	}
}

// handleEcho handles the echo tool call.
func (s *FakeMCPServer) handleEcho(args map[string]any) *JSONRPCResponse {
	message := ""
	if args != nil {
		if msg, ok := args["message"].(string); ok {
			message = msg
		}
	}

	// Use []any to match JSON unmarshaling behavior
	return &JSONRPCResponse{
		JSONRPC: "2.0",
		Result: map[string]any{
			"content": []any{
				map[string]any{
					"type": "text",
					"text": "Echo: " + message,
				},
			},
		},
	}
}
