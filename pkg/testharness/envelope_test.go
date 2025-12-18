package testharness

import (
	"testing"
	"time"
)

// TestValidateEnvelope_AllRequired tests validation of all required fields per Interface Pack §1.3.
func TestValidateEnvelope_AllRequired(t *testing.T) {
	validEvent := map[string]any{
		"v":        "0.1.0",
		"type":     "run_start",
		"ts":       "2025-01-01T00:00:00Z",
		"run_id":   "run-123",
		"agent_id": "agent-456",
		"client":   "claude",
		"env":      "dev",
		"source": map[string]any{
			"host_id": "host-abc",
			"proc_id": "proc-def",
			"shim_id": "shim-ghi",
		},
	}

	err := ValidateEnvelope(validEvent)
	if err != nil {
		t.Errorf("expected valid envelope to pass, got error: %v", err)
	}
}

// TestValidateEnvelope_MissingField tests that missing required fields are detected.
func TestValidateEnvelope_MissingField(t *testing.T) {
	testCases := []struct {
		name    string
		event   map[string]any
		missing string
	}{
		{
			name: "missing v",
			event: map[string]any{
				"type":     "run_start",
				"ts":       "2025-01-01T00:00:00Z",
				"run_id":   "run-123",
				"agent_id": "agent-456",
				"client":   "claude",
				"env":      "dev",
				"source":   map[string]any{"host_id": "h", "proc_id": "p", "shim_id": "s"},
			},
			missing: "v",
		},
		{
			name: "missing type",
			event: map[string]any{
				"v":        "0.1.0",
				"ts":       "2025-01-01T00:00:00Z",
				"run_id":   "run-123",
				"agent_id": "agent-456",
				"client":   "claude",
				"env":      "dev",
				"source":   map[string]any{"host_id": "h", "proc_id": "p", "shim_id": "s"},
			},
			missing: "type",
		},
		{
			name: "missing source.shim_id",
			event: map[string]any{
				"v":        "0.1.0",
				"type":     "run_start",
				"ts":       "2025-01-01T00:00:00Z",
				"run_id":   "run-123",
				"agent_id": "agent-456",
				"client":   "claude",
				"env":      "dev",
				"source":   map[string]any{"host_id": "h", "proc_id": "p"},
			},
			missing: "source.shim_id",
		},
	}

	for _, tc := range testCases {
		t.Run(tc.name, func(t *testing.T) {
			err := ValidateEnvelope(tc.event)
			if err == nil {
				t.Errorf("expected error for missing %s, got nil", tc.missing)
			}
		})
	}
}

// TestValidateEnvelope_InvalidTimestamp tests that invalid timestamps are detected.
func TestValidateEnvelope_InvalidTimestamp(t *testing.T) {
	event := map[string]any{
		"v":        "0.1.0",
		"type":     "run_start",
		"ts":       "not-a-timestamp",
		"run_id":   "run-123",
		"agent_id": "agent-456",
		"client":   "claude",
		"env":      "dev",
		"source":   map[string]any{"host_id": "h", "proc_id": "p", "shim_id": "s"},
	}

	err := ValidateEnvelope(event)
	if err == nil {
		t.Error("expected error for invalid timestamp, got nil")
	}
}

// TestMakeEnvelope_CreatesValid tests that MakeEnvelope produces a valid envelope.
func TestMakeEnvelope_CreatesValid(t *testing.T) {
	envelope := MakeEnvelope("run_start", "run-123", "agent-456")

	// Should have all required fields
	err := ValidateEnvelope(envelope)
	if err != nil {
		t.Errorf("MakeEnvelope should produce valid envelope, got error: %v", err)
	}

	// Check type was set correctly
	if envelope["type"] != "run_start" {
		t.Errorf("expected type run_start, got %v", envelope["type"])
	}

	// Check timestamp is valid RFC3339
	ts, ok := envelope["ts"].(string)
	if !ok {
		t.Fatal("ts should be string")
	}
	_, err = time.Parse(time.RFC3339, ts)
	if err != nil {
		t.Errorf("ts should be valid RFC3339: %v", err)
	}
}
