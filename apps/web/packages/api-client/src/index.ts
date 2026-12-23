import type { ApiHealthResponse } from "@sprintx/types";

export interface SprintXClientOptions {
  baseUrl: string;
  fetchImpl?: typeof fetch;
}

export function normalizeBaseUrl(url: string): string {
  return url.replace(/\/+$/, "");
}

export function createSprintXClient(options: SprintXClientOptions) {
  const baseUrl = normalizeBaseUrl(options.baseUrl);
  const fetcher = options.fetchImpl ?? fetch;

  return {
    async getHealth(): Promise<ApiHealthResponse> {
      const response = await fetcher(`${baseUrl}/health`, {
        headers: { Accept: "application/json" },
      });
      if (!response.ok) {
        throw new Error(`Health check failed with status ${response.status}`);
      }
      return (await response.json()) as ApiHealthResponse;
    },
  };
}
