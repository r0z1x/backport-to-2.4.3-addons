--[[
	Battleground join/leave chat filter that understands non-Latin names.

	For the first minute of a battleground the stock FrameXML (WorldStateFrame.lua) hides the
	"<name> has joined the battle" / "<name> joins the raid" lines and prints one summary instead.
	It trims the realm from the name with string.match(name, "([%w]+)%-?.*"), and %w matches only
	ASCII letters and digits: for a Cyrillic name the match is nil, and ADDED_PLAYERS[nil] = true
	throws "WorldStateFrame.lua:328: table index is nil".

	The stock code registers the filter by its global name when the battleground starts, so
	replacing the global here (addons load before that) is enough. The body is the stock one;
	only the trim keeps everything before the realm dash, whatever the letters.
]]

-- the shim ships both as !Compatibility and inside MoonwellTools: one copy is enough
if CompatBGChatFilterLoaded then return end
CompatBGChatFilterLoaded = true

if not WorldStateAlwaysUpFrame_FilterChatMsgSystem then return end

local match = string.match
local next = next

local function TrimRealm(name)
	return match(name, "^([^%-]+)") or name
end

function WorldStateAlwaysUpFrame_FilterChatMsgSystem(message)
	local playerName

	if GetBattlefieldWinner() then
		-- Filter out leaving messages when the battleground is over.
		for _, str in next, FILTERED_BG_CHAT_SUBTRACT do
			if match(message, str) then
				return true
			end
		end
	elseif WORLDSTATEALWAYSUPFRAME_TIMESINCESTART < WORLDSTATEALWAYSUPFRAME_TIMETORUN then
		-- Filter out leaving and joining messages when the battleground starts.
		for _, str in next, FILTERED_BG_CHAT_ADD do
			playerName = match(message, str)
			if playerName then
				ADDED_PLAYERS[TrimRealm(playerName)] = true
				return true
			end
		end

		for _, str in next, FILTERED_BG_CHAT_SUBTRACT do
			playerName = match(message, str)
			if playerName then
				SUBTRACTED_PLAYERS[TrimRealm(playerName)] = true
				return true
			end
		end
	end
	return false
end
