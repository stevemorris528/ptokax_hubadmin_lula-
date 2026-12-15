-- Hub Admin: lets the Hub Admin app show and edit the hub's accounts.
-- The app sends the hub bot private messages:
--   !accounts                        list the accounts (nicks and profiles only, never passwords)
--   !accprofile <nick> <profile>     change the profile
--   !accpass <nick> <password>       change the password
--   !accrename <nick> <new nick>     change the nick, keeping the password and profile
--   !hasettings                      list every hub setting (database passwords are never sent)
--   !haset <B|N|S> <name> [value]    change one setting (B: 1/0, N: whole number, S: text; empty text clears it)
--   !hamotd / !hasetmotd <text>      read or change the MOTD
--   !haprofiles                      list the profiles and their permissions
--   !haprofadd <name> | !haprofdel <number>
--   !haprofperm <number> <permission> <1|0> | !haprofup <number> | !haprofdown <number>
--   !hascriptup <file> | !hascriptdown <file>   change the order the scripts run in
-- Listing accounts needs the right to add or remove accounts; editing needs both. Nobody can edit an account
-- above their own profile, or give out a profile above their own.
-- Settings, MOTD and profiles: only the hub's top profile (number 0). Script order: the right to control scripts.

local function May(tUser, sRight)
	return tUser.iProfile >= 0 and ProfMan.GetProfilePermission(tUser.iProfile, ProfMan.tPermissions[sRight]) == true
end

local function ProfileName(i)
	local t = ProfMan.GetProfile(i)
	return t and t.sProfileName or tostring(i)
end

