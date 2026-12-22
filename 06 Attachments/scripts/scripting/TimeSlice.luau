--!strict
-- TimeSlice: process a big list without a frame hitch. Works until the per-frame budget is used, then waits a frame.
-- Example: build 5000 parts, update 2000 labels, scan a big folder. Run inside task.spawn if the caller must not yield.
local TimeSlice = {}

function TimeSlice.Run<T>(items: { T }, fn: (item: T, index: number) -> (), budgetSeconds: number?)
	local budget = budgetSeconds or 0.005 -- 5 ms per frame (a 60 FPS frame is 16.7 ms)
	local frameStart = os.clock()
	for i, item in items do
		fn(item, i)
		if os.clock() - frameStart >= budget then
			task.wait()
			frameStart = os.clock()
		end
	end
end

return TimeSlice
