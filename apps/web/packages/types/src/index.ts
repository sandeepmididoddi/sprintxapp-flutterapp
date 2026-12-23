export interface ApiHealthResponse {
  status: "ok";
  service: string;
  environment: string;
  version: string;
}

export interface ApiErrorDetail {
  loc: Array<string | number>;
  msg: string;
  type: string;
}

export interface ApiErrorEnvelope {
  error: {
    code: string;
    message: string;
    details: ApiErrorDetail[];
    request_id: string | null;
  };
}
