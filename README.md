# ptokax-hubadmin

ptokax-hubadmin lula needed for hub admin and android-dc++

`hubadmin.lua` lets the **Hub Admin** app list and edit the accounts on a PtokaX hub: change a profile, set a password or rename an account.

- Passwords are never shown.
- Only people allowed to add and remove accounts can edit.
- Nobody can edit an account above their own profile, or give out a higher one.

It also gives Hub Admin's **Hub settings**, **Redirects**, **Hublists**, **MOTD** and **Profiles** pages (only for the hub's top profile), and the up/down buttons on **Scripts** that change the order scripts run in (for anyone allowed to control scripts). Database passwords are never sent.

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
| `!hasettings` | List every hub setting (database passwords left out) |
| `!haset <B\|N\|S> <name> [value]` | Change one setting (B: 1/0, N: whole number, S: text) |
| `!hamotd` | Show the MOTD |
| `!hasetmotd <text>` | Change the MOTD |
| `!haprofiles` | List the profiles and their permissions |
| `!haprofadd <name>` | Add a profile |
| `!haprofdel <number>` | Delete a profile no account uses |
| `!haprofperm <number> <permission> <1\|0>` | Turn a permission on or off |
| `!haprofup <number>` / `!haprofdown <number>` | Move a profile up or down |
| `!hascriptup <file>` / `!hascriptdown <file>` | Change the order scripts run in |
