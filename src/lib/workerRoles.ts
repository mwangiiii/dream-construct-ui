// Common trade roles shown as dropdown suggestions on worker-add / edit forms.
//
// This list is NOT authoritative or restrictive. workers.role is a text column
// (migration 20261127120000_workers_role_to_text) — any value is accepted. The
// list exists only to make quick picks easy for the admin / PM; typing a role
// that is not in this list is fine and will save as-is.
//
// Kept as a single shared constant so the admin Firm Workers form and the PM
// per-project Workers form offer the same suggestions.

export const WORKER_ROLE_SUGGESTIONS: string[] = [
  "mason",
  "carpenter",
  "electrician",
  "plumber",
  "painter",
  "welder",
  "laborer",
  "supervisor",
  "foreman",
  "engineer",
  "site_manager",
  "safety_officer",
  "quality_inspector",
  "heavy_equipment_operator",
  "concrete_finisher",
  "steel_worker",
  "scaffolder",
  "roofer",
  "glazier",
  "insulator",
  "drywaller",
  "flooring_installer",
  "landscaper",
  "demolition_worker",
  "crane_operator",
  "pipefitter",
  "hvac_technician",
  "tile_setter",
  "cost_estimator",
];
