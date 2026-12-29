# terminal buffers should have or retain the command executed

- STATUS: CLOSED
- PRIORITY: 100
- TAGS: terminal,buffer,feature

---

Fix: same as TASK(20261229-211307) I added the cmd_ran attribut to the buffer and looked for it when running the command.
     otherwise, I look for _G.last_command_ran since I still set it (for convenience sake I guess)
