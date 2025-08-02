# Automating Infrastructure as code (IAC) changes with an AI agent

The infrastructure management landscape is undergoing a fundamental transformation. While Infrastructure as Code has already revolutionized how we provision and manage cloud resources by treating infrastructure as software, the next evolutionary step involves intelligent automation that can understand, adapt, and optimize these configurations independently.

Agentic AI represents a shift from the traditional approach to a new world where, in IAC contexts, agents can combine large language models' reasoning with interfaces to cloud platforms and monitoring tools. This enables them to not only generate infrastructure code but also understand how it works.

In this tutorial, you will learn how to set up AI agents to automate Infrastructure as Code changes.

## Prerequisites

To follow through you’ll require the following:

- An OpenAI API key
- A server on your preferred cloud provider. While this tutorial will use an AWS MCP server, you’re free to work with any provider of your choice
- A GitHub account
- Familiarity with Infrastructure as Code (IAC)
- A Kubernetes cluster environment

# **Setting up the AI Agent**

We will be using [Kagent](https://kagent.dev/), a type of AI agent, for this tutorial. First, we need to set this up as it works with a Kubernetes cluster.

Make sure your Kubernetes cluster is running then set the OpenAI API key as an environment variable as shown below:

```bash
export OPENAI_API_KEY="your-api-key-here"
```

Next, download the Kagent CLI using the following command.

```bash
curl https://raw.githubusercontent.com/kagent-dev/kagent/refs/heads/main/scripts/get-kagent | bash
```

Install Kagent to the cluster using the following CLI command.

```bash
kagent install
```

## **Accessing the Kagent Dashboard (UI)**

To open the Kagent dashboard, run the dashboard command from the CLI:

```bash
kagent dashboard
```

You will get the following response

```
kagent dashboard is available at http://localhost:8082
Press Enter to stop the port-forward...
```

The CLI will set up the port-forward to the service running inside the cluster and open the dashboard.

![Screenshot of Kagent dashboard](https://miro.medium.com/v2/resize:fit:700/1*1vXOcgwbIQjkIS3YqNdxOg.png)

Screenshot of Kagent dashboard

Now that your Kagent dashboard is ready, you will be working with three agents - two of which will be sub agents (a Github agent, and a terraform agent). You will also have the super agent (an AWS IAC agent). The interaction between agents is shown in the illustration below.

![Your paragraph text (1).jpg](<attachment:2993ef4b-9bff-4196-9a60-3c03e453760f:Your_paragraph_text_(1).jpg>)

The next step is to create a Terraform agent (one of our sub agent) integrated with the AWS MCP server. This integration allows the agent to access best practices, documentation, and module analysis capabilities; enabling it to translate natural language requests (such as "create a virtual machine in London") into executable Terraform configurations.

Create a new agent and add instructions as shown in the image below.

![Screenshot of instructions to create a new agent](https://miro.medium.com/v2/resize:fit:700/1*gzwTJbVT2sqDCmD0gSBGrA.png)

Screenshot of instructions to create a new agent

Next, return to the homepage and add a new tool server. This is where we will add the AWS MCP server information.

![](https://miro.medium.com/v2/resize:fit:700/1*6lFyYUmprJKUF6ea7nOFRQ.png)

Fill the form as shown in the image below. Use this [link](https://awslabs.github.io/mcp/servers/terraform-mcp-server/) to find more information on the AWS MCP server as added in the image

![](https://miro.medium.com/v2/resize:fit:700/1*L8jW6idAFEhQvSa20hlnKg.png)

Give this tool server a name during setup (e.g., aws-terraform-agent) and then add the server. Once completed, you should see a confirmation message letting you know that the agent now has access to best practices, documentation, and module analysis capabilities. These enable it to translate natural language requests into executable AWS Terraform configurations.

![](https://miro.medium.com/v2/resize:fit:700/1*wVM7Ags9EeT2SSgSuHKRdw.png)

Next, return to your Terraform agent and add the newly created tool server to it. Remember to update the agent afterward.

![](https://miro.medium.com/v2/resize:fit:700/1*juXPhukOq63tNOy1K5_aiw.png)

You are also meant to filter by provider and add the specific documentation in the image below, neccessary for the tool to be able to detect where its getting information from

![](https://miro.medium.com/v2/resize:fit:700/1*hJQoP0lPoXuTbYDtu6F6dg.png)

You can now test to ensure that the agent can translate natural language requests (e.g., "create a virtual machine in London") into executable Terraform configurations.

![](https://miro.medium.com/v2/resize:fit:700/1*ziPnrwhW4WYujYDrrpSjaQ.png)

This shows that your Terraform agent is working as expected.

Next, set up a GitHub agent (one of our sub agent) to access a specific repository. We'll start with the GitHub PR MCP server. On a new VM, run the following commands:

Clone this repository:

```
git clone https://github.com/DanielOkolo23/git-pr-mcp.git
cd git-pr-mcp
```

Create a .env file with the following variables:

```
FASTMCP_HOST=0.0.0.0
FASTMCP_PORT=9999
GITHUB_TOKEN=your_github_token
```

Quick start:

```
uv run python main.py
```

Once this is done, create a tool server for this GitHub agent.For the Server URL, add the IP address of the new VM where you ran the commands above.

![](https://miro.medium.com/v2/resize:fit:700/1*ROaqNrri41BASQDrdphJYA.png)

With the tool server created, add it to the GitHub agent.

## Add tool server to Github agent

Create a GitHub repository in your account and add its URL to the second paragraph of the instructions, This instructions will also be used in creating this agent:

```
You are a Git PR agent that knows how to work with git and clone repositories, create and update files, commit files to branches, and create pull requests.

The only repo you have access to is:

If anything is unclear please ask the user to clarify and/or provide information.

You will be provided a list of changes the user wants you to make to the repo. This will include creating new files and updating existing files. You will follow this list of operations:

Clone the repository

Create a new branch with an appropriate name

Create and/or update files as specified in the list of changes

Commit the changes to the branch

Push the branch to the repo

Create a PR
```

Add the GitHub tool server we created and select all 13 documentation items provided, then save your selection.

![](https://miro.medium.com/v2/resize:fit:700/1*JqFaMoBpFRTIAQzOZ1iz2A.png)

Now test the agent to see if it can access your repository and perform various actions.

Start by requesting for it to create a new branch called "developer" and push it to the remote repository. Here's the response:

![](https://miro.medium.com/v2/resize:fit:700/1*t2OxhG2OnAcyV2jmW5S-Zg.png)

Check your GitHub repository to confirm the branch was created. You can also instruct the agent to create new files and add them to the branch.

![](https://miro.medium.com/v2/resize:fit:700/1*8CVdz0cyBQfCVIO4tcA_pg.png)

You can confirm the new branch has been created in your repository.

Finally, create the AWS IAC Agent (our super agent) that combines all the agents you’ve created so far to demonstrate how it can make changes to IAC code.

Add the following instructions for the AWS IAC Agent:

```
You are an AWS IaC agent that knows how to create Terraform configuration and submit pull requests to the GitHub repositories.

When asked to create configuration you will check all existing configuration (.tf files) in the repository using the clone_repository, list_files_in_repo, and
read_file_in_repo instructions.

Then you will use the Terraform agent and send it the existing configuration with the task to that explains what to incorporate in that configuration.

Once you have validated and ensured the configuration is correct, you will use the Git PR agent to submit a PR.
```

Add the agents you created earlier along with some tool server documentation.

![](https://miro.medium.com/v2/resize:fit:700/1*Kgk6Xf5C9outi1VFe_1wFQ.png)

Once this is done, you can proceed to testing.

![](https://miro.medium.com/v2/resize:fit:700/1*C90DzJ33lngJrlqx4oWR_g.png)

The agent has responded positively to being able to make changes.

As an example, you can use your agent to add a load balancer to your existing Terraform configuration as shown below.

![](https://miro.medium.com/v2/resize:fit:700/1*uumfl7J0fbelPxENNaSkpg.png)

You can see that a new pull request was created in the repository with the requested modifications for a load balancer added to the Terraform configuration.

![](https://miro.medium.com/v2/resize:fit:700/1*0Kz23xarr9sLFn9Q-ookPg.png)

![](https://miro.medium.com/v2/resize:fit:700/1*JHy6RDj28EJh1kklmRjFag.png)

## Conclusion

In this tutorial, you built an AI agent that automates infrastructure as code changes using natural language requests we use in communicating everyday, The system uses three specialized agents working together- a terraform agent that understands AWS best practices, a Github agent that handles version control, and an AWS IAC agent for orchestrating the entire workflow.

The key achievement is in transforming simple requests like "add a load balancer" into complete automated workflows that can analyze existing configurations, generate the requisite Terraform code, and create pull requests for review; thus eliminating manual coding and coordination bottlenecks.

This approach can be adapted for different cloud providers and extended with additional capabilities, providing teams with a foundation for autonomous infrastructure management while maintaining necessary governance and review processes.
