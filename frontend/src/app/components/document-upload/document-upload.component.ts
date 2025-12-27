import { Component, OnInit } from '@angular/core';
import { ApiService } from '../../services/api.service';
import { UploadResponse } from '../../models/api.models';

@Component({
  selector: 'app-document-upload',
  templateUrl: './document-upload.component.html',
  styleUrls: ['./document-upload.component.css']
})
export class DocumentUploadComponent implements OnInit {
  selectedFile: File | null = null;
  documentType: string = 'HR';
  documentTypes: string[] = [];
  uploading: boolean = false;
  uploadResult: UploadResponse | null = null;
  error: string = '';

  constructor(private apiService: ApiService) { }

  ngOnInit() {
    this.loadDocumentTypes();
  }

  loadDocumentTypes() {
    this.apiService.getDocumentTypes().subscribe({
      next: (response) => {
        this.documentTypes = response.document_types;
        if (this.documentTypes.length > 0) {
          this.documentType = this.documentTypes[0];
        }
      },
      error: (err) => {
        console.error('Error loading document types:', err);
        this.error = 'Failed to load document types';
      }
    });
  }

  onFileSelected(event: Event) {
    const input = event.target as HTMLInputElement;
    if (input.files && input.files.length > 0) {
      const file = input.files[0];
      if (file.type === 'application/pdf') {
        this.selectedFile = file;
        this.error = '';
      } else {
        this.error = 'Please select a PDF file';
        this.selectedFile = null;
      }
    }
  }

  uploadDocument() {
    if (!this.selectedFile) {
      this.error = 'Please select a file to upload';
      return;
    }

    this.uploading = true;
    this.error = '';
    this.uploadResult = null;

    this.apiService.uploadDocument(this.selectedFile, this.documentType).subscribe({
      next: (response) => {
        this.uploading = false;
        this.uploadResult = response;
        if (response.success) {
          this.selectedFile = null;
          // Reset file input
          const fileInput = document.getElementById('fileInput') as HTMLInputElement;
          if (fileInput) {
            fileInput.value = '';
          }
        } else {
          this.error = response.error || 'Upload failed';
        }
      },
      error: (err) => {
        this.uploading = false;
        this.error = err.error?.detail || 'Failed to upload document';
        console.error('Upload error:', err);
      }
    });
  }

  getFileName(): string {
    return this.selectedFile?.name || 'No file selected';
  }
}

