#!/bin/bash

# KGX Development Environment Setup Script
# This script sets up a development environment using UV

set -e

echo "🚀 Setting up KGX development environment with UV..."

# Check if UV is installed
if ! command -v uv &> /dev/null; then
    echo "📦 UV not found. Installing UV..."
    if command -v curl &> /dev/null; then
        curl -LsSf https://astral.sh/uv/install.sh | sh
    elif command -v wget &> /dev/null; then
        wget -qO- https://astral.sh/uv/install.sh | sh
    else
        echo "❌ Error: Neither curl nor wget is available. Please install UV manually:"
        echo "   Visit https://docs.astral.sh/uv/getting-started/installation/"
        exit 1
    fi

    # Reload shell to get UV in PATH
    export PATH="$HOME/.cargo/bin:$PATH"

    if ! command -v uv &> /dev/null; then
        echo "❌ Error: UV installation failed. Please install manually."
        exit 1
    fi
fi

echo "✅ UV found: $(uv --version)"

# Install all dependencies including dev tools
echo "📚 Installing dependencies..."
uv sync --all-extras

# Set up pre-commit hooks if available
if uv run python -c "import pre_commit" 2>/dev/null; then
    echo "🪝 Setting up pre-commit hooks..."
    uv run pre-commit install
    echo "✅ Pre-commit hooks installed"
fi

# Check if Docker is available for Neo4j testing
if command -v docker &> /dev/null; then
    echo "🐳 Docker found - you can use 'make docker-neo4j-test' to start Neo4j containers"
else
    echo "⚠️  Docker not found - Neo4j integration tests will be skipped"
fi

echo ""
echo "🎉 Development environment setup complete!"
echo ""
echo "📋 Quick commands:"
echo "   uv run kgx --help          # Run KGX CLI"
echo "   uv run pytest              # Run tests"
echo "   uv run ruff check .        # Lint code"
echo "   uv run black .             # Format code"
echo "   make help                  # See all available make targets"
echo ""
echo "🔧 To activate the environment in your shell:"
echo "   source .venv/bin/activate  # Unix/Linux/macOS"
echo "   .venv\\Scripts\\activate     # Windows"
echo ""
echo "Happy coding! 🐍"
