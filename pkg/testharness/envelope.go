package testharness

import (
	"fmt"
	"time"
)

// RequiredEnvelopeFields lists the top-level required fields per Interface Pack §1.3.
var RequiredEnvelopeFields = []string{"v", "type", "ts", "run_id", "agent_id", "client", "env", "source"}

// RequiredSourceFields lists the required fields within source per Interface Pack §1.3.
var RequiredSourceFields = []string{"host_id", "proc_id", "shim_id"}

// ValidateEnvelope validates that an event has all required envelope fields
// per Interface Pack §1.3.
//
// Required fields:
// - v (string): interface pack version
// - type (string): event type
// - ts (string): RFC3339 timestamp
// - run_id (string)
// - agent_id (string)
// - client (string)
// - env (string)
// - source (object): {host_id, proc_id, shim_id}
func ValidateEnvelope(event map[string]any) error {
	// Check top-level required fields
	for _, field := range RequiredEnvelopeFields {
		if _, ok := event[field]; !ok {
			return fmt.Errorf("missing required field: %s", field)
		}
	}

	// Validate ts is valid RFC3339
	ts, ok := event["ts"].(string)
	if !ok {
		return fmt.Errorf("ts must be a string")
	}
	if _, err := time.Parse(time.RFC3339, ts); err != nil {
		return fmt.Errorf("ts must be valid RFC3339: %w", err)
	}

	// Validate source object
	source, ok := event["source"].(map[string]any)
	if !ok {
		return fmt.Errorf("source must be an object")
	}

	for _, field := range RequiredSourceFields {
		if _, ok := source[field]; !ok {
			return fmt.Errorf("missing required field: source.%s", field)
		}
	}

	return nil
}

// MakeEnvelope creates a new event envelope with required fields populated.
// This is a helper for tests and event producers.
func MakeEnvelope(eventType, runID, agentID string) map[string]any {
	return map[string]any{
		"v":        "0.1.0",
		"type":     eventType,
		"ts":       time.Now().UTC().Format(time.RFC3339),
		"run_id":   runID,
		"agent_id": agentID,
		"client":   "unknown",
		"env":      "dev",
		"source": map[string]any{
			"host_id": "test-host",
			"proc_id": "test-proc",
			"shim_id": "test-shim",
		},
	}
}
