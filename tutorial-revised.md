# Automating Infrastructure as Code Changes with AI Agents and CircleCI

Managing infrastructure changes manually is a bottleneck that slows down development teams. Writing [Terraform](https://www.terraform.io/) configurations from scratch, ensuring they follow best practices, remembering security requirements, and coordinating pull requests across team members creates friction in your deployment pipeline.

What if you could describe infrastructure changes in plain English and have them automatically converted into production-ready Terraform code, validated for security and cost, then deployed through a proper CI/CD pipeline?

In this tutorial, you'll build an AI-powered system that accepts natural language requests like "add a load balancer to my AWS infrastructure" and automatically generates Terraform configurations, creates [GitHub](https://github.com/) pull requests, and uses [CircleCI](https://circleci.com/) to validate, test, and deploy your infrastructure changes safely.

## What You'll Build

By the end of this tutorial, you'll have a complete automated pipeline that converts natural language into infrastructure. You'll create three specialized AI agents that work together: a Terraform Agent that generates [AWS](https://aws.amazon.com/) infrastructure code following best practices, a GitHub Agent that handles version control and pull requests, and an [AWS IAC Orchestrator](https://kagent.dev/) that coordinates the entire workflow.

The system integrates with CircleCI to provide automated validation, security scanning with [tfsec](https://github.com/aquasecurity/tfsec), cost analysis with [Infracost](https://www.infracost.io/), and staged deployments with manual approval gates. This gives you the benefits of AI-generated infrastructure while maintaining the safety nets and quality controls your team needs for production deployments.

## Prerequisites

Before diving in, make sure you have:

- An [OpenAI API key](https://platform.openai.com/api-keys) with available credits
- A [GitHub account](https://github.com/signup) (where you'll create the tutorial repository) and [Personal Access Token](https://github.com/settings/tokens) with `repo` and `public_repo` scopes
- A [CircleCI account](https://circleci.com/signup/) connected to your GitHub
- [Docker Desktop](https://docs.docker.com/desktop/) installed and running (for local development)
- Basic familiarity with Terraform, Git, and AWS concepts
- An AWS account with IAM permissions for the resources you plan to create

For this tutorial, we'll focus on the local Docker setup to keep things simple, but the system can be deployed to any Kubernetes cluster for production use.

## Project Setup

Start by creating a project structure that supports both the AI agents and CircleCI automation:

```bash
mkdir iac-ai-automation
cd iac-ai-automation
```

Create the directory structure for your project:

```bash
mkdir -p terraform/examples configs scripts .circleci
```

Initialize git and create essential files:

```bash
git init
touch README.md .gitignore .env.example
```

Create a `.gitignore` file to keep sensitive data out of version control:

```gitignore
# Environment variables
.env
.env.local

# Terraform
*.tfstate
*.tfstate.*
.terraform/
.terraform.lock.hcl
terraform.tfplan
terraform.tfvars

# AI agent workspace
github-mcp/

# CircleCI artifacts
artifacts/
test-results/
```

## Environment Configuration

Create an `.env.example` file that documents the required environment variables:

```bash
# OpenAI Configuration
OPENAI_API_KEY=your_openai_api_key_here

# GitHub Configuration
GITHUB_TOKEN=your_github_personal_access_token_here
GITHUB_REPO_URL=https://github.com/yourusername/iac-ai-automation

# AWS Configuration (for local Terraform testing)
AWS_ACCESS_KEY_ID=your_aws_access_key_here
AWS_SECRET_ACCESS_KEY=your_aws_secret_key_here
AWS_DEFAULT_REGION=us-east-1
```

**Important**: For production CI/CD, you'll store these values in CircleCI project environment variables, not in `.env` files. We'll cover that setup later.

## Push Project to GitHub

Now push your local project to GitHub to enable CircleCI integration:

```bash
# Create a new repository on GitHub named 'iac-ai-automation', then:
git remote add origin https://github.com/yourusername/iac-ai-automation.git
git branch -M main
git push -u origin main
```

Create the initial Terraform configuration that AI agents will build upon:

```bash
cat > terraform/main.tf << 'EOF'
terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "us-east-1"
}

# Basic VPC configuration
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name        = "main-vpc"
    Environment = "demo"
    ManagedBy   = "ai-agent"
  }
}

# Internet Gateway
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name        = "main-igw"
    Environment = "demo"
    ManagedBy   = "ai-agent"
  }
}

# Public Subnet
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true

  tags = {
    Name        = "public-subnet"
    Environment = "demo"
    Type        = "public"
    ManagedBy   = "ai-agent"
  }
}

# Data source for availability zones
data "aws_availability_zones" "available" {
  state = "available"
}

# Outputs
output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main.id
}

output "public_subnet_id" {
  description = "ID of the public subnet"
  value       = aws_subnet.public.id
}
EOF
```

Commit and push this initial configuration:

```bash
git add terraform/main.tf
git commit -m "Add initial Terraform configuration"
git push origin main
```

## Setting Up Required Credentials

Now that your repository exists, you'll need to obtain the necessary API keys and tokens for the integrations.

### GitHub Personal Access Token

1. Go to [GitHub Settings > Personal Access Tokens](https://github.com/settings/tokens)
2. Click "Generate new token (classic)"
3. Give it a descriptive name like "IAC AI Automation"
4. Select these scopes:
   - `repo` (Full control of private repositories)
   - `public_repo` (Access public repositories)
5. Click "Generate token"
6. **Important**: Copy the token immediately - you won't see it again

### AWS Access Keys

1. Log in to [AWS Console](https://console.aws.amazon.com/)
2. Go to IAM > Users
3. Create a new user or select existing user
4. Attach policies for the resources you plan to create (start with `PowerUserAccess` for testing)
5. Go to Security Credentials tab
6. Create Access Key > Choose "Command Line Interface (CLI)"
7. Copy both the Access Key ID and Secret Access Key

**Security Note**: These credentials have broad AWS permissions. In production, use more restrictive IAM policies.

### Infracost API Key

1. Go to [infracost.io](https://infracost.io) and sign up for a free account
2. After signing up, you'll receive an API key via email
3. Or get it from your dashboard at [dashboard.infracost.io](https://dashboard.infracost.io)
4. The free tier includes 10,000 resources per month

## Setting Up the AI Agent Platform

We'll use [Kagent](https://kagent.dev/) as our AI agent orchestration platform. For this tutorial, we'll run it locally with Docker to keep setup simple.

### Why Docker locally + AWS for infrastructure?

Running Kagent locally with Docker keeps your setup costs low, you're only paying for OpenAI API calls and AWS resources you actually deploy. The alternative would be running Kagent on AWS EKS or another cloud platform, which adds ongoing costs for the orchestration layer itself. Meanwhile, AWS remains your target platform where the actual infrastructure (VPCs, load balancers, databases) gets created from your AI-generated Terraform code.

### Run Kagent with Docker

Start Kagent using Docker:

```bash
# Create a network for our services
docker network create kagent-network

# Run Kagent with your OpenAI API key
docker run -d \
  --name kagent \
  --network kagent-network \
  -p 8082:8082 \
  -e OPENAI_API_KEY=$OPENAI_API_KEY \
  kagent/kagent:latest
```

Access the Kagent dashboard at [http://localhost:8082](http://localhost:8082). You should see the interface where you can create and manage your AI agents.

**TODO** I will add screenshot of the Kagent dashboard here.

## Setting Up MCP Servers

Model Context Protocol (MCP) servers give your AI agents specific capabilities. You'll need two servers: one for AWS/Terraform expertise and one for GitHub operations.

### AWS Terraform MCP Server

The AWS MCP server provides Terraform best practices and AWS documentation. In the Kagent dashboard, add a new tool server with these settings:

- **Name**: `aws-terraform-mcp`
- **Server URL**: `https://awslabs.github.io/mcp/servers/terraform-mcp-server/`
- **Description**: `AWS Terraform best practices and module analysis`

TODO: Show the server in the Kagent dashboard and ensure it's connected.

### GitHub MCP Server Setup

Set up the GitHub MCP server for repository operations. Create a setup script:

```bash
# Create the setup script
cat > scripts/setup-github-mcp.sh << 'EOF'
#!/bin/bash

echo "Setting up GitHub MCP Server..."

mkdir -p github-mcp
cd github-mcp

if [ ! -d ".git" ]; then
    git clone https://github.com/peterj/git-pr-mcp.git .
else
    git pull origin main
fi

if [ ! -f ".env" ]; then
    cat > .env << ENVEOF
FASTMCP_HOST=0.0.0.0
FASTMCP_PORT=9999
GITHUB_TOKEN=${GITHUB_TOKEN}
ENVEOF
fi

echo "GitHub MCP server setup complete!"
echo "To start: cd github-mcp && uv run python main.py"
EOF

chmod +x scripts/setup-github-mcp.sh
```

Run the setup script:

```bash
export GITHUB_TOKEN=your_github_token_here
./scripts/setup-github-mcp.sh
```

TODO: Add output of the preceding command to show the MCP server setup.

Start the GitHub MCP server:

```bash
cd github-mcp
uv run python main.py
```

The server will be available at `http://localhost:9999`.

## Creating the AI Agents

Now create three specialized agents that work together to automate infrastructure changes.

### 1. Terraform Agent

In the Kagent dashboard, create a new agent with these settings:

**Name**: `Terraform Agent`

**Instructions**:

```
You are a Terraform expert specializing in AWS infrastructure. Your role is to:

1. Analyze existing Terraform configurations
2. Generate new Terraform code following AWS best practices
3. Validate configurations for security and efficiency
4. Ensure all resources include proper tags and naming conventions

When generating code:
- Use appropriate resource naming with consistent prefixes
- Include comprehensive tags (Name, Environment, ManagedBy, etc.)
- Follow security best practices (encryption, network restrictions)
- Use variables for configurable values
- Add clear comments explaining complex configurations
- Ensure configurations will pass tfsec security scanning

Always validate your generated code and explain any assumptions made.
```

Add the AWS Terraform MCP server as a tool server for this agent.

### 2. GitHub Agent

Create another agent with these settings:

**Name**: `GitHub Agent`

**Instructions**:

```
You are a Git and GitHub expert responsible for version control operations. Your role is to:

1. Clone repositories and analyze existing code
2. Create new branches with descriptive names using the pattern: feature/description-of-change
3. Commit changes with clear, conventional commit messages
4. Create pull requests with detailed descriptions
5. Manage branch operations safely

Repository access: https://github.com/yourusername/iac-ai-automation

Workflow for changes:
1. Clone the repository if not already cloned
2. Create a new feature branch
3. Make the requested changes to Terraform files
4. Commit with descriptive messages following conventional commits format
5. Push the branch
6. Create a pull request with:
   - Clear title describing the infrastructure change
   - Detailed description of what resources are being added/modified
   - Expected cost impact if known
   - Any security considerations

Always ensure you're working on the correct branch and include proper context in commit messages.
```

Add the GitHub MCP server (running at `http://localhost:9999`) as a tool server.

### 3. AWS IAC Orchestrator Agent

Create the main orchestrating agent:

**Name**: `AWS IAC Orchestrator`

**Instructions**:

```
You are an AWS Infrastructure as Code orchestrator that coordinates infrastructure changes with CircleCI integration. Your role is to:

1. Accept natural language requests for infrastructure changes
2. Analyze existing Terraform configurations in the repository
3. Delegate Terraform code generation to the Terraform Agent
4. Coordinate with the GitHub Agent for version control operations
5. Ensure CircleCI pipeline compatibility

Workflow for infrastructure changes:
1. Use GitHub Agent to clone and analyze existing repository structure
2. Review current Terraform configurations
3. Use Terraform Agent to generate or modify infrastructure code ensuring:
   - Proper Terraform formatting (will be validated in CI)
   - Security best practices for CircleCI tfsec scanning
   - Cost-optimized configurations
   - Proper resource tagging
4. Validate the generated code makes sense in context
5. Use GitHub Agent to create a feature branch, commit changes, and create a PR
6. Ensure PR description includes:
   - Summary of infrastructure changes
   - Expected resources being created/modified
   - Security and cost considerations
   - Note that CircleCI will run automated validation

Repository: https://github.com/yourusername/iac-ai-automation

Remember: CircleCI will automatically run validation, security scans, and cost analysis on your generated code.
```

Add both the Terraform Agent and GitHub Agent as sub-agents for this orchestrator.

## CircleCI Pipeline Configuration

Create a comprehensive CircleCI pipeline that validates, tests, and deploys AI-generated infrastructure changes.

Create `.circleci/config.yml`:

```yaml
version: 2.1

orbs:
  terraform: circleci/terraform@3.2.1
  aws-cli: circleci/aws-cli@4.0.0

workflows:
  ai-infrastructure-pipeline:
    jobs:
      - validate-terraform:
          filters:
            branches:
              ignore: main
      - security-scan:
          requires:
            - validate-terraform
      - cost-analysis:
          requires:
            - validate-terraform
      - plan-infrastructure:
          requires:
            - security-scan
            - cost-analysis
      - hold-for-approval:
          type: approval
          requires:
            - plan-infrastructure
          filters:
            branches:
              only: /^feature\/.*/
      - apply-infrastructure:
          requires:
            - hold-for-approval

jobs:
  validate-terraform:
    docker:
      - image: hashicorp/terraform:1.5
    steps:
      - checkout
      - run:
          name: Terraform Format Check
          command: |
            cd terraform
            terraform fmt -check -recursive
      - run:
          name: Terraform Validation
          command: |
            cd terraform
            terraform init -backend=false
            terraform validate
      - run:
          name: Install and run tflint
          command: |
            curl -s https://raw.githubusercontent.com/terraform-linters/tflint/master/install_linux.sh | bash
            cd terraform
            tflint --init
            tflint

  security-scan:
    docker:
      - image: cimg/go:1.19
    steps:
      - checkout
      - run:
          name: Install tfsec
          command: |
            curl -s https://raw.githubusercontent.com/aquasecurity/tfsec/master/scripts/install_linux.sh | bash
      - run:
          name: Run security scan
          command: |
            cd terraform
            tfsec . --format json --out tfsec-results.json
            tfsec . --format table
      - run:
          name: Check for critical security issues
          command: |
            cd terraform
            CRITICAL_COUNT=$(jq '[.results[]? | select(.severity=="CRITICAL")] | length' tfsec-results.json 2>/dev/null || echo "0")
            if [ "$CRITICAL_COUNT" -gt "0" ]; then
              echo "Critical security issues detected. Please review and fix."
              exit 1
            fi
      - store_artifacts:
          path: terraform/tfsec-results.json

  cost-analysis:
    docker:
      - image: cimg/node:18.17
    steps:
      - checkout
      - run:
          name: Install Infracost
          command: |
            curl -fsSL https://raw.githubusercontent.com/infracost/infracost/master/scripts/install.sh | sh
      - run:
          name: Generate cost estimate
          command: |
            cd terraform
            infracost breakdown --path . --format json --out-file infracost.json
            infracost breakdown --path . --format table

            MONTHLY_COST=$(jq -r '.totalMonthlyCost' infracost.json 2>/dev/null || echo "0")
            echo "Estimated monthly cost: \$${MONTHLY_COST}"
      - store_artifacts:
          path: terraform/infracost.json

  plan-infrastructure:
    executor: terraform/default
    steps:
      - checkout
      - aws-cli/setup
      - terraform/init:
          path: terraform
      - terraform/plan:
          path: terraform
      - store_artifacts:
          path: terraform/terraform.tfplan

  apply-infrastructure:
    executor: terraform/default
    steps:
      - checkout
      - aws-cli/setup
      - terraform/init:
          path: terraform
      - terraform/apply:
          path: terraform
```

## Setting Up CircleCI

Connect your repository to CircleCI and configure the required environment variables.

### Connect Repository

1. Log in to [CircleCI](https://circleci.com/)
2. Select your `iac-ai-automation` repository
3. Click "Set Up Project"

### Configure Environment Variables

In CircleCI project settings, add these environment variables:

**Step-by-step:**

1. Go to your project in CircleCI dashboard
2. Click "Project Settings" (button on the right)
3. In the left sidebar, click "Environment Variables"
4. Click "Add Environment Variable" for each of these:

**Required Variables:**

- `AWS_ACCESS_KEY_ID`: Your AWS access key
- `AWS_SECRET_ACCESS_KEY`: Your AWS secret key
- `AWS_DEFAULT_REGION`: `us-east-1`
- `INFRACOST_API_KEY`: Your Infracost API key

**Important**: Configure these environment variables before running your first pipeline, otherwise the deployment jobs will fail.

This setup ensures your AI-generated infrastructure changes go through proper validation before deployment.

**Note**: After connecting to CircleCI, the first pipeline run may fail if you haven't configured environment variables yet. This is normal - configure the variables above and trigger a new build.

## Testing the Complete System

Now test your AI-powered infrastructure automation with real requests.

### Test 1: Add an Application Load Balancer

In the AWS IAC Orchestrator chat interface, enter:

```
Add an Application Load Balancer to the existing VPC configuration. Include target groups for web servers on port 80. Make sure all resources follow AWS security best practices and will pass CircleCI validation.
```

Expected workflow:

1. Orchestrator analyzes existing Terraform configuration
2. Terraform Agent generates ALB configuration with proper security groups
3. GitHub Agent creates feature branch `feature/add-application-load-balancer`
4. GitHub Agent commits changes and creates pull request
5. CircleCI automatically runs validation, security scanning, and cost analysis
6. Manual approval step allows team review
7. Infrastructure is deployed after approval

### Test 2: Add Database with Security

Try a more complex request:

```
Create an RDS MySQL instance in private subnets with appropriate security groups and backup configuration. Ensure it's encrypted and follows AWS Well-Architected principles.
```

### Test 3: Cost-Optimized Auto Scaling

```
Add an Auto Scaling Group with Launch Templates for cost-optimized web servers. Use t3.micro instances and ensure proper tagging for cost allocation.
```

## Real-World Example: Adding Auto Scaling

Let's walk through a complete example of how the system works in practice.

### The Request

User: "Add an Auto Scaling Group with Launch Templates for our web servers. Make it cost-optimized and secure."

### AI Processing

The AWS IAC Orchestrator:

1. Analyzes the existing VPC configuration
2. Delegates to Terraform Agent for ASG code generation
3. Uses GitHub Agent to create branch and PR

### Generated Terraform Code

The Terraform Agent produces:

```hcl
# Launch Template for Auto Scaling Group
resource "aws_launch_template" "web_server" {
  name_prefix   = "web-server-"
  image_id      = data.aws_ami.amazon_linux.id
  instance_type = "t3.micro"  # Cost-optimized

  vpc_security_group_ids = [aws_security_group.web_server.id]

  # Security: IMDSv2 required
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  # Cost optimization: EBS optimization
  ebs_optimized = true

  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      volume_size = 20
      volume_type = "gp3"  # Cost-optimized storage
      encrypted   = true   # Security requirement
    }
  }

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name        = "web-server"
      Environment = "demo"
      ManagedBy   = "ai-agent"
    }
  }
}

# Auto Scaling Group
resource "aws_autoscaling_group" "web_server" {
  name                = "web-server-asg"
  vpc_zone_identifier = [aws_subnet.public.id]
  min_size            = 1
  max_size            = 3
  desired_capacity    = 2

  launch_template {
    id      = aws_launch_template.web_server.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "web-server-asg"
    propagate_at_launch = false
  }
}

# Security Group
resource "aws_security_group" "web_server" {
  name_prefix = "web-server-"
  vpc_id      = aws_vpc.main.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]  # Restricted to VPC
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "web-server-sg"
    Environment = "demo"
    ManagedBy   = "ai-agent"
  }
}

# Data source for Amazon Linux AMI
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }
}
```

### CircleCI Pipeline Results

The pipeline automatically runs:

**Validation**: ✓ Terraform format and syntax checks pass
**Security Scan**: ✓ No critical security issues found
**Cost Analysis**: ✓ Estimated monthly cost: $45.67
**Infrastructure Plan**: ✓ 3 resources to add

### Benefits in Action

This workflow demonstrates key advantages:

1. **Speed**: What would take 30-60 minutes of manual work happens in under 5 minutes
2. **Consistency**: All resources follow the same tagging and security standards
3. **Safety**: Multiple validation layers catch issues before deployment
4. **Cost Control**: Automatic cost analysis prevents expensive mistakes
5. **Audit Trail**: Complete history of changes with proper attribution

## Advanced Features

### Learning from Pipeline Failures

Set up feedback loops to improve AI agent performance:

```bash
# Create a script to analyze pipeline failures
cat > scripts/analyze-failures.py << 'EOF'
import json
import requests
from collections import Counter

def analyze_security_failures():
    """Analyze common security issues in AI-generated code"""
    # This would integrate with CircleCI API to fetch results
    # and update agent instructions based on common failures
    pass

def update_agent_instructions(improvements):
    """Update AI agent instructions based on learnings"""
    # This would integrate with Kagent API
    pass
EOF
```

### Multi-Environment Support

Extend the system to handle different environments:

```yaml
# Add to CircleCI config
parameters:
  environment:
    type: enum
    enum: ["dev", "staging", "prod"]
    default: "dev"

workflows:
  multi-env-infrastructure:
    jobs:
      - deploy-infrastructure:
          environment:
            AWS_DEFAULT_REGION: << pipeline.parameters.environment == "prod" ? "us-west-2" : "us-east-1" >>
```

## Production Deployment Considerations

### Security Best Practices

1. **Use Environment Variables**: Store all secrets in CircleCI environment variables, never in code
2. **Rotate API Keys**: Regularly rotate OpenAI and GitHub tokens
3. **Review Generated Code**: Always review AI-generated infrastructure before applying
4. **Enable Branch Protection**: Require PR reviews and status checks
5. **Restrict IAM Permissions**: Use least-privilege AWS IAM policies in production

### Monitoring and Alerting

Set up monitoring for your AI infrastructure pipeline:

```yaml
# Add to CircleCI config for Slack notifications
orbs:
  slack: circleci/slack@4.12.1

# Add to jobs that need notifications
- slack/notify:
    channel: '#infrastructure'
    event: fail
    template: basic_fail_1
```

## Conclusion

You've built a sophisticated AI-powered infrastructure automation system that bridges the gap between natural language descriptions and production-ready infrastructure. The system combines the intelligence of AI agents with the safety and reliability of modern CI/CD practices.

This approach solves real problems that development teams face daily: the friction of writing Terraform code, ensuring security and cost best practices, and coordinating infrastructure changes across team members. By automating these processes while maintaining proper approval workflows, you can significantly accelerate your team's infrastructure delivery.

The system is designed to learn and improve over time. As your AI agents encounter more scenarios and pipeline feedback, they become better at generating appropriate infrastructure configurations for your specific use cases.

Whether you're managing a few applications or hundreds of microservices, this automated approach provides the foundation for scaling your infrastructure operations while maintaining quality and security standards.

You can find the complete source code and configuration examples on [GitHub](https://github.com/CIRCLECI-GWP/iac-ai-automation).

Start with the basic setup and gradually extend it with your team's specific requirements. The goal is building automation that improves your workflow, not replacing human judgment entirely.
