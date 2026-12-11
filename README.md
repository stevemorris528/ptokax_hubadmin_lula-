# ptokax-hubadmin

ptokax-hubadmin lula needed for hub admin and android-dc++

`hubadmin.lua` lets the **Hub Admin** app list and edit the accounts on a PtokaX hub: change a profile, set a password or rename an account.

- Passwords are never shown.
- Only people allowed to add and remove accounts can edit.
- Nobody can edit an account above their own profile, or give out a higher one.

Tested on PtokaX 0.5.3.0.

## Install or update

1. Copy `hubadmin.lua` into the `scripts` folder of PtokaX.
2. In Hub Admin, connect to the hub and open **Scripts**.
3. If it's new, type `hubadmin.lua` in the box and click **Start script**. If it's already there, click **Restart** next to it.
4. Open **Accounts** and click **Refresh**.

## Remove

Click **Stop** next to `hubadmin.lua` on the **Scripts** page, then delete the file from the `scripts` folder.

## Commands

These are sent to the hub bot as private messages.

| Message | What it does |
|---|---|
| `!accounts` | List the accounts (nicks and profiles) |
| `!accprofile <nick> <profile>` | Change the profile |
| `!accpass <nick> <password>` | Change the password |
| `!accrename <nick> <new nick>` | Change the nick, keeping the password and profile |
