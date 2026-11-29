"""web_search: DuckDuckGo text search, formatted for a model to read."""
import asyncio
import logging

logger = logging.getLogger("tools.web_search")

MAX_RESULTS = 5

DESCRIPTION = (
    "Search the web for current information. Use when the user asks about recent "
    "events, facts you're unsure about, current weather, news, or anything requiring "
    "up-to-date information. Returns search result snippets with titles and URLs."
)


def format_results(query: str, results: list[dict]) -> str:
    if not results:
        return f"No web results found for '{query}'. Try a broader or different query."
    lines = [f"Web results for \"{query}\":\n"]
    for i, r in enumerate(results, 1):
        lines.append(f"{i}. {r.get('title', 'No title')}")
        if r.get("href"):
            lines.append(f"   {r['href']}")
        if r.get("body"):
            lines.append(f"   {r['body']}")
    return "\n".join(lines)


async def web_search(query: str) -> str:
    """Search the web. `query`: be specific and include relevant context."""
    if not query.strip():
        return "Error: Empty search query."
    try:
        from ddgs import DDGS
        from ddgs.exceptions import DDGSException
    except ImportError:
        return "Error: ddgs package is not installed."
    try:
        results = await asyncio.to_thread(DDGS().text, query, max_results=MAX_RESULTS)
    except DDGSException as e:
        logger.warning("DuckDuckGo search error for %r: %s", query, e)
        return f"Error: Web search failed — {e}. Try rephrasing your query."
    except Exception as e:
        logger.error("Unexpected web search error for %r: %s", query, e)
        return f"Error: Web search failed ({type(e).__name__}). Try again."
    return format_results(query, results or [])
