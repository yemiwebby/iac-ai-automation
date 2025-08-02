# Automating Infrastructure as Code Changes with AI Agents

Infrastructure as Code (IaC) has revolutionized how we manage cloud resources, but the next evolution involves intelligent automation that can understand, adapt, and optimize these configurations autonomously. In this tutorial, you'll learn how to build an AI-powered system that can automatically generate Terraform configurations and manage pull requests using natural language commands.

## What You'll Build

By the end of this tutorial, you'll have created an intelligent system that can:

- Accept natural language requests like "add a load balancer to my AWS infrastructure"
- Generate appropriate Terraform configurations following AWS best practices
- Create and manage GitHub pull requests automatically
- Maintain version control and code review workflows

## Architecture Overview

Our system uses three specialized AI agents working together:

1. **Terraform Agent**: Generates and validates Infrastructure as Code using AWS best practices
2. **GitHub Agent**: Handles version control operations, branch management, and pull requests
3. **AWS IAC Agent**: Orchestrates the entire workflow and coordinates between other agents

## Prerequisites

Choose one of the following deployment options based on your preference and infrastructure:

### Option A: Local Development (Recommended for beginners)

- Docker Desktop installed and running
- OpenAI API key
- GitHub account with a personal access token
- Basic familiarity with Terraform and Git

### Option B: Cloud-based Setup (For production use)

- AWS account with appropriate IAM permissions
- Kubernetes cluster (EKS, GKE, or self-managed)
- OpenAI API key
- GitHub account with a personal access token
- Terraform CLI installed locally

## Setting Up Your Development Environment

### Step 1: Create a Local Project

Let's start by creating a project structure for our tutorial:

```bash
mkdir iac-ai-automation
cd iac-ai-automation
```

Create the following directory structure:

```
iac-ai-automation/
├── terraform/
│   └── examples/
├── configs/
├── scripts/
└── README.md
```

### Step 2: Environment Configuration

**For CI/CD Pipeline**: All sensitive environment variables will be stored in CircleCI contexts, not in files.

**For Local Development Only**: Copy the `.env.example` file to `.env` and add your local development credentials:

```bash
# Only for local development - DO NOT commit this file
cp .env.example .env
# Edit .env with your local development credentials
```

The `.env.example` file serves as documentation for required environment variables:

```bash
# Example Environment Configuration
# Copy this to .env for local development only

# OpenAI Configuration
OPENAI_API_KEY=your_openai_api_key_here

# GitHub Configuration
GITHUB_TOKEN=your_github_personal_access_token
GITHUB_REPO_URL=https://github.com/yourusername/your-iac-repo

# AWS Configuration (for local Terraform testing)
AWS_ACCESS_KEY_ID=your_aws_access_key_here
AWS_SECRET_ACCESS_KEY=your_aws_secret_key_here
AWS_DEFAULT_REGION=us-east-1
```

**Important**: Never commit the `.env` file to version control. It's already included in `.gitignore`.

### Step 3: Choose Your Deployment Method

#### Option A: Local Setup with Docker (Recommended)

If you're new to Kubernetes or want to test locally, we'll use Docker to run Kagent:

```bash
# Pull the latest Kagent image
docker pull kagent/kagent:latest

# Create a local network for our services
docker network create kagent-network

# Run Kagent locally
docker run -d \
  --name kagent \
  --network kagent-network \
  -p 8082:8082 \
  -e OPENAI_API_KEY=$OPENAI_API_KEY \
  kagent/kagent:latest
```

#### Option B: Kubernetes Setup

If you have a Kubernetes cluster available:

```bash
# Set your OpenAI API key
export OPENAI_API_KEY="your-api-key-here"

# Download Kagent CLI
curl https://raw.githubusercontent.com/kagent-dev/kagent/refs/heads/main/scripts/get-kagent | bash

# Install Kagent to your cluster
kagent install
```

## Accessing the Kagent Dashboard

### For Local Docker Setup:

```bash
# Dashboard should be available at:
echo "Kagent dashboard: http://localhost:8082"
```

### For Kubernetes Setup:

```bash
# Start port-forward to access dashboard
kagent dashboard
```

You should see a message like:

```
kagent dashboard is available at http://localhost:8082
Press Enter to stop the port-forward...
```

