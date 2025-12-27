import { Component, OnInit } from '@angular/core';
import { ApiService } from '../../services/api.service';
import { DocumentsSummaryResponse, DocumentSummary } from '../../models/api.models';

@Component({
  selector: 'app-document-management',
  templateUrl: './document-management.component.html',
  styleUrls: ['./document-management.component.css']
})
export class DocumentManagementComponent implements OnInit {
  selectedType: string = 'all';
  documentTypes: string[] = [];
  summary: DocumentsSummaryResponse = {};
  loading: boolean = false;
  error: string = '';

  constructor(private apiService: ApiService) { }

  ngOnInit() {
    this.loadDocumentTypes();
    this.loadSummary();
  }

  loadDocumentTypes() {
    this.apiService.getDocumentTypes().subscribe({
      next: (response) => {
        this.documentTypes = response.document_types;
      },
      error: (err) => {
        console.error('Error loading document types:', err);
      }
    });
  }

  loadSummary() {
    this.loading = true;
    this.error = '';
    
    const documentType = this.selectedType === 'all' ? undefined : this.selectedType;
    
    this.apiService.getDocumentsSummary(documentType).subscribe({
      next: (response) => {
        this.summary = response;
        this.loading = false;
      },
      error: (err) => {
        this.error = err.error?.detail || 'Failed to load document summary';
        this.loading = false;
        console.error('Error loading summary:', err);
      }
    });
  }

  onTypeChange() {
    this.loadSummary();
  }

  getSummaryEntries(): Array<{type: string, data: DocumentSummary}> {
    return Object.entries(this.summary).map(([type, data]) => ({
      type,
      data
    }));
  }

  hasDocuments(): boolean {
    return Object.keys(this.summary).length > 0 && 
           Object.values(this.summary).some(s => s.total_chunks > 0);
  }
}

