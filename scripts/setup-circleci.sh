#!/bin/bash

# CircleCI Setup Script for AI-Generated Infrastructure
# This script helps configure CircleCI for the AI infrastructure automation project

set -e

echo "Setting up CircleCI integration for AI-Generated Infrastructure..."

# Check if we're in a git repository
if [ ! -d ".git" ]; then
    echo "Error: This script must be run from the root of your git repository"
    exit 1
fi

# Check if .circleci directory exists
if [ ! -d ".circleci" ]; then
    echo "Creating .circleci directory..."
    mkdir -p .circleci
fi

# Copy CircleCI config if it doesn't exist
if [ ! -f ".circleci/config.yml" ]; then
    echo "CircleCI config.yml already exists in this project structure"
    echo "You can use the existing .circleci/config.yml file"
else
    echo "CircleCI configuration is ready"
fi

# Create terraform directory structure if it doesn't exist
if [ ! -d "terraform" ]; then
    echo "Creating terraform directory structure..."
    mkdir -p terraform
fi

# Check for required tools
echo ""
echo "Checking for required tools..."

# Check for terraform
if command -v terraform &> /dev/null; then
    echo "Terraform is installed: $(terraform version | head -n1)"
else
    echo "WARNING: Terraform is not installed. Install from: https://terraform.io/downloads"
fi

# Check for AWS CLI
if command -v aws &> /dev/null; then
    echo "AWS CLI is installed: $(aws --version)"
else
    echo "WARNING: AWS CLI is not installed. Install from: https://aws.amazon.com/cli/"
fi

# Check for jq (needed for cost analysis)
if command -v jq &> /dev/null; then
    echo "jq is installed: $(jq --version)"
else
    echo "WARNING: jq is not installed. Install with: brew install jq (macOS) or apt-get install jq (Linux)"
fi

echo ""
echo "CircleCI Setup Checklist:"
echo ""
echo "1. Environment Variables (CircleCI Contexts):"
echo "   Create contexts in CircleCI UI:"
echo "   - aws-dev (for development deployments)"
echo "   - aws-prod (for production deployments)"
echo ""
echo "   Required environment variables:"
echo "   - AWS_ACCESS_KEY_ID"
echo "   - AWS_SECRET_ACCESS_KEY" 
echo "   - AWS_DEFAULT_REGION"
echo "   - INFRACOST_API_KEY (get from https://infracost.io)"
echo ""
echo "2. GitHub Integration:"
echo "   - Connect your repository to CircleCI"
echo "   - Ensure branch protection rules are configured"
echo "   - Set up required status checks"
echo ""
echo "3. Slack Integration (optional):"
echo "   - Create a Slack app and get webhook URL"
echo "   - Add SLACK_WEBHOOK to CircleCI environment variables"
echo "   - Update channel names in .circleci/config.yml"
echo ""
echo "4. Repository Setup:"
echo "   - Ensure your Terraform code is in the terraform/ directory"
echo "   - Add backend configuration for state management"
echo "   - Test local terraform init/validate"
echo ""
echo "IMPORTANT: Do NOT create a .env file with real secrets in your repository."
echo "Use the .env.example file as a template and set actual secrets in CircleCI contexts."

# Create a basic terraform backend configuration example
cat > terraform/backend.tf.example << 'EOF'
# Example Terraform backend configuration
# Rename this file to backend.tf and update with your values

terraform {
  backend "s3" {
    bucket         = "your-terraform-state-bucket"
    key            = "ai-infrastructure/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "terraform-state-locks"
  }
}
EOF

echo "Created terraform/backend.tf.example"
echo "   Rename to backend.tf and configure with your S3 bucket details"
echo ""

# Create a sample tflint configuration
cat > terraform/.tflint.hcl << 'EOF'
plugin "aws" {
  enabled = true
  version = "0.24.1"
  source  = "github.com/terraform-linters/tflint-ruleset-aws"
}

rule "terraform_comment_syntax" {
  enabled = true
}

rule "terraform_deprecated_index" {
  enabled = true
}

rule "terraform_unused_declarations" {
  enabled = true
}

rule "terraform_standard_module_structure" {
  enabled = true
}
EOF

echo "Created terraform/.tflint.hcl (tflint configuration)"
echo ""

# Create infracost configuration
cat > terraform/.infracost.yml << 'EOF'
version: 0.1
projects:
  - path: .
    name: ai-generated-infrastructure
EOF

echo "Created terraform/.infracost.yml (Infracost configuration)"
echo ""

echo "Next Steps:"
echo "1. Push this configuration to your repository"
echo "2. Connect the repository to CircleCI"
echo "3. Configure the required environment variables/contexts"
echo "4. Test the pipeline by creating a feature branch"
echo "5. Update your AI agents with CircleCI-aware instructions"
echo ""
echo "Useful Links:"
echo "- CircleCI Setup: https://circleci.com/docs/getting-started/"
echo "- AWS Contexts: https://circleci.com/docs/contexts/"
echo "- Infracost Setup: https://infracost.io/docs/"
echo "- Terraform Backend: https://terraform.io/docs/language/settings/backends/"
echo ""
echo "CircleCI setup preparation complete!"