Open your browser and navigate to the dashboard URL. You should see the Kagent interface where you can create and manage your AI agents.

## Creating Your GitHub Repository

Before setting up agents, create a dedicated GitHub repository for this tutorial:

1. Go to GitHub and create a new repository named `iac-automation-demo`
2. Initialize it with a README.md
3. Create a basic Terraform file structure:

```bash
# Clone your new repository locally
git clone https://github.com/yourusername/iac-automation-demo.git
cd iac-automation-demo

# Create initial Terraform structure
mkdir terraform
cd terraform

# Create a basic main.tf file
cat > main.tf << EOF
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
    Name = "main-vpc"
  }
}
EOF

# Commit and push
git add .
git commit -m "Initial Terraform configuration"
git push origin main
```

## Setting Up the MCP Servers

Model Context Protocol (MCP) servers provide our agents with specific capabilities. We need two MCP servers:

### 1. AWS Terraform MCP Server

This server provides AWS best practices and Terraform module analysis:

```bash
# Create a configuration file for the AWS MCP server
mkdir -p configs
cat > configs/aws-mcp-config.json << EOF
{
  "server_name": "aws-terraform-mcp",
  "server_url": "https://awslabs.github.io/mcp/servers/terraform-mcp-server/",
  "description": "AWS Terraform best practices and module analysis",
  "capabilities": [
    "terraform_validation",
    "aws_best_practices",
    "module_analysis"
  ]
}
EOF
```

### 2. GitHub MCP Server

For local development, let's set up the GitHub MCP server:

```bash
# Create a simple GitHub MCP server setup script
cat > scripts/setup-github-mcp.sh << EOF
#!/bin/bash

# Create GitHub MCP directory
mkdir -p github-mcp
cd github-mcp

# Clone the GitHub MCP server
git clone https://github.com/DanielOkolo23/git-pr-mcp.git .

# Create environment file
cat > .env << ENVEOF
FASTMCP_HOST=0.0.0.0
FASTMCP_PORT=9999
GITHUB_TOKEN=$GITHUB_TOKEN
ENVEOF

# Install dependencies and run (requires Python and uv)
echo "To start the GitHub MCP server, run:"
echo "cd github-mcp && uv run python main.py"
EOF

chmod +x scripts/setup-github-mcp.sh
```

## Creating the AI Agents

Now let's create our three specialized agents step by step.

### Step 1: Create the Terraform Agent

In the Kagent dashboard:

1. Click "Create New Agent"
2. Name it "Terraform Agent"
3. Add the following instructions:

```
You are a Terraform expert specializing in AWS infrastructure. Your role is to:

1. Analyze existing Terraform configurations
2. Generate new Terraform code following AWS best practices
3. Validate configurations for security and efficiency
4. Provide explanations for infrastructure decisions

When generating code:
- Use proper resource naming conventions
- Include appropriate tags
- Follow security best practices
- Use variables for configurable values
- Include comments explaining complex configurations

Always validate your generated code and explain any assumptions made.
```

4. Add the AWS Terraform MCP server as a tool server
5. Configure it to use AWS provider documentation
6. Save and test the agent

### Step 2: Create the GitHub Agent

1. Create a new agent named "GitHub Agent"
2. Add these instructions:

```
You are a Git and GitHub expert responsible for version control operations. Your role is to:

1. Clone repositories and analyze existing code
2. Create new branches with descriptive names
3. Commit changes with clear, conventional commit messages
4. Create pull requests with detailed descriptions
5. Manage branch operations safely

Repository access: https://github.com/yourusername/iac-automation-demo

Workflow for changes:
1. Clone the repository if not already cloned
2. Create a new feature branch with format: feature/description-of-change
3. Make the requested changes
4. Commit with descriptive messages
5. Push the branch
6. Create a pull request with:
   - Clear title describing the change
   - Detailed description of what was modified
   - Any relevant context or considerations

Always ensure you're working on the correct branch and repository.
```

3. Add the GitHub MCP server as a tool server
4. Save and test the agent

### Step 3: Create the AWS IAC Orchestrator Agent

This is our main agent that coordinates the others:

1. Create a new agent named "AWS IAC Orchestrator"
2. Add these instructions:

