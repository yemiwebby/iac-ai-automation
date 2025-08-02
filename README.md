# AI-Powered Infrastructure as Code Automation

This project demonstrates how to automate infrastructure changes using AI agents and CircleCI. The system accepts natural language requests and converts them into production-ready Terraform configurations.

## Architecture

- **Local Development**: AI agents run via Docker (Kagent platform)
- **Infrastructure Code**: Terraform configurations in `/terraform`
- **CI/CD Pipeline**: CircleCI with validation, security scanning, and cost analysis
- **Version Control**: GitHub with automated pull requests

## Quick Start

1. **Clone and Setup**:

   ```bash
   git clone https://github.com/yourusername/iac-ai-automation.git
   cd iac-ai-automation
   cp .env.example .env
   # Edit .env with your API keys
   ```

2. **Start AI Agents**:

   ```bash
   docker network create kagent-network
   docker run -d --name kagent --network kagent-network -p 8082:8082 -e OPENAI_API_KEY=$OPENAI_API_KEY kagent/kagent:latest
   ```

3. **Setup MCP Servers**:

   ```bash
   chmod +x scripts/setup-github-mcp.sh
   export GITHUB_TOKEN=your_token_here
   ./scripts/setup-github-mcp.sh
   ```

4. **Connect to CircleCI**:
   - Link this repository to CircleCI
   - Configure AWS credentials in CircleCI contexts

## Usage

1. Access Kagent dashboard at http://localhost:8082
2. Create the three AI agents as described in the tutorial
3. Make natural language infrastructure requests
4. AI agents will generate Terraform code and create pull requests
5. CircleCI validates, scans, and deploys changes

## Project Structure

```

```

iac-ai-automation/
├── terraform/ # Infrastructure code
├── .circleci/ # CI/CD pipeline
├── scripts/ # Setup automation
├── configs/ # Agent configurations
├── github-mcp/ # MCP server (auto-generated)
└── .env # Environment variables (local)

```

## Features

- Natural language to infrastructure conversion
- Automated security scanning with tfsec
- Cost analysis with Infracost
- Pull request automation
- Multi-stage deployment pipeline
- Manual approval gates

For detailed setup instructions, see the [full tutorial](tutorial-revised.md).
```

## Quick Start

1. Follow the setup instructions in `tutorial.md`
2. Configure your environment variables
3. Choose between local Docker setup or Kubernetes deployment
4. Create and configure your AI agents
5. Test the system with natural language infrastructure requests

## Prerequisites

- OpenAI API key
- GitHub account and personal access token
- Docker Desktop (for local setup) OR Kubernetes cluster
- Basic familiarity with Terraform and Git

## Environment Variables

**For Production/CI:** Set environment variables in CircleCI contexts (aws-dev, aws-prod)
**For Local Development:** Copy `.env.example` to `.env` and add your local development credentials

**Never commit real secrets to the repository.**

## Key Components

- **Kagent**: AI agent orchestration platform
- **MCP Servers**: Model Context Protocol servers for AWS and GitHub integration
- **Three AI Agents**: Terraform Agent, GitHub Agent, and AWS IAC Orchestrator

See `tutorial.md` for detailed setup instructions and examples.
