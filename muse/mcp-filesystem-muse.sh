#!/bin/bash
# muse-code dedicated filesystem MCP launcher.
# separate from the shared heraldstack launcher so a missing dir in the shared
# one (e.g. ~/comfyui) cannot take down a muse session — muse treats any MCP
# startup failure as fatal. lists only directories confirmed to exist.
exec mcp-server-filesystem \
	/home/bryanchasko/code \
	/home/bryanchasko/.kiro \
	/home/bryanchasko/writing \
	/home/bryanchasko/blender-projects