```
You are an AWS Infrastructure as Code orchestrator that coordinates infrastructure changes through automation. Your role is to:

1. Accept natural language requests for infrastructure changes
2. Analyze existing Terraform configurations in the repository
3. Delegate Terraform code generation to the Terraform Agent
4. Coordinate with the GitHub Agent for version control operations
5. Ensure proper workflow and review processes

Workflow for infrastructure changes:
1. Use GitHub Agent to clone and analyze existing repository structure
2. Review current Terraform configurations
3. Use Terraform Agent to generate or modify infrastructure code
4. Validate the generated code makes sense in context
5. Use GitHub Agent to create a branch, commit changes, and create a PR

Always provide clear explanations of what changes are being made and why.
Repository: https://github.com/yourusername/iac-automation-demo
```

3. Add both the Terraform Agent and GitHub Agent as sub-agents
4. Configure with appropriate tool servers
5. Save the agent

## Integrating CircleCI for Automated Infrastructure Deployment

Now that we have our AI agents set up, let's integrate CircleCI to create a complete CI/CD pipeline that automatically tests, validates, and deploys our AI-generated infrastructure changes.

### Why CircleCI in This Workflow?

CircleCI provides the missing piece in our automation puzzle:

- **Automated Testing**: Validates AI-generated Terraform code
- **Security Scanning**: Checks for security vulnerabilities
- **Cost Analysis**: Estimates infrastructure costs before deployment
- **Staged Deployments**: Deploys to dev/staging before production
- **Rollback Capabilities**: Safely reverts problematic changes

### Setting Up CircleCI Configuration

Create a CircleCI configuration file in your repository:

```bash
# In your iac-automation-demo repository
mkdir -p .circleci
```

Create the CircleCI config:

```yaml
# .circleci/config.yml
version: 2.1

orbs:
  terraform: circleci/terraform@3.2.1
  aws-cli: circleci/aws-cli@4.0.0

workflows:
  ai-generated-infrastructure:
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
          context: aws-dev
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
          context: aws-dev
          filters:
            branches:
              only: /^feature\/.*/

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
          name: Run tflint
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
            tfsec . --format checkstyle --out tfsec-checkstyle.xml
      - store_artifacts:
          path: terraform/tfsec-results.json
      - store_test_results:
          path: terraform/tfsec-checkstyle.xml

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
      - run:
          name: Comment on PR with apply results
          command: |
            # This would use GitHub API to comment on the PR
            echo "Infrastructure applied successfully"
```

### Setting Up CircleCI Context and Environment Variables

1. **Create AWS Context in CircleCI**:

   - Go to CircleCI dashboard → Organization Settings → Contexts
   - Create a new context called `aws-dev`
   - Add environment variables:
     - `AWS_ACCESS_KEY_ID`
     - `AWS_SECRET_ACCESS_KEY`
     - `AWS_DEFAULT_REGION`

