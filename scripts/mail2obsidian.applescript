#!/usr/bin/osascript
-- mail2obsidian: Extract email from frontmost app and send to Obsidian
-- Supports: Apple Mail, Safari (Gmail), Google Chrome (Gmail)

use scripting additions

-- Path to the Python CLI (via uv)
set projectDir to (do shell script "echo $HOME") & "/Documents/Software_Tools/mail2obsidian"
set pythonCmd to "cd " & quoted form of projectDir & " && /Users/charalamposagiropoulos/.local/bin/uv run python -m mail2obsidian.cli"

-- Detect frontmost application
tell application "System Events"
	set frontApp to name of first application process whose frontmost is true
end tell

if frontApp is "Mail" then
	extractFromMail(pythonCmd)
else if frontApp is "Safari" then
	extractFromSafari(pythonCmd)
else if frontApp is "Google Chrome" then
	extractFromChrome(pythonCmd)
else
	display notification "Open an email in Mail, Safari, or Chrome first." with title "mail2obsidian" sound name "Basso"
end if


-- ============================================================
-- Apple Mail extraction
-- ============================================================
on extractFromMail(pythonCmd)
	tell application "Mail"
		try
			set selectedMessages to selection
			if (count of selectedMessages) is 0 then
				display notification "No email selected in Mail." with title "mail2obsidian" sound name "Basso"
				return
			end if

			set theMessage to item 1 of selectedMessages
			set theSubject to subject of theMessage
			set theSender to sender of theMessage
			set theDate to date received of theMessage
			set theBody to content of theMessage
			set theId to message id of theMessage

			-- Format date
			set dateStr to my formatDate(theDate)

			-- Build message:// URL for Apple Mail
			set emailUrl to "message://%3c" & theId & "%3e"

			-- Escape and send to Python
			set jsonPayload to my buildJson(theSubject, theSender, theBody, dateStr, "Apple Mail", emailUrl)
			do shell script pythonCmd & " " & quoted form of jsonPayload

		on error errMsg
			display notification ("Mail error: " & errMsg) with title "mail2obsidian" sound name "Basso"
		end try
	end tell
end extractFromMail


-- ============================================================
-- Safari + Gmail extraction
-- ============================================================
on extractFromSafari(pythonCmd)
	tell application "Safari"
		try
			set currentURL to URL of current tab of front window

			if currentURL does not contain "mail.google.com" then
				display notification "Not a Gmail page. Open an email in Gmail." with title "mail2obsidian" sound name "Basso"
				return
			end if

			-- Extract email data via JavaScript
			set jsCode to "
				(function() {
					var subject = '';
					var sender = '';
					var body = '';

					// Subject from h2 element
					var h2s = document.querySelectorAll('h2[data-thread-perm-id]');
					if (h2s.length > 0) subject = h2s[0].textContent.trim();
					if (!subject) {
						var subjectEl = document.querySelector('h2.hP');
						if (subjectEl) subject = subjectEl.textContent.trim();
					}

					// Sender from span with email attribute
					var senderEl = document.querySelector('span.gD[email]');
					if (senderEl) {
						var name = senderEl.textContent.trim();
						var email = senderEl.getAttribute('email');
						sender = name + ' <' + email + '>';
					}

					// Body from the message div
					var bodyEl = document.querySelector('div.a3s.aiL');
					if (!bodyEl) bodyEl = document.querySelector('div.a3s');
					if (bodyEl) body = bodyEl.innerText.substring(0, 2000);

					return JSON.stringify({
						subject: subject || 'No subject',
						sender: sender || 'Unknown sender',
						body: body || '',
						source: 'Gmail (Safari)',
						email_url: window.location.href,
						date: new Date().toISOString().slice(0, 16).replace('T', ' ')
					});
				})();
			"

			set jsonResult to do JavaScript jsCode in current tab of front window
			do shell script pythonCmd & " " & quoted form of jsonResult

		on error errMsg
			display notification ("Safari error: " & errMsg) with title "mail2obsidian" sound name "Basso"
		end try
	end tell
