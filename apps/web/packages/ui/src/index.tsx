import type { ReactNode } from "react";

export interface FoundationCardProps {
  title: string;
  subtitle?: string;
  children?: ReactNode;
}

export function FoundationCard({ title, subtitle, children }: FoundationCardProps) {
  return (
    <section
      style={{
        maxWidth: "44rem",
        margin: "3rem auto",
        padding: "2rem",
        border: "1px solid #d4d4d8",
        borderRadius: "0.75rem",
        fontFamily: "system-ui, -apple-system, sans-serif",
      }}
    >
      <h1 style={{ fontSize: "1.75rem", margin: 0 }}>{title}</h1>
      {subtitle ? (
        <p style={{ color: "#52525b", marginTop: "0.5rem" }}>{subtitle}</p>
      ) : null}
      <div style={{ marginTop: "1.25rem", lineHeight: 1.6 }}>{children}</div>
    </section>
  );
}
