"""
Streamlit UI Application
"""
import streamlit as st
import os
import tempfile
from pathlib import Path
from document_service import DocumentService
from chat_engine import ChatEngine
from config import DOCUMENT_TYPES, ALLOWED_EXTENSIONS, MAX_FILE_SIZE

# Page configuration
st.set_page_config(
    page_title="CortexOne Agent",
    page_icon="🤖",
    layout="wide",
    initial_sidebar_state="expanded"
)

# Initialize services
@st.cache_resource
def init_services():
    """Initialize document service and chat engine"""
    return DocumentService(), ChatEngine()

document_service, chat_engine = init_services()

# Custom CSS
st.markdown("""
    <style>
    .main-header {
        font-size: 2.5rem;
        font-weight: bold;
        color: #1f77b4;
        text-align: center;
        margin-bottom: 2rem;
    }
    .stButton>button {
        width: 100%;
        background-color: #1f77b4;
        color: white;
        border-radius: 5px;
        padding: 0.5rem 1rem;
    }
    .chat-message {
        padding: 1rem;
        border-radius: 0.5rem;
        margin-bottom: 1rem;
    }
    .user-message {
        background-color: #e3f2fd;
        margin-left: 20%;
    }
    .assistant-message {
        background-color: #f5f5f5;
        margin-right: 20%;
    }
    </style>
""", unsafe_allow_html=True)

def main():
    """Main application"""
    st.markdown('<h1 class="main-header">🤖 CortexOne Agent</h1>', unsafe_allow_html=True)
    
    # Sidebar for document upload
    with st.sidebar:
        st.header("📄 Document Management")
        
        # Document upload section
        st.subheader("Upload Document")
        uploaded_file = st.file_uploader(
            "Choose a PDF file",
            type=['pdf'],
            help="Upload a PDF document to add to the knowledge base"
        )
        
        document_type = st.selectbox(
            "Document Type",
            DOCUMENT_TYPES,
            help="Select the type of document"
        )
        
        if st.button("Process Document", type="primary"):
            if uploaded_file is not None:
                # Check file size
                if uploaded_file.size > MAX_FILE_SIZE:
                    st.error(f"File size exceeds maximum allowed size of {MAX_FILE_SIZE / 1024 / 1024}MB")
                else:
                    with st.spinner("Processing document..."):
                        # Save uploaded file temporarily
                        with tempfile.NamedTemporaryFile(delete=False, suffix=".pdf") as tmp_file:
                            tmp_file.write(uploaded_file.getvalue())
                            tmp_path = tmp_file.name
                        
                        try:
                            result = document_service.upload_and_process(
                                file_path=tmp_path,
                                document_type=document_type,
                                original_filename=uploaded_file.name
                            )
                            
                            if result["success"]:
                                st.success(f"✅ Document processed successfully!")
                                st.info(f"Created {result['chunks_created']} chunks")
                                # Clear cache to refresh data
                                st.cache_data.clear()
                            else:
                                st.error(f"❌ Error: {result.get('error', 'Unknown error')}")
                        except Exception as e:
                            st.error(f"❌ Error processing document: {str(e)}")
                        finally:
                            # Clean up temporary file
                            if os.path.exists(tmp_path):
                                os.unlink(tmp_path)
            else:
                st.warning("Please upload a PDF file first")
        
        st.divider()
        
        # Document summary
        st.subheader("📊 Database Summary")
        summary = document_service.get_documents_summary()
        
        for doc_type, info in summary.items():
            with st.expander(f"{doc_type} Documents"):
                st.metric("Total Chunks", info["total_chunks"])
                st.metric("Unique Documents", info["unique_documents"])
                if info["sources"]:
                    st.write("**Sources:**")
                    for source in info["sources"]:
                        st.write(f"• {source}")
    
    # Main content area
    tab1, tab2 = st.tabs(["💬 Chat", "📚 Documents"])
    
    with tab1:
        st.header("Chat with Your Documents")
        
        # Context selection
        col1, col2 = st.columns([3, 1])
        with col1:
            selected_context = st.selectbox(
                "Select Document Context",
                DOCUMENT_TYPES,
                help="Choose which type of documents to query",
                key="chat_context"
            )
        
        with col2:
            n_results = st.number_input(
                "Retrieval Count",
                min_value=1,
                max_value=10,
                value=5,
                help="Number of document chunks to retrieve"
            )
        
        # Initialize chat history
        if "messages" not in st.session_state:
            st.session_state.messages = []
        
        if "chat_context_history" not in st.session_state:
            st.session_state.chat_context_history = []
        
        # Display chat history
        chat_container = st.container()
        with chat_container:
            for i, message in enumerate(st.session_state.messages):
                role = message["role"]
                content = message["content"]
                context = message.get("context", "General")
                
                if role == "user":
                    with st.chat_message("user"):
                        st.write(content)
                        if context != selected_context:
                            st.caption(f"Context: {context}")
                else:
                    with st.chat_message("assistant"):
                        st.write(content)
                        if message.get("sources"):
                            with st.expander("📎 Sources"):
                                for source in message["sources"]:
                                    st.write(f"• {source}")
        
        # Chat input
        user_input = st.chat_input("Ask a question about your documents...")
        
        if user_input:
            # Add user message to history
            st.session_state.messages.append({
                "role": "user",
                "content": user_input,
                "context": selected_context
            })
            
            # Display user message
            with st.chat_message("user"):
                st.write(user_input)
            
            # Generate response
            with st.chat_message("assistant"):
                with st.spinner("Thinking..."):
                    try:
                        response = chat_engine.chat(
                            question=user_input,
                            document_type=selected_context,
                            n_results=n_results
                        )
                        
                        st.write(response["answer"])
                        
                        if response.get("sources"):
                            with st.expander("📎 Sources"):
                                for source in response["sources"]:
                                    st.write(f"• {source}")
                        
                        # Add assistant message to history
                        st.session_state.messages.append({
                            "role": "assistant",
                            "content": response["answer"],
                            "sources": response.get("sources", []),
                            "context": selected_context
                        })
                    except Exception as e:
                        error_msg = f"Error: {str(e)}"
                        st.error(error_msg)
                        st.session_state.messages.append({
                            "role": "assistant",
                            "content": error_msg,
                            "context": selected_context
                        })
            
            # Rerun to update chat history
            st.rerun()
        
        # Clear chat button
        if st.button("Clear Chat History"):
            st.session_state.messages = []
            st.rerun()
    
    with tab2:
        st.header("Document Database")
        
        view_type = st.selectbox(
            "View documents by type",
            ["All"] + DOCUMENT_TYPES,
            key="doc_view_type"
        )
        
        doc_type = None if view_type == "All" else view_type
        summary = document_service.get_documents_summary(doc_type)
        
        for doc_type_name, info in summary.items():
            st.subheader(f"{doc_type_name} Documents")
            col1, col2 = st.columns(2)
            with col1:
                st.metric("Total Chunks", info["total_chunks"])
            with col2:
                st.metric("Unique Documents", info["unique_documents"])
            
            if info["sources"]:
                st.write("**Uploaded Documents:**")
                for source in info["sources"]:
                    st.write(f"📄 {source}")
            else:
                st.info("No documents uploaded yet for this type.")
            st.divider()

if __name__ == "__main__":
    main()