end extractFromSafari


-- ============================================================
-- Google Chrome + Gmail extraction
-- ============================================================
on extractFromChrome(pythonCmd)
	tell application "Google Chrome"
		try
			set currentURL to URL of active tab of front window

			if currentURL does not contain "mail.google.com" then
				display notification "Not a Gmail page. Open an email in Gmail." with title "mail2obsidian" sound name "Basso"
				return
			end if

			-- Extract email data via JavaScript
			set jsCode to "
				(function() {
					var subject = '';
					var sender = '';
					var body = '';

					var h2s = document.querySelectorAll('h2[data-thread-perm-id]');
					if (h2s.length > 0) subject = h2s[0].textContent.trim();
					if (!subject) {
						var subjectEl = document.querySelector('h2.hP');
						if (subjectEl) subject = subjectEl.textContent.trim();
					}

					var senderEl = document.querySelector('span.gD[email]');
					if (senderEl) {
						var name = senderEl.textContent.trim();
						var email = senderEl.getAttribute('email');
						sender = name + ' <' + email + '>';
					}

					var bodyEl = document.querySelector('div.a3s.aiL');
					if (!bodyEl) bodyEl = document.querySelector('div.a3s');
					if (bodyEl) body = bodyEl.innerText.substring(0, 2000);

					return JSON.stringify({
						subject: subject || 'No subject',
						sender: sender || 'Unknown sender',
						body: body || '',
						source: 'Gmail (Chrome)',
						email_url: window.location.href,
						date: new Date().toISOString().slice(0, 16).replace('T', ' ')
					});
				})();
			"

			set jsonResult to execute active tab of front window javascript jsCode
			do shell script pythonCmd & " " & quoted form of jsonResult

		on error errMsg
			display notification ("Chrome error: " & errMsg) with title "mail2obsidian" sound name "Basso"
		end try
	end tell
end extractFromChrome


-- ============================================================
-- Utility handlers
-- ============================================================
on formatDate(theDate)
	set y to year of theDate as string
	set m to text -2 thru -1 of ("0" & ((month of theDate) as integer))
	set d to text -2 thru -1 of ("0" & (day of theDate))
	set h to text -2 thru -1 of ("0" & (hours of theDate))
	set min to text -2 thru -1 of ("0" & (minutes of theDate))
	return y & "-" & m & "-" & d & " " & h & ":" & min
end formatDate

on buildJson(theSubject, theSender, theBody, theDate, theSource, emailUrl)
	-- Escape special characters for JSON
	set theSubject to my escapeJson(theSubject)
	set theSender to my escapeJson(theSender)
	set theBody to my escapeJson(theBody)
	set emailUrl to my escapeJson(emailUrl)

	return "{\"subject\":\"" & theSubject & "\",\"sender\":\"" & theSender & "\",\"body\":\"" & theBody & "\",\"date\":\"" & theDate & "\",\"source\":\"" & theSource & "\",\"email_url\":\"" & emailUrl & "\"}"
end buildJson

on escapeJson(theText)
	-- Truncate body to prevent argument overflow
	if length of theText > 2000 then
		set theText to text 1 thru 2000 of theText
	end if

	set theText to my replaceText(theText, "\\", "\\\\")
	set theText to my replaceText(theText, "\"", "\\\"")
	set theText to my replaceText(theText, return, "\\n")
	set theText to my replaceText(theText, linefeed, "\\n")
	set theText to my replaceText(theText, tab, "\\t")
	return theText
end escapeJson

on replaceText(theText, searchStr, replaceStr)
	set AppleScript's text item delimiters to searchStr
	set theItems to text items of theText
	set AppleScript's text item delimiters to replaceStr
	set theText to theItems as text
	set AppleScript's text item delimiters to ""
	return theText
end replaceText
