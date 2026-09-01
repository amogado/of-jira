#!/bin/zsh
# of-jira installer — copies scripts to ~/bin, sets up the launchd poller.
set -eu

REPO_DIR="${0:A:h}"
LABEL="com.ofjira.watch"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
CONF_DIR="$HOME/.config/ofjira"

mkdir -p "$HOME/bin" "$CONF_DIR" "$HOME/Library/LaunchAgents"
cp "$REPO_DIR"/bin/ofjira-watch "$REPO_DIR"/bin/ofjira-scan.applescript "$REPO_DIR"/bin/ofjira-new "$REPO_DIR"/bin/ofjira-hotkey-setup "$HOME/bin/"
chmod +x "$HOME/bin/ofjira-watch" "$HOME/bin/ofjira-new" "$HOME/bin/ofjira-hotkey-setup"
[[ -f "$CONF_DIR/config.json" ]] || cp "$REPO_DIR/config.example.json" "$CONF_DIR/config.json"

# Trigger on OmniFocus database changes for near-instant reaction;
# fall back to 30s polling if the database can't be located.
OF_DB=""
for c in \
  "$HOME/Library/Containers/com.omnigroup.OmniFocus4/Data/Library/Application Support/OmniFocus/OmniFocus.ofocus" \
  "$HOME/Library/Group Containers/34YW5XSRB7.com.omnigroup.OmniFocus4/OmniFocus.ofocus" \
  "$HOME/Library/Containers/com.omnigroup.OmniFocus3/Data/Library/Application Support/OmniFocus/OmniFocus.ofocus"
do
  [[ -e "$c" ]] && { OF_DB="$c"; break; }
done
if [[ -n "$OF_DB" ]]; then
  TRIGGER="<key>WatchPaths</key>
	<array>
		<string>$OF_DB</string>
	</array>
	<key>ThrottleInterval</key>
	<integer>2</integer>"
  echo "Trigger: OmniFocus database changes (instant)."
else
  TRIGGER="<key>StartInterval</key>
	<integer>30</integer>"
  echo "OmniFocus database not found — falling back to 30s polling."
fi

cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key>
	<string>$LABEL</string>
	<key>ProgramArguments</key>
	<array>
		<string>/bin/zsh</string>
		<string>$HOME/bin/ofjira-watch</string>
	</array>
	$TRIGGER
	<key>EnvironmentVariables</key>
	<dict>
		<key>PATH</key>
		<string>/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin</string>
	</dict>
	<key>StandardErrorPath</key>
	<string>$CONF_DIR/watch.err</string>
</dict>
</plist>
EOF

launchctl bootout "gui/$UID/$LABEL" 2>/dev/null || true
launchctl bootstrap "gui/$UID" "$PLIST"

echo "of-jira installed."
echo "- Edit your settings in $CONF_DIR/config.json"
echo "- Tasks completed/dropped in the watched projects/folders will open your Jira page."
