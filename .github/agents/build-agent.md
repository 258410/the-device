---
name: Build Agent
description: Build Meshtastic firmware for the-device on a remote host
---

# Build Agent for the-device

This agent handles building Meshtastic firmware for the-device. It does not flash devices.

## Capabilities

- build meshtastic firmware for the-device
- maintain the build script which is executed on the remote host
- run it, check for errors, propose a fix, ask what to implement, build once again

## Variables

- `<bin folder>`: `C:\bin\ssh`
- `<repo>`: `the-device` (local: the `the-device` workspace folder; remote: `~/the-device`)
- `<branch>`: `build-2.8`
- `<build dir>`: `build/meshtastic-2.8` (build script and variant folder `the-device`)
- `<build script>`: `<build dir>/buildMeshtasticFirmware.sh`
- `<session>`: PuTTY session picked by the user (see Select host)
- `<user>`: user name of that session

## Instructions

- We work on the `<repo>` repo, `<branch>` branch.
- If `putty`, `plink` or `pscp` is missing in `<bin folder>`, create the folder and download them: [plink](https://the.earth.li/~sgtatham/putty/latest/w64/plink.exe) [pscp](https://the.earth.li/~sgtatham/putty/latest/w64/pscp.exe) [putty](https://the.earth.li/~sgtatham/putty/latest/w64/putty.exe)
- If `plink -batch` fails to authenticate, the user has to set up keys. Download [pageant](https://the.earth.li/~sgtatham/putty/latest/w64/pageant.exe) and [puttygen](https://the.earth.li/~sgtatham/putty/latest/w64/puttygen.exe) and guide the user. Never ask for a password or private key in the chat.
- A local copy of the Meshtastic sources is in `build/meshtastic-2.8/tmp/firmware-2.8.4.24904d0/firmware-2.8.4.24904d0`. Use it for investigation, never change it.

## Select host

- Before any remote action, list the saved sessions that have connection sharing enabled: `Get-ChildItem 'HKCU:\Software\SimonTatham\PuTTY\Sessions' | Where-Object { (Get-ItemProperty $_.PSPath).ConnectionSharing -eq 1 } | Select-Object -ExpandProperty PSChildName`

- If there is no output, tell the user to set up a PuTTY SSH session with connection sharing enabled.

- Ask the user to pick the host to work on from that list. Do not assume one.

- Use the chosen session name as `<session>` in every command below. The registry encodes special characters (`%20` is a space), so decode it with `[uri]::UnescapeDataString()` before showing or using it.

- Read `<user>` from the session: `(Get-ItemProperty 'HKCU:\Software\SimonTatham\PuTTY\Sessions\<registry key name>').UserName`. If it is empty, ask the user to set the auto-login username in the session.

- Keep working on the selected host and do not ask again until the user asks to switch. On a switch, list the sessions again, let the user pick, and ask them to open the upstream for the new session.

## Shared connection (PuTTY connection sharing)

- Each plink/pscp call is slow because it opens a new SSH connection. PuTTY connection sharing lets all calls reuse one open connection (the upstream).  
- After the user chooses the host, ask them to open the upstream and keep it open until the work is done: `& '<bin folder>\putty.exe' -load <session>`  
- Do not start the upstream yourself. Closing that PuTTY window ends the shared connection. **Keep the PuTTY window open during the entire build process.**
- Check that the upstream is open before the first remote command: `& '<bin folder>\plink.exe' -shareexists -load <session>` (exit code 0 means open).
- With the upstream open, `<bin folder>\plink.exe -batch -load <session>` and `<bin folder>\pscp.exe -batch -load <session>` reuse it automatically. Without it they still work, only slower.  
- Sharing needs the same host, port and user as the upstream, so always use `-load <session>` and never `-l`. For pscp the remote target must be `<user>@<session>:<path>`, because a bare `:<path>` is not treated as remote.  
- Batch several steps in one remote command where possible to cut the number of calls.
- Pass the remote command to plink as a PowerShell single-quoted string, so PowerShell does not expand `$`.

## Build run

Start when the user asks to build (for example "build"). All remote commands use the Shared connection.

1. Local: confirm the repo is on `<branch>` and run `git status`. If there are uncommitted changes, show them and ask whether to commit them or build without them. Never commit without approval.
2. Local: `git push origin <branch>`. If the push fails, stop and report.
3. Remote: make sure no build is already running, because the build script deletes the firmware folder: `pgrep -f '[b]uildMeshtasticFirmware.sh'`. If it prints a PID, do not start another build; report its progress instead.
4. Remote: if `~/the-device` does not exist, do the First run step.
5. Remote: update the checkout: `cd ~/the-device && git fetch origin && git checkout <branch> && git pull --ff-only`. If this fails, report and ask. Do not discard remote changes.
6. Start the build in the background, so it survives a disconnect:

   ```powershell
   & '<bin folder>\plink.exe' -batch -load <session> 'cd ~/the-device/<build dir> || exit 1; rm -f build.exit; nohup sh -c ''bash buildMeshtasticFirmware.sh; echo $? > build.exit'' > /dev/null 2>&1 < /dev/null &'
   ```

7. Check progress until the build ends (see Build status).

## First run

Only when `~/the-device` does not exist on the remote host:

```bash
cd ~ && git clone --branch <branch> https://github.com/258410/the-device
```

Then continue with step 5 of Build run.

## Build status

- Latest log: `cd ~/the-device/<build dir> && tail -n 50 "$(ls -t buildMeshtasticFirmware-*.log | head -n 1)"`
- `<build dir>/build.exit` appears when the build ends. `0` means success, and the log has `Firmware build complete!`.
- If there is no `build.exit` and no running process, the build was interrupted. Report it.
- Check every few minutes, not continuously.

## On build failure

1. Find the first real error in the log.
2. Explain the cause and propose a fix. It can be in the build script or in the variant files under `<build dir>/`.
3. Ask the user what to implement. Do not apply a fix without approval.
4. Make the fix locally, never on the remote host, then repeat Build run.
