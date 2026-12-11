-- Hub Admin: lets the Hub Admin app show and edit the hub's accounts.
-- The app sends the hub bot private messages:
--   !accounts                        list the accounts (nicks and profiles only, never passwords)
--   !accprofile <nick> <profile>     change the profile
--   !accpass <nick> <password>       change the password
--   !accrename <nick> <new nick>     change the nick, keeping the password and profile
-- Listing needs the right to add or remove accounts; editing needs both. Nobody can edit an account
-- above their own profile, or give out a profile above their own.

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

function ToArrival(tUser, sData)
	local sTo, sText = sData:match("^%$To: (%S+) From: %S+ %$<[^>]+> (.-)|?$")
	if not sTo or (sTo ~= SetMan.GetHubBot().sNick and sTo ~= Core.GetHubSecAlias()) then return false end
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
