export interface ChatRequest {
  question: string;
  document_type: string;
  n_results?: number;
}

export interface ChatResponse {
  answer: string;
  sources: string[];
  context_used: string;
}

export interface UploadResponse {
  success: boolean;
  document_id?: string;
  document_name?: string;
  document_type?: string;
  chunks_created?: number;
  original_filename?: string;
  error?: string;
}

export interface DocumentSummary {
  total_chunks: number;
  unique_documents: number;
  sources: string[];
}

export interface DocumentsSummaryResponse {
  [key: string]: DocumentSummary;
}

