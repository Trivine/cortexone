import { Component, OnInit, ViewChild, ElementRef } from '@angular/core';
import { ApiService } from '../../services/api.service';
import { ChatRequest, ChatResponse } from '../../models/api.models';

interface Message {
  role: 'user' | 'assistant';
  content: string;
  sources?: string[];
  timestamp: Date;
}

@Component({
  selector: 'app-chat',
  templateUrl: './chat.component.html',
  styleUrls: ['./chat.component.css']
})
export class ChatComponent implements OnInit {
  @ViewChild('chatContainer') private chatContainer!: ElementRef;
  
  messages: Message[] = [];
  question: string = '';
  documentType: string = 'HR';
  documentTypes: string[] = [];
  nResults: number = 5;
  isLoading: boolean = false;
  error: string = '';

  constructor(private apiService: ApiService) { }

  ngOnInit() {
    this.loadDocumentTypes();
    this.addWelcomeMessage();
  }

  ngAfterViewChecked() {
    this.scrollToBottom();
  }

  scrollToBottom(): void {
    try {
      this.chatContainer.nativeElement.scrollTop = this.chatContainer.nativeElement.scrollHeight;
    } catch (err) {
      console.error('Error scrolling to bottom:', err);
    }
  }

  loadDocumentTypes() {
    this.apiService.getDocumentTypes().subscribe({
      next: (response) => {
        this.documentTypes = response.document_types;
        if (this.documentTypes.length > 0 && !this.documentTypes.includes(this.documentType)) {
          this.documentType = this.documentTypes[0];
        }
      },
      error: (err) => {
        console.error('Error loading document types:', err);
      }
    });
  }

  addWelcomeMessage() {
    this.messages.push({
      role: 'assistant',
      content: 'Hello! I\'m your AI assistant. I can answer questions about your uploaded documents. Please select a document type and ask me anything!',
      timestamp: new Date()
    });
  }

  sendMessage() {
    if (!this.question.trim() || this.isLoading) {
      return;
    }

    const userQuestion = this.question.trim();
    this.question = '';
    this.error = '';

    // Add user message
    this.messages.push({
      role: 'user',
      content: userQuestion,
      timestamp: new Date()
    });

    // Show loading state
    this.isLoading = true;

    // Send chat request
    const request: ChatRequest = {
      question: userQuestion,
      document_type: this.documentType,
      n_results: this.nResults
    };

    this.apiService.chat(request).subscribe({
      next: (response: ChatResponse) => {
        this.isLoading = false;
        this.messages.push({
          role: 'assistant',
          content: response.answer,
          sources: response.sources,
          timestamp: new Date()
        });
      },
      error: (err) => {
        this.isLoading = false;
        this.error = err.error?.detail || 'Failed to get response. Please try again.';
        this.messages.push({
          role: 'assistant',
          content: 'Sorry, I encountered an error. Please try again.',
          timestamp: new Date()
        });
        console.error('Chat error:', err);
      }
    });
  }

  clearChat() {
    this.messages = [];
    this.addWelcomeMessage();
    this.error = '';
  }

  onEnterKey(event: KeyboardEvent) {
    if (event.key === 'Enter' && !event.shiftKey) {
      event.preventDefault();
      this.sendMessage();
    }
  }
}

