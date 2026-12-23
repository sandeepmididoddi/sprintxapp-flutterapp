import { FoundationCard } from "@sprintx/ui";

export default function HomePage() {
  const environment = process.env.NEXT_PUBLIC_ENVIRONMENT ?? "local";
  return (
    <main>
      <FoundationCard
        title="SprintX Global Systems"
        subtitle="Inspire. Innovate. Impact. Initiate. Start's Here."
      >
        <p>User web application shell (Screen ID: FND-WEB-001 — Phase 1 Foundation).</p>
        <p>Environment: {environment}</p>
        <p>Product screens will be added following the approved screen-first inventory.</p>
      </FoundationCard>
    </main>
  );
}
