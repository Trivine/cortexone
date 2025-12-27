"""
Reasoning Agent - Disabled (LLM removed, returns simple analysis)
"""
from typing import Dict, List
import time

class ReasoningAgent:
    def __init__(self):
        """Initialize the reasoning agent (disabled - no LLM)"""
        self.llm = None
        print("ReasoningAgent initialized (disabled - no LLM available)")
    
    def reason_and_recommend(self, question: str, chat_response: str, context: str, document_type: str) -> Dict:
        """
        Simple analysis without LLM (reasoning agent disabled)
        
        Args:
            question: Original user question
            chat_response: Response from the chat agent
            context: Context used for the response
            document_type: Type of documents queried
        
        Returns:
            Dictionary with simple analysis (no LLM processing)
        """
        # Simple heuristics-based analysis
        has_context = context and context.strip() and context != "No relevant documents found."
        confidence = "high" if has_context and len(context) > 200 else "medium" if has_context else "low"
        
        return {
            "reasoning": "Reasoning agent disabled (LLM removed). Using document search only.",
            "confidence": confidence,
            "recommendations": ["Review the document sources provided"] if has_context else ["Try rephrasing your question or check if relevant documents are uploaded"],
            "analysis": f"Found {len(context.split('---')) if has_context else 0} relevant document chunks in {document_type} documents."
        }
    
    def _parse_reasoning_response(self, text: str) -> Dict:
        """Parse the reasoning response into structured format"""
        analysis = {
            "reasoning": text,
            "confidence": "medium",
            "recommendations": [],
            "analysis": text
        }
        
        # Try to extract confidence level
        text_lower = text.lower()
        if "high confidence" in text_lower or "highly confident" in text_lower:
            analysis["confidence"] = "high"
        elif "low confidence" in text_lower or "uncertain" in text_lower:
            analysis["confidence"] = "low"
        
        # Try to extract recommendations
        if "recommendation" in text_lower or "recommend" in text_lower:
            # Simple extraction - look for bullet points or numbered lists
            lines = text.split('\n')
            recommendations = []
            for line in lines:
                line = line.strip()
                if line.startswith(('-', '*', '•')) or (line and line[0].isdigit() and '.' in line[:3]):
                    if "recommend" in line.lower() or len(line) > 20:
                        recommendations.append(line.lstrip('-*•0123456789. '))
            if recommendations:
                analysis["recommendations"] = recommendations[:5]  # Limit to 5 recommendations
        
        return analysis

