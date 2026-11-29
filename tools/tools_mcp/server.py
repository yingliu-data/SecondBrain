"""The `assistant` MCP server: `python -m tools_mcp.server` serves streamable HTTP
on 0.0.0.0:8000 at /mcp/assistant (TOOLS_HOST / TOOLS_PORT / TOOLS_PATH override)."""
import logging
import os

from fastmcp import FastMCP

from tools_mcp.web_search import DESCRIPTION, web_search

mcp = FastMCP("secondbrain-assistant")
mcp.tool(web_search, description=DESCRIPTION)


def main() -> None:
    logging.basicConfig(level=os.environ.get("LOG_LEVEL", "INFO").upper())
    mcp.run(transport="http",
            host=os.environ.get("TOOLS_HOST", "0.0.0.0"),
            port=int(os.environ.get("TOOLS_PORT", "8000")),
            path=os.environ.get("TOOLS_PATH", "/mcp/assistant"))


if __name__ == "__main__":
    main()
