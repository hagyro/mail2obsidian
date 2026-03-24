#!/bin/bash
# mail2obsidian installer
# Creates an Automator Quick Action (Service) that runs the AppleScript.
# After running this script, assign Cmd+Shift+E via:
#   System Settings > Keyboard > Keyboard Shortcuts > Services

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
WORKFLOW_NAME="mail2obsidian"
WORKFLOW_DIR="$HOME/Library/Services/${WORKFLOW_NAME}.workflow"
APPLESCRIPT="$SCRIPT_DIR/mail2obsidian.applescript"

echo "=== mail2obsidian installer ==="
echo ""

# 1. Ensure uv environment is set up
echo "[1/3] Syncing Python environment..."
(cd "$PROJECT_DIR" && uv sync 2>&1)
echo "  Done."

# 2. Create Automator Quick Action (workflow)
echo "[2/3] Creating Automator Quick Action..."

if [ -d "$WORKFLOW_DIR" ]; then
    echo "  Removing existing workflow..."
    rm -rf "$WORKFLOW_DIR"
fi

mkdir -p "$WORKFLOW_DIR/Contents"

# document.wflow — the Automator workflow definition
cat > "$WORKFLOW_DIR/Contents/document.wflow" << 'WFLOW_EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>AMApplicationBuild</key>
	<string>523</string>
	<key>AMApplicationVersion</key>
	<string>2.10</string>
	<key>AMDocumentVersion</key>
	<string>2</string>
	<key>actions</key>
	<array>
		<dict>
			<key>action</key>
			<dict>
				<key>AMAccepts</key>
				<dict>
					<key>Container</key>
					<string>List</string>
					<key>Optional</key>
					<true/>
					<key>Types</key>
					<array>
						<string>com.apple.cocoa.string</string>
					</array>
				</dict>
				<key>AMActionVersion</key>
				<string>1.0.2</string>
				<key>AMApplication</key>
				<array>
					<string>Automator</string>
				</array>
				<key>AMBundleIdentifier</key>
				<string>com.apple.Automator.RunScript</string>
				<key>AMCategory</key>
				<string>AMCategoryUtilities</string>
				<key>AMIconName</key>
				<string>Automator</string>
				<key>AMKeywords</key>
				<array>
					<string>Run</string>
				</array>
				<key>AMName</key>
				<string>Run AppleScript</string>
				<key>AMProvides</key>
				<dict>
					<key>Container</key>
					<string>List</string>
					<key>Types</key>
					<array>
						<string>com.apple.cocoa.string</string>
					</array>
				</dict>
				<key>AMTag</key>
				<string>AMTagScript</string>
				<key>ActionBundlePath</key>
				<string>/System/Library/Automator/Run AppleScript.action</string>
				<key>ActionName</key>
				<string>Run AppleScript</string>
				<key>ActionParameters</key>
				<dict>
					<key>COMMAND_STRING</key>
					<string>APPLESCRIPT_PLACEHOLDER</string>
					<key>CheckedForUserDefaultShell</key>
					<true/>
					<key>inputMethod</key>
					<integer>0</integer>
					<key>shell</key>
					<string>/bin/zsh</string>
					<key>source</key>
					<string></string>
				</dict>
				<key>BundleIdentifier</key>
				<string>com.apple.Automator.RunScript</string>
				<key>CFBundleVersion</key>
				<string>1.0.2</string>
				<key>CanShowSelectedItemsWhenRun</key>
				<false/>
				<key>CanShowWhenRun</key>
				<true/>
				<key>Category</key>
				<array>
					<string>AMCategoryUtilities</string>
				</array>
				<key>Class Name</key>
				<string>RunScriptAction</string>
				<key>InputUUID</key>
				<string>AA2FDCC7-5E4E-4D3E-A4A0-27CB2A76D897</string>
				<key>Keywords</key>
				<array>
					<string>Run</string>
				</array>
				<key>OutputUUID</key>
				<string>BB3FDCC7-5E4E-4D3E-A4A0-27CB2A76D897</string>
				<key>UUID</key>
				<string>CC4FDCC7-5E4E-4D3E-A4A0-27CB2A76D897</string>
				<key>UnlocalizedApplications</key>
				<array>
					<string>Automator</string>
				</array>
			</dict>
		</dict>
	</array>
	<key>connectors</key>
	<dict/>
	<key>workflowMetaData</key>
	<dict>
		<key>applicationBundleIDsByPath</key>
		<dict/>
		<key>applicationPaths</key>
		<array/>
		<key>inputTypeIdentifier</key>
		<string>com.apple.Automator.nothing</string>
		<key>outputTypeIdentifier</key>
		<string>com.apple.Automator.nothing</string>
		<key>presentationMode</key>
		<integer>15</integer>
		<key>processesInput</key>
		<integer>0</integer>
		<key>serviceInputTypeIdentifier</key>
		<string>com.apple.Automator.nothing</string>
		<key>serviceOutputTypeIdentifier</key>
		<string>com.apple.Automator.nothing</string>
		<key>serviceProcessesInput</key>
		<integer>0</integer>
		<key>systemImageName</key>
		<string>NSActionTemplate</string>
		<key>useAutomaticInputType</key>
		<integer>0</integer>
		<key>workflowTypeIdentifier</key>
		<string>com.apple.Automator.servicesMenu</string>
	</dict>
</dict>
</plist>
WFLOW_EOF

# Replace the placeholder with the actual AppleScript (run via osascript)
# We use a shell action instead to call the .applescript file directly
python3 -c "
import plistlib, pathlib

wflow = pathlib.Path('$WORKFLOW_DIR/Contents/document.wflow')
content = wflow.read_text()
# Replace the command string with a shell call to osascript
script_path = '$APPLESCRIPT'
cmd = f'do shell script \"osascript {script_path}\"'
content = content.replace('APPLESCRIPT_PLACEHOLDER', cmd)
wflow.write_text(content)
"

echo "  Workflow created at: $WORKFLOW_DIR"

# 3. Instructions for keyboard shortcut
echo "[3/3] Keyboard shortcut setup required (manual step):"
echo ""
echo "  1. Open System Settings > Keyboard > Keyboard Shortcuts > Services"
echo "     (On macOS Ventura+: System Settings > Keyboard > Keyboard Shortcuts > App Shortcuts > Services)"
echo ""
echo "  2. Find 'mail2obsidian' under 'General'"
echo ""
echo "  3. Click to add a shortcut and press Cmd+Shift+E"
echo ""
echo "  NOTE: You may need to grant permissions:"
echo "    - System Settings > Privacy & Security > Accessibility → add Terminal / Antigravity"
echo "    - System Settings > Privacy & Security > Automation → allow Terminal to control Mail, Safari, Chrome"
echo ""
echo "=== Installation complete ==="
