import pytest
from fastmcp import Client

from tools_mcp import web_search as ws
from tools_mcp.server import mcp


class FakeDDGS:
    results = [{"title": "T1", "href": "https://a.example", "body": "first"},
               {"title": "T2", "href": "", "body": ""}]

    def text(self, query, max_results=5):
        assert max_results == ws.MAX_RESULTS
        return self.results


@pytest.fixture
def fake_ddgs(monkeypatch):
    import ddgs
    monkeypatch.setattr(ddgs, "DDGS", FakeDDGS)


async def test_empty_query():
    assert (await ws.web_search("  ")).startswith("Error: Empty")


async def test_formats_results(fake_ddgs):
    out = await ws.web_search("hello")
    assert out.startswith('Web results for "hello"')
    assert "1. T1\n   https://a.example\n   first" in out
    assert "2. T2" in out and "   \n" not in out


def test_no_results():
    assert "No web results" in ws.format_results("q", [])


async def test_served_over_mcp(fake_ddgs):
    """The tool is registered on the FastMCP app with its name and description."""
    async with Client(mcp) as client:
        tools = {t.name: t for t in await client.list_tools()}
        assert "web_search" in tools
        assert tools["web_search"].description == ws.DESCRIPTION
        assert "query" in tools["web_search"].inputSchema["properties"]
        result = await client.call_tool("web_search", {"query": "hello"})
        assert "1. T1" in (result.content[0].text if result.content else str(result.data))
