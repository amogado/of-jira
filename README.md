# of-jira

When you mark a task **done** or **dropped** in specific [OmniFocus](https://www.omnigroup.com/omnifocus/) projects, automatically open a **Jira ticket-creation page** in the browser of your choice — pre-filled from the task.

Typical use: closing a support task on your side should always end with a ticket on the customer's Jira.

## How it works

OmniFocus has no plug-in hooks for "task completed" events, so of-jira uses a lightweight poller: a launchd agent runs every 30 seconds, asks OmniFocus (via Omni Automation) for tasks completed or dropped since the last check **in the projects you configured**, and opens your Jira URL template for each one.

```
OmniFocus ──(task marked done/dropped in a watched project)
    │
launchd (every 30s) ─▶ ofjira-watch ─▶ open -a "Your Browser" "https://…CreateIssueDetails…summary={summary}"
```

## Install

### Homebrew (recommended)

```zsh
brew install amogado/tap/of-jira
ofjira-setup     # creates the config and installs the OmniFocus watcher
```

### Manual

```zsh
git clone https://github.com/amogado/of-jira.git
cd of-jira
./install.sh
```

Requires [jq](https://jqlang.github.io/jq/) (`brew install jq`). On first run, macOS will ask permission for the watcher to control OmniFocus (Automation) — accept it.

## Configuration

Everything lives in `~/.config/ofjira/config.json` (OmniFocus itself doesn't allow third-party preference panes):

```json
{
  "jira_base_url": "https://YOURSITE.atlassian.net",
  "jira_project_key": "SUP",
  "jira_issuetype_name": "Task",
  "jira_email": "you@example.com",
  "browser": "Google Chrome",
  "projects": ["Client X — Support"]
}
```

- **`jira_base_url`** — your Jira site.
- **`rules`** — routing: the first rule whose `of_project` (exact OmniFocus project name) or `of_folder` (anywhere in the project's folder ancestry) matches the completed task decides the Jira target, via a human-readable `jira_project_key` + `jira_issuetype_name` ("CLX", "Incident"…). The watcher resolves them into Jira's internal ids **at trigger time** via the Jira API (so renamed/recreated projects keep working; lookups are cached for offline resilience) and opens the create screen **pre-filled**: summary = task title, description = task note. Resolution requires **`jira_email`** plus an API token in the macOS Keychain:

  ```zsh
  # token from https://id.atlassian.com/manage-profile/security/api-tokens
  security add-generic-password -a ofjira -s ofjira-token -w "YOUR_TOKEN" -U
  ```

- **No matching rule** (or no token): Jira's **default create page** opens — you pick the project and type yourself. That page can't be pre-filled via URL (Jira limitation), so the task title + note are placed in your **clipboard**: click Summary, paste, done.
- **`jira_url_template`** (optional, overrides everything) — any URL; `{summary}`, `{note}`, `{status}` (`done`/`dropped`) and `{project}` are replaced (URL-encoded) with the task's data.
- **`browser`** — macOS app name (`Safari`, `Google Chrome`, `Firefox`…). Empty = default browser.
- **`projects`** — exact names of the OmniFocus projects to watch.
- **`folders`** — exact names of OmniFocus folders: every project inside (subfolders included) is watched, including projects created later. Tasks outside the watched projects/folders are ignored.

Changes are picked up on the next poll, no reload needed.

## Blank ticket on a hotkey

Sometimes you just need a **new empty ticket**, with no OmniFocus task behind it.
`ofjira-new` opens Jira's default create screen in the browser from your config
(`browser`, e.g. `Google Chrome`):

```zsh
ofjira-new                    # open the blank create page
ofjira-new --browser Safari   # override the browser for this run
ofjira-new --print            # print the URL instead of opening it
```

Bind it to a system-wide shortcut with [Hammerspoon](https://www.hammerspoon.org)
(`brew install --cask hammerspoon`). `ofjira-hotkey-setup` adds a marker-delimited
managed block to `~/.hammerspoon/init.lua` — idempotent, safe to re-run:

```zsh
ofjira-hotkey-setup            # ⌃⌥⌘J from any app
ofjira-hotkey-setup --key K    # pick another letter
ofjira-hotkey-setup --force    # rewrite the block (re-apply the key)
```

Reload Hammerspoon afterwards. The hotkey is optional — `ofjira-new` works on its own.

## Testing / troubleshooting

```zsh
OFJIRA_DRY_RUN=1 ofjira-watch    # prints the URLs instead of opening them
tail ~/.config/ofjira/watch.log  # history of triggered tasks
```

## Uninstall

```zsh
launchctl bootout gui/$UID/com.ofjira.watch
rm ~/Library/LaunchAgents/com.ofjira.watch.plist ~/bin/ofjira-watch ~/bin/ofjira-scan.applescript ~/bin/ofjira-new
rm -r ~/.config/ofjira
```

## License

[PolyForm Noncommercial 1.0.0](LICENSE.md) — free for personal and other noncommercial use. See [CONTRIBUTING.md](CONTRIBUTING.md) for contribution terms.
