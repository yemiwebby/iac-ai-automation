#!/bin/bash

# GitHub MCP Server Setup Script
# This script sets up the GitHub MCP server for local development

set -e

echo "Setting up GitHub MCP Server..."

# Create GitHub MCP directory
mkdir -p github-mcp
cd github-mcp

# Check if repository already exists
if [ ! -d ".git" ]; then
    echo "Cloning GitHub MCP server repository..."
    git clone https://github.com/peterj/git-pr-mcp.git .
else
    echo "Repository already exists, pulling latest changes..."
    git pull origin main
fi

# Check if .env file exists
if [ ! -f ".env" ]; then
    echo "Creating .env file..."
    cat > .env << EOF
FASTMCP_HOST=0.0.0.0
FASTMCP_PORT=9999
GITHUB_TOKEN=${GITHUB_TOKEN:-your_github_token_here}
EOF
    echo "Please update the GITHUB_TOKEN in github-mcp/.env file"
else
    echo ".env file already exists"
fi

# Check if Python and uv are available
if command -v uv &> /dev/null; then
    echo "uv is available"
    echo ""
    echo "To start the GitHub MCP server, run:"
    echo "cd github-mcp && uv run python main.py"
elif command -v python3 &> /dev/null; then
    echo "Python3 is available, but uv is recommended"
    echo "Install uv with: curl -LsSf https://astral.sh/uv/install.sh | sh"
    echo ""
    echo "Alternatively, you can try:"
    echo "cd github-mcp && python3 -m pip install -r requirements.txt && python3 main.py"
else
    echo "Warning: Python is not available. Please install Python 3.8+ and uv"
    echo "Install uv with: curl -LsSf https://astral.sh/uv/install.sh | sh"
fi

echo ""
echo "GitHub MCP server setup complete!"
echo "Server will be available at: http://localhost:9999"
