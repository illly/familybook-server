on run arguments
	set appMode to "installer"
	if (count of arguments) > 0 then
		set installFolder to item 1 of arguments
	else
		set appRoot to POSIX path of (path to me)
		set installFolder to read POSIX file (appRoot & "Contents/Resources/install-location.txt") as «class utf8»
		try
			set appMode to read POSIX file (appRoot & "Contents/Resources/installation-mode.txt") as «class utf8»
		end try
	end if
	if appMode is "existing-server" then
		my manageExistingServer()
		return
	end if
	set enterFolder to "cd " & quoted form of installFolder & " && "
	try
		do shell script "test -f " & quoted form of (installFolder & "/install.sh")
	on error
		display alert "Familybook folder was moved" message "Open Familybook.command from the installation folder to manage the new location."
		return
	end try
	set homeAction to button returned of (display dialog "Install or manage the local Familybook server, or open the web interface." with title "Familybook Server" buttons {"Quit", "Open web server", "Install or manage"} default button "Install or manage" cancel button "Quit")
	if homeAction is "Open web server" then
		try
			do shell script "test -f " & quoted form of (installFolder & "/.env")
			open location "http://localhost:2284"
		on error
			display alert "Install the server first" message "Open Familybook Server again and choose Install or manage."
		end try
		return
	end if
	repeat
		set installed to true
		try
			do shell script "test -f " & quoted form of (installFolder & "/.env")
		on error
			set installed to false
		end try
		if not installed then
			set picked to button returned of (display dialog "Install Familybook. The installer can use an existing Immich or set up a new one." with title "Familybook Server" buttons {"Quit", "Refresh", "Install"} default button "Install")
			if picked is "Quit" then return
			if picked is "Install" then
				my runInTerminal(enterFolder & "sh install.sh")
				display dialog "Finish the questions in Terminal, then return here and click Refresh." with title "Familybook Server" buttons {"OK"} default button "OK"
			end if
		else
			try
				do shell script enterFolder & "sh register-macos-app.sh"
			end try
			set choices to {"Start or repair", "Update Familybook", "AI keys", "Tailscale", "Start automatically at login", "Status and management commands"}
			set selected to choose from list choices with title "Familybook Server" with prompt "Choose only what you want to manage."
			if selected is false then return
			set action to item 1 of selected
			if action is "Start or repair" then
				my runInTerminal(enterFolder & "sh manage.sh start")
			else if action is "Update Familybook" then
				my runInTerminal(enterFolder & "sh manage.sh update")
			else if action is "AI keys" then
				my runInTerminal(enterFolder & "sh ai-keys.sh --edit && sh manage.sh start")
			else if action is "Tailscale" then
				my runInTerminal(enterFolder & "sh tailscale-setup.sh")
			else if action is "Start automatically at login" then
				my runInTerminal(enterFolder & "sh autostart.sh")
			else
				my runInTerminal(enterFolder & "sh install.sh")
			end if
			return
		end if
	end repeat
end run

on manageExistingServer()
	set menuItem to button returned of (display dialog "This Mac already runs Familybook. Use its web settings without reinstalling." with title "Familybook Server" buttons {"Quit", "Server settings", "Open web server"} default button "Open web server" cancel button "Quit")
	try
		do shell script "/usr/bin/curl -fsS --max-time 5 http://127.0.0.1:2284/api/ping >/dev/null"
	on error
		display alert "Familybook is not responding" message "Check the existing server or Docker Desktop. No settings were changed."
		return
	end try
	if menuItem is "Server settings" then
		display dialog "Open Familybook and select the Settings tab to manage this server. This app does not reinstall or restart your existing server." with title "Familybook Server" buttons {"Open Familybook"} default button "Open Familybook"
		open location "http://localhost:2284"
	else
		open location "http://localhost:2284"
	end if
end manageExistingServer

on runInTerminal(job)
	tell application "Terminal"
		activate
		do script job
	end tell
end runInTerminal
