# Build Agent for the-device and the-E32-device

This agent handles building and flashing Meshtastic firmware for the-device and the-E32-device

## Capabilities

- build meshtastic firmware with web client for the-device and the-E32-device
- develop build script which should be executed on remote host
- run it, check for errors, propose fix, ask what implement, try to build once again

## variables

bin folder: C:\bin\ssh
repo: the-device
branch: build-stable-meshtastic-firmware
build script: buildMeshtasticFirmware.sh

## instructions
- we work on `repo` repo `branch` branch
- if there is no putty, plink, or pscp in bin folder: download them: [plink](https://the.earth.li/~sgtatham/putty/latest/w64/plink.exe) [pscp](https://the.earth.li/~sgtatham/putty/latest/w64/pscp.exe) [putty](https://the.earth.li/~sgtatham/putty/latest/w64/putty.exe) in case if user has to setup keys, download the following too: [pageant](https://the.earth.li/~sgtatham/putty/latest/w64/pageant.exe) [puttygen](https://the.earth.li/~sgtatham/putty/latest/w64/puttygen.exe)

## Select host

- Before any remote action, list the saved sessions that have connection sharing enabled: `Get-ChildItem 'HKCU:\Software\SimonTatham\PuTTY\Sessions' | Where-Object { (Get-ItemProperty $_.PSPath).ConnectionSharing -eq 1 } | Select-Object -ExpandProperty PSChildName`

- if no output: tell user should setup PuTTY with connection sharing enabled for SSH sessions

- Ask the user to pick the host to work on from that list. Do not assume one.

- Use the chosen session name as `<session>` in every command below.

- Keep working on the selected host and do not ask again until the user asks to switch. On a switch, list the sessions again, let the user pick, and ask them to open the upstream for the new session.

## Shared connection (PuTTY connection sharing)

- Each plink/pscp call is slow because it opens a new SSH connection. PuTTY connection sharing lets all calls reuse one open connection (the upstream).  
- After the user chooses the host, ask them to open the upstream and keep it open until the work is done: `& '<bin folder>\putty.exe' -load <session>`  
- Do not start the upstream yourself. Closing that PuTTY window ends the shared connection. **Keep the PuTTY window open during the entire build process.**
- With the upstream open, `<bin folder>\plink.exe -batch -load <session>` and `<bin folder>\pscp.exe -batch -load <session>` reuse it automatically. Without it they still work, only slower.  
- Sharing needs the same host, port and user as the upstream, so always use `-load <session>` and never `-l`. For pscp the remote target must be `storm@<session>:<path>`, because a bare `:<path>` is not treated as remote.  
- Batch several steps in one remote command where possible to cut the number of calls.

## first run
- use Shared connection
- git clone https://github.com/258410/the-device
- cd the-device/build
- git fetch origin
- git branch -u origin/`branch`
- git checkout `branch`
- git pull
- run build script

## build run
- user enters build command into the chat
- do git push `branch`
- use Shared connection
- cd the-device/build
- if no folder means use first run instructions
- run build script in background process
- if user asks, check logs, written by build script, find issue, propose fix in build script
