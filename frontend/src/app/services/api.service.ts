import { Injectable } from '@angular/core';
import { HttpClient, HttpHeaders } from '@angular/common/http';
import { Observable } from 'rxjs';
import { ChatRequest, ChatResponse, UploadResponse, DocumentsSummaryResponse } from '../models/api.models';

@Injectable({
  providedIn: 'root'
})
export class ApiService {
  // ECS Fargate ALB URL (deployed backend)
  // Using API Gateway (HTTPS) to avoid mixed content issues
  // API Gateway proxies to ALB (HTTP)
  // IMPORTANT: Must use HTTPS API Gateway, not HTTP ALB, because CloudFront serves over HTTPS
  // Browsers block HTTP requests from HTTPS pages (mixed content security)
  private apiUrl = 'https://drvs1annqb.execute-api.us-east-1.amazonaws.com/dev/api';
  // DO NOT use ALB directly (HTTP) - browsers will block HTTP requests from HTTPS pages:
  // private apiUrl = 'http://cortexone-agent-dev-alb-1652941540.us-east-1.elb.amazonaws.com/api';
  // For local development, use: 'http://localhost:8000/api'

  constructor(private http: HttpClient) { }

  getDocumentTypes(): Observable<{ document_types: string[] }> {
    return this.http.get<{ document_types: string[] }>(`${this.apiUrl}/document-types`);
  }

  uploadDocument(file: File, documentType: string): Observable<UploadResponse> {
    const formData = new FormData();
    formData.append('file', file);
    formData.append('document_type', documentType);

    return this.http.post<UploadResponse>(`${this.apiUrl}/upload`, formData);
  }

  chat(request: ChatRequest): Observable<ChatResponse> {
    return this.http.post<ChatResponse>(`${this.apiUrl}/chat`, request);
  }

  getDocumentsSummary(documentType?: string): Observable<DocumentsSummaryResponse> {
    const url = documentType 
      ? `${this.apiUrl}/documents?document_type=${documentType}`
      : `${this.apiUrl}/documents`;
    return this.http.get<DocumentsSummaryResponse>(url);
  }
}

