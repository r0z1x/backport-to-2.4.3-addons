-- timer.lua
-- C_Timer for the 2.4.3 (build 8606) client. Loads early, before every addon
-- part that captures C_Timer.* at file load or ships its own partial C_Timer,
-- so After / NewTimer / NewTicker are always all present.

--------------------------------------------------------------------------------
-- C_Timer (OnUpdate-driven scheduler)
--------------------------------------------------------------------------------
if not (C_Timer and C_Timer.After and C_Timer.NewTimer and C_Timer.NewTicker) then
	C_Timer = C_Timer or {}
	local scheduler = CreateFrame("Frame")
	local active = {}         -- [ticker] = true
	local GetTime = GetTime

	local due = {}
	local function tick(_, elapsed)
		local now = GetTime()
		-- Collect due tickers first: a callback may schedule new timers, and
		-- adding keys to `active` while iterating it with pairs() would raise
		-- "invalid key to 'next'". Removing (cancelled) keys is safe.
		local n = 0
		for ticker in pairs(active) do
			if ticker._cancelled then
				active[ticker] = nil
			elseif now >= ticker._at then
				n = n + 1
				due[n] = ticker
			end
		end
		for i = 1, n do
			local ticker = due[i]
			due[i] = nil
			if not ticker._cancelled and active[ticker] then
				-- schedule next fire (or retire) BEFORE calling back, so a
				-- callback that cancels/reschedules wins.
				if ticker._iterations then
					ticker._iterations = ticker._iterations - 1
					if ticker._iterations <= 0 then
						active[ticker] = nil
						ticker._cancelled = true
					else
						ticker._at = now + ticker._interval
					end
				elseif ticker._interval then
					-- NewTicker with no iteration count repeats until cancelled
					ticker._at = now + ticker._interval
				else
					active[ticker] = nil
					ticker._cancelled = true
				end
				local ok, err = pcall(ticker._callback, ticker)
				if not ok then geterrorhandler()(err) end
			end
		end
	end
	scheduler:SetScript("OnUpdate", tick)

	local tickerMeta = {
		__index = {
			Cancel = function(self) self._cancelled = true; active[self] = nil end,
			IsCancelled = function(self) return self._cancelled == true end,
		}
	}

	local function newTicker(duration, callback, iterations, interval)
		local ticker = setmetatable({
			_callback = callback,
			_at = GetTime() + duration,
			_interval = interval,
			_iterations = iterations,
			_cancelled = false,
		}, tickerMeta)
		active[ticker] = true
		return ticker
	end

	function C_Timer.After(duration, callback)
		newTicker(duration or 0, callback, nil, nil)
	end

	function C_Timer.NewTimer(duration, callback)
		return newTicker(duration or 0, callback, nil, nil)
	end

	function C_Timer.NewTicker(interval, callback, iterations)
		return newTicker(interval or 0, callback, iterations, interval or 0)
	end
end
