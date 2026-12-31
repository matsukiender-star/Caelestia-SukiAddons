# CLI Agents

Adds [opencode](https://opencode.ai) and Antigravity (`agy`) to the assistant in the sidebar. Install and log in to
either one in a terminal; the plugin uses that login, its models and its settings.

- Pick the agent and its model in the assistant's selectors.
- Both are read-only: the plugin passes each CLI rules that deny editing files, running commands and calling MCP
  servers. They can still read files and search the web.
- What you write goes to the provider that CLI is set up with.

`node test.js` checks the commands and the event translation.
