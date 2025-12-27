# CortexOne Agent - Architecture Diagram

## System Architecture Overview

```mermaid
graph TB
    subgraph "Frontend Layer"
        UI[Angular Frontend]
    end
    
    subgraph "API Layer"
        API[FastAPI / Lambda Handler]
        MC[Multi-Agent Coordinator]
    end
    
    subgraph "Agent Layer"
        CA[Chat Agent]
        RA[Reasoning Agent]
    end
    
    subgraph "Data Layer"
        VDB[(Vector Database<br/>ChromaDB)]
        PDF[PDF Processor]
        DS[Document Service]
    end
    
    subgraph "LLM Services"
        OLLAMA[Ollama LLM]
        EMB[Embeddings<br/>Sentence Transformers]
    end
    
    UI -->|HTTP Request| API
    API -->|Orchestrate| MC
    MC -->|1. Query| CA
    CA -->|Search| VDB
    VDB -->|Retrieve| EMB
    CA -->|Generate Response| OLLAMA
    CA -->|Return Answer| MC
    MC -->|2. Analyze| RA
    RA -->|Reason About Response| OLLAMA
    RA -->|Return Analysis| MC
    MC -->|Combined Result| API
    API -->|JSON Response| UI
    
    PDF -->|Process Documents| DS
    DS -->|Store Chunks| VDB
    DS -->|Generate Embeddings| EMB
```

## Multi-Agent Interaction Flow

```mermaid
sequenceDiagram
    participant User
    participant API
    participant Coordinator as Multi-Agent Coordinator
    participant ChatAgent as Chat Agent
    participant ReasoningAgent as Reasoning Agent
    participant VectorDB as Vector Database
    participant LLM as Ollama LLM
    
    User->>API: POST /api/chat {question, document_type}
    API->>Coordinator: process_query(question, include_reasoning=true)
    
    Note over Coordinator: Step 1: Chat Agent Processing
    Coordinator->>ChatAgent: chat(question, document_type)
    ChatAgent->>VectorDB: search(query, document_type)
    VectorDB-->>ChatAgent: relevant_chunks
    ChatAgent->>LLM: Generate answer with context
    LLM-->>ChatAgent: answer
    ChatAgent-->>Coordinator: {answer, sources, context}
    
    Note over Coordinator: Step 2: Reasoning Agent Analysis
    Coordinator->>ReasoningAgent: reason_and_recommend(question, answer, context)
    ReasoningAgent->>LLM: Analyze response quality
    LLM-->>ReasoningAgent: reasoning analysis
    ReasoningAgent-->>Coordinator: {reasoning, confidence, recommendations}
    
    Note over Coordinator: Step 3: Combine Results
    Coordinator->>Coordinator: Merge chat response + reasoning
    Coordinator-->>API: Combined result with reasoning
    API-->>User: {answer, reasoning, confidence, recommendations}
```

## Detailed Agent Architecture

```mermaid
graph LR
    subgraph "Multi-Agent Coordinator"
        MC[Coordinator<br/>orchestrates workflow]
    end
    
    subgraph "Chat Agent"
        CA[ChatEngine]
        VDB_Search[Vector Search]
        Prompt[Prompt Template]
        Context[Context Formatter]
    end
    
    subgraph "Reasoning Agent"
        RA[ReasoningAgent]
        Analyzer[Response Analyzer]
        Recommender[Recommendation Engine]
    end
    
    subgraph "Vector Database"
        Collection[Document Collections<br/>HR, Legal, Architecture]
        Embeddings[(Embeddings)]
        Metadata[(Metadata)]
    end
    
    MC -->|1. Process Query| CA
    CA -->|Search| VDB_Search
    VDB_Search -->|Query| Collection
    Collection -->|Retrieve| Embeddings
    CA -->|Format| Context
    CA -->|Generate| Prompt
    Prompt -->|LLM Request| LLM1[Ollama]
    LLM1 -->|Answer| CA
    CA -->|Response| MC
    
    MC -->|2. Analyze| RA
    RA -->|Evaluate| Analyzer
    Analyzer -->|LLM Request| LLM2[Ollama]
    LLM2 -->|Analysis| Analyzer
    Analyzer -->|Extract| Recommender
    Recommender -->|Recommendations| RA
    RA -->|Analysis| MC
    
    MC -->|Combined Result| API[API Response]
```

## Document Processing Flow

```mermaid
flowchart TD
    Start[User Uploads PDF] --> Upload[API: /api/upload]
    Upload --> Validate{Validate File}
    Validate -->|Invalid| Error[Return Error]
    Validate -->|Valid| Process[Document Service]
    Process --> Extract[PDF Processor<br/>Extract Text]
    Extract --> Chunk[Chunk Text<br/>LangChain Splitter]
    Chunk --> Embed[Generate Embeddings<br/>Sentence Transformers]
    Embed --> Store[Store in ChromaDB<br/>by Document Type]
    Store --> Success[Return Success<br/>with chunk count]
    
    style Start fill:#e1f5ff
    style Success fill:#d4edda
    style Error fill:#f8d7da
```

## Complete System Flow

