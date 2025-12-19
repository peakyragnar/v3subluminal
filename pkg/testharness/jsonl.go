package testharness

import (
	"bufio"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"strings"
)

// MaxLineSize is the maximum allowed line size for JSONL parsing.
// Per Interface Pack §1.10, MAX_INSPECT_BYTES = 1_048_576 (1 MiB).
const MaxLineSize = 1024 * 1024 // 1 MiB

// ParseJSONL parses JSONL from a reader and returns a slice of events.
// Per Interface Pack §1.1:
// - One JSON object per line
// - UTF-8 encoding
// - Newline \n terminator
// - Event producers MUST NOT emit multi-line JSON
//
// This parser enforces single-line JSON by:
// 1. Reading line by line (not allowing JSON to span lines)
// 2. Rejecting lines that don't parse as complete JSON objects
// 3. Enforcing max line size per §1.10
func ParseJSONL(r io.Reader) ([]map[string]any, error) {
	scanner := bufio.NewScanner(r)
	// Set max buffer size
	buf := make([]byte, MaxLineSize)
	scanner.Buffer(buf, MaxLineSize)

	var events []map[string]any
	lineNum := 0

	for scanner.Scan() {
		lineNum++
		line := scanner.Text()

		// Skip empty lines
		if strings.TrimSpace(line) == "" {
			continue
		}

		// Check for multi-line JSON indicators at the start of a line
		// A line starting with spaces/tabs followed by field indicators suggests
		// this is a continuation of multi-line JSON
		trimmed := strings.TrimSpace(line)
		if isMultiLineJSONFragment(trimmed, lineNum) {
			return nil, fmt.Errorf("line %d: invalid single-line JSON (appears to be multi-line JSON fragment)", lineNum)
		}

		// Parse the line as JSON
		var event map[string]any
		if err := json.Unmarshal([]byte(line), &event); err != nil {
			return nil, fmt.Errorf("line %d: invalid JSON: %w", lineNum, err)
		}

		events = append(events, event)
	}

	if err := scanner.Err(); err != nil {
		// Check if it's a buffer too small error
		if errors.Is(err, bufio.ErrTooLong) {
			return nil, fmt.Errorf("line exceeds maximum allowed size (%d bytes)", MaxLineSize)
		}
		return nil, fmt.Errorf("reading JSONL: %w", err)
	}

	return events, nil
}

// isMultiLineJSONFragment detects if a line is likely part of multi-line JSON.
// Per Interface Pack §1.1: "Event producers MUST NOT emit multi-line JSON."
func isMultiLineJSONFragment(line string, lineNum int) bool {
	// If this is line 1, check if it's an incomplete JSON object
	if lineNum == 1 {
		// A single opening brace with no closing brace on the same line,
		// followed by content that isn't a complete object
		if line == "{" {
			return true
		}
		// Check if line ends with opening brace (pretty-printed start)
		if strings.HasSuffix(line, "{") && len(line) > 1 {
			// This could be "{" or "fieldname: {" - latter is valid in single line
			// If it's just "{", it's multi-line
			trimmed := strings.TrimSpace(line)
			if trimmed == "{" {
				return true
			}
		}
	}

	// Lines that start with "key": or just have a key without opening brace
	// suggest continuation of multi-line JSON
	if strings.HasPrefix(line, "\"") && strings.Contains(line, ":") {
		// Could be part of multi-line JSON like:
		//   "key": "value",
		// But we need context - on its own this is invalid anyway
		// The JSON parser will reject it if it's incomplete
		return false
	}

	// A closing brace alone suggests end of multi-line JSON
	if line == "}" {
		return true
	}

	return false
}
