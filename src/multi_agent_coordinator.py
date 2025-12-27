"""
Multi-Agent Coordinator - Coordinates between chat agent and reasoning agent
"""
from typing import Dict
from .chat_engine import ChatEngine
from .reasoning_agent import ReasoningAgent

class MultiAgentCoordinator:
    def __init__(self):
        """Initialize the multi-agent coordinator"""
        self.chat_agent = ChatEngine()
        self.reasoning_agent = ReasoningAgent()
    
    def process_query(self, question: str, document_type: str, n_results: int = None, include_reasoning: bool = False) -> Dict:
        """
        Process a query through the multi-agent system
        
        Args:
            question: User's question
            document_type: Type of documents to query
            n_results: Number of document chunks to retrieve
            include_reasoning: Whether to include reasoning agent analysis
        
        Returns:
            Dictionary with chat response and reasoning analysis
        """
        # Step 1: Chat agent generates initial response
        chat_result = self.chat_agent.chat(
            question=question,
            document_type=document_type,
            n_results=n_results
        )
        
        result = {
            "chat_response": chat_result,
            "question": question,
            "document_type": document_type,
            "agents_used": ["chat_agent"]
        }
        
        # Step 2: Reasoning agent analyzes the response
        if include_reasoning and self.reasoning_agent.llm:
            reasoning_result = self.reasoning_agent.reason_and_recommend(
                question=question,
                chat_response=chat_result["answer"],
                context=chat_result.get("context_used", ""),
                document_type=document_type
            )
            
            result["reasoning"] = reasoning_result
            result["agents_used"].append("reasoning_agent")
            
            # Combine recommendations with the answer if confidence is low
            if reasoning_result.get("confidence") == "low" and reasoning_result.get("recommendations"):
                recommendations_text = "\n\nRecommendations:\n" + "\n".join(f"- {rec}" for rec in reasoning_result["recommendations"][:3])
                result["chat_response"]["answer"] += recommendations_text
        
        return result
    
    def get_chat_only(self, question: str, document_type: str, n_results: int = 5) -> Dict:
        """Get response from chat agent only (without reasoning)"""
        return self.chat_agent.chat(
            question=question,
            document_type=document_type,
            n_results=n_results
        )