```mermaid
graph TB
    subgraph "User Interaction"
        Upload[Upload PDF Document]
        Query[Ask Question]
    end
    
    subgraph "Document Processing Pipeline"
        PDF[PDF Processor]
        Chunk[Text Chunking]
        Embed[Embedding Generation]
        VectorStore[(Vector Store<br/>ChromaDB)]
    end
    
    subgraph "Query Processing Pipeline"
        API[API Endpoint]
        Coordinator[Multi-Agent Coordinator]
        ChatAgent[Chat Agent]
        VectorSearch[Vector Search]
        ReasoningAgent[Reasoning Agent]
        Response[Combined Response]
    end
    
    subgraph "LLM Services"
        Ollama[Ollama LLM]
        EmbedModel[Sentence Transformers]
    end
    
    Upload --> PDF
    PDF --> Chunk
    Chunk --> Embed
    Embed --> EmbedModel
    EmbedModel --> VectorStore
    
    Query --> API
    API --> Coordinator
    Coordinator -->|Step 1| ChatAgent
    ChatAgent --> VectorSearch
    VectorSearch --> VectorStore
    VectorSearch --> EmbedModel
    ChatAgent --> Ollama
    Ollama --> ChatAgent
    ChatAgent --> Coordinator
    Coordinator -->|Step 2| ReasoningAgent
    ReasoningAgent --> Ollama
    Ollama --> ReasoningAgent
    ReasoningAgent --> Coordinator
    Coordinator --> Response
    Response --> API
    API --> Query
```

## Agent Decision Flow

```mermaid
flowchart TD
    Start[User Query] --> CheckReasoning{include_reasoning?}
    
    CheckReasoning -->|No| ChatOnly[Chat Agent Only]
    CheckReasoning -->|Yes| MultiAgent[Multi-Agent Flow]
    
    ChatOnly --> VectorSearch[Vector Search]
    VectorSearch --> Generate[Generate Answer]
    Generate --> Return[Return Response]
    
    MultiAgent --> ChatStep[1. Chat Agent]
    ChatStep --> ChatSearch[Vector Search]
    ChatSearch --> ChatGen[Generate Answer]
    ChatGen --> ReasonStep[2. Reasoning Agent]
    
    ReasonStep --> Analyze[Analyze Response]
    Analyze --> Confidence{Confidence Level?}
    
    Confidence -->|High| HighConf[Return with High Confidence]
    Confidence -->|Medium| MedConf[Return with Recommendations]
    Confidence -->|Low| LowConf[Return with Enhanced Recommendations]
    
    HighConf --> Combine[Combine Results]
    MedConf --> Combine
    LowConf --> Combine
    
    Combine --> FinalReturn[Return Combined Response]
    
    style Start fill:#e1f5ff
    style Return fill:#d4edda
    style FinalReturn fill:#d4edda
    style HighConf fill:#d4edda
    style MedConf fill:#fff3cd
    style LowConf fill:#f8d7da
```

## Component Interaction Details

```mermaid
classDiagram
    class MultiAgentCoordinator {
        -ChatEngine chat_agent
        -ReasoningAgent reasoning_agent
        +process_query(question, document_type, include_reasoning)
        +get_chat_only(question, document_type)
    }
    
    class ChatEngine {
        -VectorDBManager vector_db
        -ChatOllama llm
        -ChatPromptTemplate prompt_template
        +chat(question, document_type, n_results)
        +format_context(search_results)
    }
    
    class ReasoningAgent {
        -ChatOllama llm
        +reason_and_recommend(question, chat_response, context, document_type)
        -_parse_reasoning_response(text)
    }
    
    class VectorDBManager {
        -ChromaDB client
        -HuggingFaceEmbeddings embeddings
        +add_documents(document_type, texts, metadatas, ids)
        +search(document_type, query, n_results)
        -_get_cached_embedding(query)
    }
    
    class DocumentService {
        -PDFProcessor pdf_processor
        -VectorDBManager vector_db
        +upload_and_process(file_path, document_type, original_filename)
        +get_documents_summary(document_type)
    }
    
    MultiAgentCoordinator --> ChatEngine : uses
    MultiAgentCoordinator --> ReasoningAgent : uses
    ChatEngine --> VectorDBManager : uses
    DocumentService --> VectorDBManager : uses
    DocumentService --> PDFProcessor : uses
```

## Data Flow Architecture

```mermaid
graph LR
    subgraph "Input"
        PDF[PDF Files]
        Query[User Questions]
    end
    
    subgraph "Processing"
        P1[PDF Processing]
        P2[Text Extraction]
        P3[Chunking]
        P4[Embedding]
        P5[Vector Storage]
    end
    
    subgraph "Query Processing"
        Q1[Query Embedding]
        Q2[Vector Search]
        Q3[Context Retrieval]
        Q4[LLM Generation]
    end
    
    subgraph "Reasoning"
        R1[Response Analysis]
        R2[Confidence Assessment]
        R3[Recommendation Generation]
    end
    
    subgraph "Output"
        Answer[Final Answer]
        Reasoning[Reasoning Analysis]
        Recs[Recommendations]
    end
    
    PDF --> P1 --> P2 --> P3 --> P4 --> P5
    Query --> Q1 --> Q2 --> Q3 --> Q4
    Q4 --> R1 --> R2 --> R3
    Q4 --> Answer
    R2 --> Reasoning
    R3 --> Recs
```

