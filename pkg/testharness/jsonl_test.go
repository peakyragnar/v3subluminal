package testharness

import (
	"strings"
	"testing"
)

// TestJSONL_SingleLineValid tests that valid single-line JSON is parsed correctly.
// Per Interface Pack §1.1: "One JSON object per line."
func TestJSONL_SingleLineValid(t *testing.T) {
	input := `{"v":"0.1.0","type":"run_start","ts":"2025-01-01T00:00:00Z"}
{"v":"0.1.0","type":"run_end","ts":"2025-01-01T00:01:00Z"}
`
	events, err := ParseJSONL(strings.NewReader(input))
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if len(events) != 2 {
		t.Fatalf("expected 2 events, got %d", len(events))
	}
	if events[0]["type"] != "run_start" {
		t.Errorf("expected type run_start, got %v", events[0]["type"])
	}
	if events[1]["type"] != "run_end" {
		t.Errorf("expected type run_end, got %v", events[1]["type"])
	}
}

// TestJSONL_MultiLineReject tests that multi-line JSON is rejected.
// Per Interface Pack §1.1: "Event producers MUST NOT emit multi-line JSON."
func TestJSONL_MultiLineReject(t *testing.T) {
	// Multi-line JSON (pretty-printed) MUST be rejected
	multiLineJSON := `{
  "v": "0.1.0",
  "type": "run_start"
}
`
	_, err := ParseJSONL(strings.NewReader(multiLineJSON))
	if err == nil {
		t.Fatal("expected error for multi-line JSON, got nil")
	}
	if !strings.Contains(err.Error(), "multi-line") && !strings.Contains(err.Error(), "invalid") {
		t.Errorf("expected error mentioning multi-line or invalid JSON, got: %v", err)
	}
}

// TestJSONL_EmptyLinesIgnored tests that empty lines are skipped.
func TestJSONL_EmptyLinesIgnored(t *testing.T) {
	input := `{"v":"0.1.0","type":"run_start"}

{"v":"0.1.0","type":"run_end"}
`
	events, err := ParseJSONL(strings.NewReader(input))
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if len(events) != 2 {
		t.Fatalf("expected 2 events (empty lines skipped), got %d", len(events))
	}
}

// TestJSONL_MaxLineSizeEnforced tests bounded inspection per Interface Pack §1.10.
// MAX_INSPECT_BYTES = 1_048_576 (1 MiB). Parser should reject excessively long lines.
func TestJSONL_MaxLineSizeEnforced(t *testing.T) {
	// Create a line that exceeds max allowed size
	// For the skeleton, we use a smaller limit (64 KiB) to detect oversized lines
	oversize := `{"data":"` + strings.Repeat("x", MaxLineSize+1000) + `"}`
	_, err := ParseJSONL(strings.NewReader(oversize))
	if err == nil {
		t.Fatal("expected error for oversized line, got nil")
	}
	if !strings.Contains(err.Error(), "exceeds") && !strings.Contains(err.Error(), "too long") {
		t.Errorf("expected error mentioning line size, got: %v", err)
	}
}