local function List(tUser)
	if not (May(tUser, "AddRegUser") or May(tUser, "DelRegUser")) then return "You are not allowed to see the accounts." end
	local tRegs = RegMan.GetRegs() or {}
	local tOut = { "Hub accounts (" .. #tRegs .. "):" }
	for _, r in ipairs(tRegs) do tOut[#tOut + 1] = r.sNick .. "\t" .. ProfileName(r.iProfile) end
	return table.concat(tOut, "\r\n")
end

local function Edit(tUser, sCmd, sNick, sValue)
	if not (May(tUser, "AddRegUser") and May(tUser, "DelRegUser")) then return nil, "You are not allowed to edit accounts." end
	local r = RegMan.GetReg(sNick)
	if not r then return nil, sNick .. " has no account." end
	if r.iProfile < tUser.iProfile then return nil, "You are not allowed to edit " .. ProfileName(r.iProfile) .. " accounts." end
	if sCmd == "accprofile" then
		local t = ProfMan.GetProfile(sValue)
		if not t then return nil, "There is no profile called " .. sValue .. "." end
		if t.iProfileNumber < tUser.iProfile then return nil, "You are not allowed to give the profile " .. sValue .. "." end
		if not RegMan.ChangeReg(r.sNick, nil, t.iProfileNumber) then return nil, "The hub refused the change." end
		RegMan.Save()
		return r.sNick .. " now has the profile " .. t.sProfileName .. "."
	elseif sCmd == "accpass" then
		if #sValue > 64 then return nil, "That password is too long." end
		if not RegMan.ChangeReg(r.sNick, sValue, r.iProfile) then return nil, "The hub refused the change." end
		RegMan.Save()
		return "The password of " .. r.sNick .. " was changed."
	end
	-- accrename
	if not r.sPassword then return nil, "This hub hides its passwords, so accounts cannot be renamed." end
	if #sValue > 64 then return nil, "That nick is too long." end
	local tNew = RegMan.GetReg(sValue)
	if tNew and tNew.sNick:lower() ~= r.sNick:lower() then return nil, sValue .. " already has an account." end
	if tNew then -- only capital letters change
		RegMan.DelReg(r.sNick)
		if not RegMan.AddReg(sValue, r.sPassword, r.iProfile) then
			RegMan.AddReg(r.sNick, r.sPassword, r.iProfile)
			return nil, "The hub refused the new nick."
		end
	else
		if not RegMan.AddReg(sValue, r.sPassword, r.iProfile) then return nil, "The hub refused the new nick." end
		RegMan.DelReg(r.sNick)
	end
	RegMan.Save()
	return r.sNick .. " is now called " .. sValue .. "."
end


-- ---------- settings, MOTD, profiles, script order ----------
local tSecret = { MySQLPass = true, PostgresPass = true }

-- Text goes out on one line: \ becomes \\ and a line break becomes \n; $ | & as NMDC wants them.
local function Esc(s) return (tostring(s or ""):gsub("\\", "\\\\"):gsub("\r?\n", "\\n"):gsub("&", "&amp;"):gsub("%$", "&#36;"):gsub("|", "&#124;")) end
local function Unesc(s)
	s = s:gsub("&#36;", "$"):gsub("&#124;", "|"):gsub("&amp;", "&")
	return (s:gsub("\\(.)", function(c) if c == "n" then return "\r\n" elseif c == "\\" then return "\\" end return "\\" .. c end))
end

local function Sorted(t)
	local a = {}
	for k, v in pairs(t) do a[#a + 1] = { k, v } end
	table.sort(a, function(x, y) return x[2] < y[2] end)
	return a
end

local function Value(sKind, sName)
	if sKind == "B" then return SetMan.GetBool(SetMan.tBooleans[sName]) and "1" or "0" end
	if sKind == "N" then return tostring(SetMan.GetNumber(SetMan.tNumbers[sName]) or 0) end
	return SetMan.GetString(SetMan.tStrings[sName]) or ""
end

local function Settings()
	local tOut = { "Hub settings:" }
	for _, p in ipairs(Sorted(SetMan.tBooleans)) do tOut[#tOut + 1] = "B\t" .. p[1] .. "\t" .. Value("B", p[1]) end
	for _, p in ipairs(Sorted(SetMan.tNumbers)) do tOut[#tOut + 1] = "N\t" .. p[1] .. "\t" .. Value("N", p[1]) end
	for _, p in ipairs(Sorted(SetMan.tStrings)) do
		if tSecret[p[1]] then tOut[#tOut + 1] = "S*\t" .. p[1] .. "\t" else tOut[#tOut + 1] = "S\t" .. p[1] .. "\t" .. Esc(Value("S", p[1])) end
	end
	return table.concat(tOut, "\r\n")
end

local function SetOne(sKind, sName, sValue)
	sValue = sValue or ""
	if sKind == "B" then
		if not SetMan.tBooleans[sName] then return nil, "There is no on/off setting called " .. sName .. "." end
		if sValue ~= "1" and sValue ~= "0" then return nil, "Use 1 or 0." end
		SetMan.SetBool(SetMan.tBooleans[sName], sValue == "1")
	elseif sKind == "N" then
		if not SetMan.tNumbers[sName] then return nil, "There is no number setting called " .. sName .. "." end
		if not sValue:match("^%-?%d+$") then return nil, "Use a whole number." end
		SetMan.SetNumber(SetMan.tNumbers[sName], tonumber(sValue))
	elseif sKind == "S" then
		if not SetMan.tStrings[sName] then return nil, "There is no text setting called " .. sName .. "." end
		SetMan.SetString(SetMan.tStrings[sName], Unesc(sValue))
	else
		return nil, "Unknown kind of setting."
	end
	SetMan.Save()
	if tSecret[sName] then return sName .. " was changed." end
	return sName .. " = " .. Esc(Value(sKind, sName))
end

local function PermNames()
	local a = {}
	for _, p in ipairs(Sorted(ProfMan.tPermissions)) do a[#a + 1] = p[1] end
	return a
end

local function Profiles()
	local tNames = PermNames()
	local tOut = { "Hub profiles:", "K\t" .. table.concat(tNames, ",") }
	for _, t in ipairs(ProfMan.GetProfiles() or {}) do
		local tBits = {}
		for i, n in ipairs(tNames) do tBits[i] = ProfMan.GetProfilePermission(t.iProfileNumber, ProfMan.tPermissions[n]) and "1" or "0" end
		tOut[#tOut + 1] = "P\t" .. t.iProfileNumber .. "\t" .. t.sProfileName .. "\t" .. table.concat(tBits)
	end
	return table.concat(tOut, "\r\n")
end

local function ProfileDo(sCmd, sA, sB, sC)
	local n = tonumber(sA)
	if sCmd == "haprofadd" then
		if not sA or sA:find("[%s$|]") then return nil, "Profile names cannot have spaces, $ or |." end
		if not ProfMan.AddProfile(sA) then return nil, "There is already a profile called " .. sA .. "." end
	elseif not (n and ProfMan.GetProfile(n)) then
		return nil, "There is no profile number " .. tostring(sA) .. "."
	elseif sCmd == "haprofdel" then
		if not ProfMan.RemoveProfile(n) then return nil, "The hub refused: the profile may still be used by accounts." end
	elseif sCmd == "haprofperm" then
		if not ProfMan.tPermissions[sB or ""] then return nil, "There is no permission called " .. tostring(sB) .. "." end
		if sC ~= "1" and sC ~= "0" then return nil, "Use 1 or 0." end
		if not ProfMan.SetProfilePermission(n, ProfMan.tPermissions[sB], sC == "1") then return nil, "The hub refused the change." end
	elseif sCmd == "haprofup" then
		if not ProfMan.MoveUp(n) then return nil, "That profile cannot move up." end
	elseif sCmd == "haprofdown" then
		if not ProfMan.MoveDown(n) then return nil, "That profile cannot move down." end
	else
		return nil, "Unknown command."
	end
	ProfMan.Save()
	return "Profiles saved."
end

local function Admin(tUser, sTo, sText)
	local sCmd, sRest = sText:match("^!(ha%l+) ?(.-)$")
	if not sCmd then return false end
	local function Say(s) Core.SendPmToUser(tUser, sTo, s) end
	if sCmd == "hascriptup" or sCmd == "hascriptdown" then
		if not May(tUser, "ScriptControl") then Say("Hub admin error: You are not allowed to control scripts.") return true end
		local bOk = sCmd == "hascriptup" and ScriptMan.MoveUp(sRest) or (sCmd == "hascriptdown" and ScriptMan.MoveDown(sRest))
		Say(bOk and ("Hub admin: " .. sRest .. " moved.") or ("Hub admin error: " .. sRest .. " cannot move that way."))
		return true
	end
	if tUser.iProfile ~= 0 then Say("Hub admin error: Only the hub's top profile may do this.") return true end
	if sCmd == "hasettings" then Say(Settings()) return true end
	if sCmd == "hamotd" then Say("Hub MOTD:\r\n" .. Esc(SetMan.GetMOTD() or "")) return true end
	local sOk, sErr
	if sCmd == "haset" then
		local sKind, sName, sValue = sRest:match("^(%u) (%S+) ?(.*)$")
		sOk, sErr = SetOne(sKind, sName, sValue)
	elseif sCmd == "hasetmotd" then
		SetMan.SetMOTD((Unesc(sRest):gsub("|", "")))
		SetMan.Save()
		sOk = "MOTD saved."
	elseif sCmd == "haprofiles" then
		Say(Profiles()) return true
	else
		local a, b, c = sRest:match("^(%S+) ?(%S*) ?(%S*)$")
		sOk, sErr = ProfileDo(sCmd, a, b ~= "" and b or nil, c ~= "" and c or nil)
	end
	Say(sOk and ("Hub admin: " .. sOk) or ("Hub admin error: " .. tostring(sErr)))
	return true
end

function ToArrival(tUser, sData)
	local sTo, sText = sData:match("^%$To: (%S+) From: %S+ %$<[^>]+> (.-)|?$")
	if not sTo or (sTo ~= SetMan.GetHubBot().sNick and sTo ~= Core.GetHubSecAlias()) then return false end
	if sText:find("^!ha%l") then return Admin(tUser, sTo, sText) end
	if sText == "!accounts" then
		Core.SendPmToUser(tUser, sTo, List(tUser))
		return true
	end
	local sCmd, sNick, sValue = sText:match("^!(acc%l+) (%S+) (.+)$")
	if sCmd ~= "accprofile" and sCmd ~= "accpass" and sCmd ~= "accrename" then return false end
	if sCmd ~= "accprofile" and sValue:find("%s") then return true end
	local sOk, sErr = Edit(tUser, sCmd, sNick, sValue)
	Core.SendPmToUser(tUser, sTo, sOk and ("Hub account: " .. sOk) or ("Hub account error: " .. sErr))
	return true
end