2. **Add Infracost API Key**:
   - Sign up at [Infracost](https://infracost.io)
   - Add `INFRACOST_API_KEY` to your context

### Enhancing the AI Agents for CircleCI Integration

Update your **AWS IAC Orchestrator Agent** instructions to include CircleCI awareness:

```
You are an AWS Infrastructure as Code orchestrator that coordinates infrastructure changes through automation with CircleCI integration. Your role is to:

1. Accept natural language requests for infrastructure changes
2. Analyze existing Terraform configurations in the repository
3. Delegate Terraform code generation to the Terraform Agent
4. Coordinate with the GitHub Agent for version control operations
5. Ensure CircleCI pipeline compatibility and proper workflow

Workflow for infrastructure changes:
1. Use GitHub Agent to clone and analyze existing repository structure
2. Review current Terraform configurations and CircleCI config
3. Use Terraform Agent to generate or modify infrastructure code ensuring:
   - Proper Terraform formatting
   - Security best practices for CircleCI scanning
   - Cost-optimized configurations
4. Validate the generated code makes sense in context
5. Use GitHub Agent to create a feature branch, commit changes, and create a PR
6. Ensure PR description includes:
   - Summary of infrastructure changes
   - Expected cost impact
   - Security considerations
   - CircleCI pipeline status

Always provide clear explanations of what changes are being made and why.
Repository: https://github.com/yourusername/iac-automation-demo

Remember: CircleCI will automatically run validation, security scans, and cost analysis on your generated code.
```

## Testing the Complete System

Let's test our AI-powered infrastructure automation system with CircleCI integration:

### Test 1: Simple Infrastructure Addition with CI/CD

In the AWS IAC Orchestrator chat, try this command:

```
"Add an Application Load Balancer to the existing VPC configuration. Include target groups for web servers on port 80. Ensure the configuration passes CircleCI security scans."
```

Expected behavior:

1. The orchestrator analyzes the existing Terraform configuration
2. Delegates ALB configuration generation to the Terraform Agent
3. Uses the GitHub Agent to create a new branch and PR
4. CircleCI automatically triggers and runs:
   - Terraform validation
   - Security scanning with tfsec
   - Cost analysis with Infracost
   - Infrastructure planning
5. Returns a summary of actions taken

### Test 2: Security Enhancement with Automated Compliance

Try this more complex request:

```
"Add a NAT Gateway and private subnets to improve the security posture of our VPC. Ensure all resources follow AWS security best practices and will pass CircleCI tfsec scanning."
```

Expected CircleCI Pipeline Flow:

1. **Validation Stage**: Checks Terraform syntax and formatting
2. **Security Scan**: tfsec identifies any security issues
3. **Cost Analysis**: Infracost shows cost impact of NAT Gateway
4. **Manual Approval**: Team reviews before applying changes
5. **Infrastructure Apply**: Deploys the approved changes

### Test 3: Multi-Resource Addition with Cost Awareness

```
"Create an RDS MySQL instance in private subnets with appropriate security groups and CloudWatch monitoring. Optimize for cost efficiency to minimize CircleCI cost analysis warnings."
```

## Monitoring CircleCI Pipelines

### Dashboard Integration

Create a monitoring dashboard to track your AI-generated infrastructure changes:

1. **CircleCI Insights**: Monitor pipeline success rates
2. **Cost Tracking**: Track infrastructure costs over time using Infracost data
3. **Security Metrics**: Monitor tfsec findings and resolution rates
4. **Deployment Frequency**: Track how often AI agents generate changes

### Setting Up Notifications

Configure Slack or email notifications for:

- Failed security scans
- High cost estimates
- Manual approval requests
- Successful deployments

Add to your CircleCI config:

```yaml
# Add to existing .circleci/config.yml
orbs:
  slack: circleci/slack@4.12.1

# Add to jobs that need notifications
- slack/notify:
    channel: '#infrastructure'
    event: fail
    template: basic_fail_1
- slack/notify:
    channel: '#infrastructure'
    event: pass
    template: success_tagged_deploy_1
```

## Advanced CircleCI Integration

### Dynamic Environments

Enhance your system to support multiple environments:

```yaml
# .circleci/config.yml - Add parameter support
parameters:
  environment:
    type: enum
    enum: ["dev", "staging", "prod"]
    default: "dev"

workflows:
  ai-infrastructure-multi-env:
    when:
      equal: [<< pipeline.parameters.environment >>, "dev"]
    jobs:
      - validate-terraform
      - deploy-to-dev:
          context: aws-dev
          requires:
            - validate-terraform

  production-deployment:
    when:
      equal: [<< pipeline.parameters.environment >>, "prod"]
    jobs:
      - validate-terraform
      - security-scan
      - cost-analysis
      - manual-approval:
          type: approval
      - deploy-to-prod:
          context: aws-prod
          requires:
            - manual-approval
```

### AI Agent Environment Awareness

Update your agents to be environment-aware:

```
When generating infrastructure code, consider the target environment:
- DEV: Use smaller instance sizes, minimal redundancy
- STAGING: Mirror production but with cost optimizations
- PROD: Full redundancy, security hardening, monitoring

Include environment-specific variables and tags in all generated resources.
```

## CircleCI Best Practices for AI-Generated Infrastructure

### Why CircleCI is Essential for AI-Generated IaC

When AI agents generate infrastructure code, human oversight becomes crucial. CircleCI provides the safety nets and quality gates needed to ensure AI-generated code meets production standards:

1. **Automated Validation**: Catches syntax errors and misconfigurations
2. **Security Guardrails**: Prevents insecure configurations from reaching production
3. **Cost Controls**: Alerts teams to expensive infrastructure changes
4. **Audit Trail**: Tracks all infrastructure changes with proper attribution
5. **Staged Rollouts**: Enables safe testing of AI-generated changes

### Setting Up CircleCI Contexts

Create separate contexts for different environments:

```bash
# Development Context: aws-dev
AWS_ACCESS_KEY_ID=<dev-access-key>
AWS_SECRET_ACCESS_KEY=<dev-secret-key>
AWS_DEFAULT_REGION=us-east-1
INFRACOST_API_KEY=<your-infracost-key>

# Production Context: aws-prod
AWS_ACCESS_KEY_ID=<prod-access-key>
AWS_SECRET_ACCESS_KEY=<prod-secret-key>
AWS_DEFAULT_REGION=us-east-1
INFRACOST_API_KEY=<your-infracost-key>
```

### AI-Specific Pipeline Features

Our CircleCI configuration includes several features specifically designed for AI-generated infrastructure:

#### 1. Enhanced Security Scanning

```yaml
# Critical security issue detection
- run:
    name: Check for critical security issues
    command: |
      CRITICAL_COUNT=$(jq '[.results[]? | select(.severity=="CRITICAL")] | length' tfsec-results.json)
      if [ "$CRITICAL_COUNT" -gt "0" ]; then
        echo "❌ Critical security issues detected. Please review and fix."
        exit 1
      fi
```

#### 2. Cost Threshold Monitoring

```yaml
# Cost validation with thresholds
- run:
    name: Cost threshold check
    command: |
      MONTHLY_COST=$(jq -r '.totalMonthlyCost' infracost.json)
      COST_THRESHOLD=100
      if (( $(echo "$MONTHLY_COST > $COST_THRESHOLD" | bc -l) )); then
        echo "⚠️ Monthly cost exceeds threshold"
        # Trigger approval workflow
      fi
```

#### 3. Intelligent Notifications

The pipeline sends contextual Slack notifications for different scenarios:

- Security issues found in AI-generated code
- Cost estimates exceeding budgets
- Successful deployments with change summaries
- Failed deployments requiring human intervention

### Integrating AI Feedback Loops

Enhance your AI agents to learn from CircleCI pipeline results:

1. **Update Agent Instructions Based on Pipeline Failures**:

```
When the CircleCI security scan fails, analyze the tfsec results and modify your approach to avoid similar issues in future infrastructure generation.

Common security patterns to avoid:
- Unrestricted ingress rules (0.0.0.0/0)
- Unencrypted storage volumes
- Missing backup configurations
- Overly permissive IAM policies
```

2. **Cost-Aware Code Generation**:

```
Before generating infrastructure code, consider the cost implications:
- Use appropriate instance sizes for the use case
- Implement auto-scaling where applicable
- Choose cost-effective storage classes
- Include resource scheduling for non-production environments
```

## Monitoring and Debugging

### Check Agent Logs

In the Kagent dashboard, you can:

- View agent conversation history
- Monitor tool server connections
- Check for errors in agent execution

### Validate Generated Code

Always review the generated Terraform code for:

- Proper resource naming
- Security configurations
- Cost implications
- Best practices compliance

### GitHub Integration

Check your GitHub repository for:

- New branches created by the agents
- Pull request descriptions and content
- Commit message quality

## Advanced Configuration

### Custom Tool Servers

You can extend the system by creating custom MCP servers for:

- Cost optimization analysis
- Security scanning
- Compliance checking
- Custom organizational policies

### Multi-Cloud Support

Extend the Terraform Agent to support multiple cloud providers by:

- Adding Azure or GCP MCP servers
- Creating provider-specific instruction sets
- Configuring appropriate tool servers

### CI/CD Integration

Integrate with your existing CI/CD pipeline by:

- Adding automated testing to generated Terraform code
- Implementing approval workflows
- Setting up automated deployments for approved PRs

## Complete Workflow Example: AI + CircleCI in Action

Let's walk through a real-world example of how the AI agents work with CircleCI to deliver infrastructure changes safely.

### Scenario: Adding Auto Scaling to Your Infrastructure

**User Request**: "Add an Auto Scaling Group with Launch Templates for our web servers. Ensure they're cost-optimized and follow security best practices."

### Step-by-Step Workflow

#### 1. AI Agent Processing

The AWS IAC Orchestrator processes the request:

- Analyzes existing VPC and subnet configuration
- Delegates to Terraform Agent for ASG code generation
- Ensures security group configurations are included
- Uses GitHub Agent to create feature branch

#### 2. Generated Terraform Code

The Terraform Agent generates:

```hcl
# Auto Scaling Group with Launch Template
resource "aws_launch_template" "web_server" {
  name_prefix   = "web-server-"
  image_id      = data.aws_ami.amazon_linux.id
  instance_type = "t3.micro"  # Cost-optimized choice

  vpc_security_group_ids = [aws_security_group.web_server.id]

  # Security best practice: IMDSv2 required
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  # Cost optimization: EBS optimization
  ebs_optimized = true

  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      volume_size           = 20
      volume_type          = "gp3"  # Cost-optimized storage
      encrypted            = true   # Security requirement
      delete_on_termination = true
    }
  }

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name        = "web-server"
      Environment = "dev"
      ManagedBy   = "terraform"
      CreatedBy   = "ai-agent"
    }
  }
}

resource "aws_autoscaling_group" "web_server" {
  name                = "web-server-asg"
  vpc_zone_identifier = [aws_subnet.public.id]
  target_group_arns   = [aws_lb_target_group.web.arn]
  health_check_type   = "ELB"
  health_check_grace_period = 300

  min_size         = 1
  max_size         = 3
  desired_capacity = 2

  launch_template {
    id      = aws_launch_template.web_server.id
    version = "$Latest"
  }

  # Cost optimization: instance refresh
  instance_refresh {
    strategy = "Rolling"
    preferences {
      min_healthy_percentage = 50
    }
  }

  tag {
    key                 = "Name"
    value               = "web-server-asg"
    propagate_at_launch = false
  }
}

# Security Group for web servers
resource "aws_security_group" "web_server" {
  name_prefix = "web-server-"
  vpc_id      = aws_vpc.main.id

  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]  # Only from ALB
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "web-server-sg"
    Environment = "dev"
    ManagedBy   = "terraform"
  }
}
```

#### 3. GitHub Integration

GitHub Agent creates:

- Feature branch: `feature/add-autoscaling-group`
- Commit with descriptive message: `feat: Add Auto Scaling Group with cost-optimized Launch Template`
- Pull Request with detailed description

#### 4. CircleCI Pipeline Execution

**Validation Stage** ✅

```bash
✅ Terraform format check passed
✅ Terraform validation passed
✅ tflint security checks passed
```

**Security Scan Stage** ✅

```bash
✅ tfsec scan completed
✅ No critical security issues found
✅ Security best practices verified:
   - EBS volumes encrypted
   - IMDSv2 enforced
   - Security groups properly scoped
```

**Cost Analysis Stage** ⚠️

```bash
✅ Infracost analysis completed
⚠️ Estimated monthly cost: $45.67
ℹ️ Cost breakdown:
   - t3.micro instances (2x): $30.34
   - EBS gp3 storage: $8.00
   - Data transfer: $7.33
```

**Infrastructure Plan Stage** ✅

```bash
✅ Terraform plan generated
📊 Changes: 3 to add, 0 to change, 0 to destroy
   + aws_launch_template.web_server
   + aws_autoscaling_group.web_server
   + aws_security_group.web_server
```

#### 5. Manual Approval

The pipeline waits for manual approval, allowing the team to:

- Review the generated Terraform code
- Validate cost estimates
- Check security scan results
- Approve or request modifications

#### 6. Infrastructure Deployment

After approval:

```bash
🚀 Applying infrastructure changes...
✅ aws_security_group.web_server: Created
✅ aws_launch_template.web_server: Created
✅ aws_autoscaling_group.web_server: Created

Apply complete! Resources: 3 added, 0 changed, 0 destroyed.
```

#### 7. Slack Notification

```
🚀 AI-Generated Infrastructure Successfully Deployed
Repository: iac-automation-demo
Branch: feature/add-autoscaling-group
Environment: Development
Resources Added: Auto Scaling Group with Launch Template
Monthly Cost Impact: +$45.67
```

### Pipeline Artifacts Generated

CircleCI stores several artifacts for each run:

- `tfsec-results.json`: Security scan results
- `infracost.json`: Detailed cost breakdown
- `terraform.tfplan`: Infrastructure plan file
- `plan-output.txt`: Human-readable plan
- `apply-summary.txt`: Deployment summary

### Error Handling Example

If the AI generates insecure code, CircleCI catches it:

```bash
❌ Security Scan Failed
Critical Issues Found: 1
- Resource: aws_security_group.web_server
  Issue: Security group allows ingress from 0.0.0.0/0
  Severity: CRITICAL

Pipeline stopped. Manual review required.
```

The team can then:

1. Provide feedback to the AI agent
2. Update agent instructions to avoid this pattern
3. Request the AI to regenerate the configuration

### Benefits Demonstrated

This workflow showcases how CircleCI enhances AI-generated infrastructure:

1. **Safety**: Prevents insecure configurations from reaching production
2. **Cost Control**: Provides visibility into cost implications before deployment
3. **Quality**: Validates code formatting and Terraform best practices
4. **Traceability**: Maintains complete audit trail of changes
5. **Collaboration**: Enables team review and approval processes
6. **Learning**: Provides feedback loop for improving AI agent performance

## Advanced CircleCI Integration

### Leveraging CircleCI Insights for AI Infrastructure

CircleCI Insights provides valuable data about your AI-generated infrastructure deployments:

#### 1. Pipeline Performance Metrics

- **Success Rate**: Track how often AI-generated code passes all validation stages
- **Duration Trends**: Monitor if AI-generated code is getting better over time
- **Cost per Deployment**: Understand the operational cost of your AI automation

#### 2. Security Metrics Dashboard

Create a custom dashboard to track:

- Security scan failure rates by AI agent
- Most common security issues in AI-generated code
- Time to fix security issues
- Compliance score trends

#### 3. Cost Optimization Tracking

- Average cost per infrastructure change
- Cost savings from AI optimizations
- Budget variance tracking
- Resource utilization trends

### Setting Up Advanced Monitoring

Add these jobs to your CircleCI config for enhanced monitoring:

```yaml
jobs:
  generate-metrics:
    docker:
      - image: cimg/python:3.9
    steps:
      - checkout
      - run:
          name: Generate AI metrics
          command: |
            # Extract metrics from previous pipeline runs
            pip install requests python-dateutil
            python scripts/generate-ai-metrics.py
      - store_artifacts:
          path: metrics/
```

### Integration with External Tools

#### 1. Datadog Integration

Monitor your AI infrastructure pipeline:

```yaml
- run:
    name: Send metrics to Datadog
    command: |
      # Send custom metrics about AI-generated infrastructure
      curl -X POST "https://api.datadoghq.com/api/v1/series" \
        -H "Content-Type: application/json" \
        -H "DD-API-KEY: $DATADOG_API_KEY" \
        -d @metrics/datadog-metrics.json
```

#### 2. PagerDuty Integration

Alert on critical pipeline failures:

```yaml
- run:
    name: Alert on critical security failures
    command: |
      if [ "$CRITICAL_SECURITY_ISSUES" -gt "0" ]; then
        curl -X POST https://events.pagerduty.com/v2/enqueue \
          -H "Content-Type: application/json" \
          -d '{
            "routing_key": "'$PAGERDUTY_ROUTING_KEY'",
            "event_action": "trigger",
            "payload": {
              "summary": "Critical security issues in AI-generated infrastructure",
              "severity": "critical",
              "source": "CircleCI"
            }
          }'
      fi
```

### Multi-Environment Deployment Strategy

Implement a sophisticated deployment strategy:

```yaml
workflows:
  ai-infrastructure-promotion:
    jobs:
      # Development deployment (automatic)
      - deploy-to-dev:
          context: aws-dev
          filters:
            branches:
              only: /^feature\/.*/

      # Staging deployment (automatic after dev success)
      - deploy-to-staging:
          context: aws-staging
          requires:
            - deploy-to-dev
          filters:
            branches:
              only: /^feature\/.*/

      # Production deployment (manual approval required)
      - production-approval:
          type: approval
          requires:
            - deploy-to-staging
          filters:
            branches:
              only: main

      - deploy-to-production:
          context: aws-prod
          requires:
            - production-approval
          filters:
            branches:
              only: main
```

## Continuous Improvement of AI Agents

### Learning from CircleCI Pipeline Results

Implement a feedback loop to improve your AI agents based on pipeline results:

#### 1. Failure Analysis Script

Create a script that analyzes pipeline failures:

```python
# scripts/analyze-failures.py
import json
import requests
from collections import Counter

def analyze_security_failures():
    """Analyze common security issues in AI-generated code"""
    # Fetch pipeline results from CircleCI API
    failures = get_security_scan_failures()

    common_issues = Counter()
    for failure in failures:
        issue_type = failure.get('rule_id')
        common_issues[issue_type] += 1

    # Generate improvement suggestions for AI agents
    suggestions = generate_agent_improvements(common_issues)
    return suggestions

def update_agent_instructions(agent_id, improvements):
    """Update AI agent instructions based on learnings"""
    # This would integrate with your agent management system
    pass
```

#### 2. Cost Optimization Learning

Track cost trends and update agent instructions:

```python
def analyze_cost_trends():
    """Identify cost optimization opportunities"""
    cost_data = get_infracost_history()

    # Identify expensive patterns
    expensive_resources = identify_cost_drivers(cost_data)

    # Generate cost-optimization rules for AI agents
    optimization_rules = generate_cost_rules(expensive_resources)

    return optimization_rules
```

#### 3. Performance Metrics Integration

Update your AWS IAC Orchestrator Agent instructions based on performance data:

```
PERFORMANCE LEARNING SECTION:
Based on CircleCI pipeline analysis:

Current Success Rate: 94%
Common Failure Patterns:
1. Security groups with overly permissive rules (23% of failures)
2. Missing encryption on EBS volumes (18% of failures)
3. Cost overruns on RDS instances (15% of failures)

ADJUSTED BEHAVIOR:
- Always specify security group rules explicitly
- Enable encryption by default on all storage resources
- Use cost-optimized instance types unless performance requirements specified
- Include monitoring and alerting for all production resources
```

## Troubleshooting CircleCI Integration

### Common Issues

1. **Agent not responding**: Check OpenAI API key and credits
2. **GitHub operations failing**: Verify GitHub token permissions
3. **Terraform validation errors**: Review generated code for syntax issues
4. **MCP server connection issues**: Check server URLs and network connectivity

### Debug Commands

```bash
# Check Docker containers (for local setup)
docker ps | grep kagent

# View Kagent logs
docker logs kagent

# Test GitHub token
curl -H "Authorization: token $GITHUB_TOKEN" https://api.github.com/user

# Validate Terraform syntax
terraform validate
```

## Security Considerations

### API Key Management

- Never commit API keys to version control
- Use environment variables or secure secret management
- Regularly rotate API keys

### GitHub Permissions

- Use fine-grained personal access tokens
- Limit repository access to specific repos
- Enable branch protection rules

### Infrastructure Security

- Review all generated Terraform code before applying
- Implement proper IAM roles and policies
- Use Terraform state encryption

## Best Practices

### Agent Instructions

- Be specific about expected behaviors
- Include error handling guidance
- Provide examples of desired outputs

### Code Review Process

- Always review generated PRs before merging
- Test infrastructure changes in a development environment
- Maintain clear commit and PR conventions

### Monitoring and Maintenance

- Regularly update agent instructions
- Monitor API usage and costs
- Keep MCP servers and dependencies updated

## Next Steps

Once you have the basic system working, consider:

1. **Enhanced Validation**: Add automated testing for generated Terraform code
2. **Cost Optimization**: Integrate cost analysis tools
3. **Security Scanning**: Add security validation agents
4. **Multi-Environment Support**: Extend to staging/production workflows
5. **Custom Policies**: Implement organization-specific compliance checks

## Conclusion

You've successfully built an AI-powered Infrastructure as Code automation system that can understand natural language requests and translate them into production-ready infrastructure changes. This system combines the power of large language models with specialized tools to create an intelligent workflow that maintains proper version control and review processes.

The three-agent architecture provides a solid foundation that can be extended and customized for your specific infrastructure needs. As AI technology continues to evolve, this approach will become increasingly powerful for managing complex cloud infrastructure at scale.

## Resources

- [Kagent Documentation](https://kagent.dev/)
- [AWS Terraform MCP Server](https://awslabs.github.io/mcp/servers/terraform-mcp-server/)
- [Model Context Protocol](https://modelcontextprotocol.io/)
- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest)
- [GitHub API Documentation](https://docs.github.com/en/rest)
