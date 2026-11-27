# Installer package

| File | Use |
|---|---|
| index.html | Client app: questions, demo, approval |
| installer/index.html | Installer console |
| installer/AI-PLAYBOOK.md | Instructions for the AI programming assistant |
| installer/flash-haos.sh | Puts Home Assistant OS on a mini PC (erases the disk; not yet tested on real hardware) |

## New job
1. Send the client the client link with their code: `.../?c=apt1` (no real names in codes).
2. The client fills it in, tries the demo, approves, and sends you the blueprint file.
3. Open the installer console, load the blueprint, fill in the server and access details.
4. Tap **Download job package**. It is one file: playbook, job and the client's form.
5. Start a chat with your AI assistant, attach that file and say: "Follow the playbook in this file for this job."

Only have the client's file? Attach it with AI-PLAYBOOK.md and say the same.

Job packages and blueprints hold client details. Keep them private; never add them to this repository.
