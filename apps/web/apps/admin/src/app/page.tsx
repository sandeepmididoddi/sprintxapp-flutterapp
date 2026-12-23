import { FoundationCard } from "@sprintx/ui";

export default function AdminHomePage() {
  return (
    <main>
      <FoundationCard
        title="SprintX Administration Portal"
        subtitle="Phase 1 — Foundation Placeholder"
      >
        <p>Admin portal shell (Screen ID: FND-ADM-001).</p>
        <p>
          Authentication and server-enforced RBAC will be implemented in Phase 2 before any
          administrative capabilities are exposed.
        </p>
      </FoundationCard>
    </main>
  );
}
