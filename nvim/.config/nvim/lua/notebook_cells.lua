-- ~/.config/nvim/lua/notebook_cells.lua
-- Cell helpers for jupytext percent files. Cells are located by scanning the
-- buffer for marker lines; nothing here depends on NotebookNavigator.

local M = {}

local markers = {
	python = { code = "# %%", md = "# %% [markdown]", comment = "# " },
	ocaml = { code = "(* %% *)", md = "(* %% [markdown] *)", comment = "" },
}

local function marker_for(ft)
	local m = markers[ft]
	if not m then
		vim.notify("no cell markers for " .. ft, vim.log.levels.WARN)
	end
	return m
end

local function is_marker(line, code)
	return line:sub(1, #code) == code
end

local function is_markdown(line)
	return line:find("[markdown]", 1, true) ~= nil
end

-- last non-blank line in [start, stop]
local function trim_stop(lines, start, stop)
	while stop >= start and lines[stop]:match("^%s*$") do
		stop = stop - 1
	end
	return stop
end

local function has_kernel()
	if #vim.fn.MoltenRunningKernels(true) == 0 then
		vim.notify("no kernel attached — ,ni first", vim.log.levels.WARN)
		return false
	end
	return true
end

-- Returns { start, stop, code = bool } for every cell in the buffer (1-based).
local function scan(lines, code)
	local cells, cur = {}, nil
	for i, line in ipairs(lines) do
		if is_marker(line, code) then
			if cur then
				cur.stop = i - 1
				table.insert(cells, cur)
			end
			cur = { start = i + 1, code = not is_markdown(line) }
		end
	end
	if cur then
		cur.stop = #lines
		table.insert(cells, cur)
	end
	return cells
end

-- Cell containing the cursor, plus the marker line of the next cell (or nil).
local function current(lines, code, cur)
	local this, nxt = 0, nil
	for i = cur, 1, -1 do
		if is_marker(lines[i], code) then
			this = i
			break
		end
	end
	for i = cur + 1, #lines do
		if is_marker(lines[i], code) then
			nxt = i
			break
		end
	end
	return this, nxt
end

-- ,na / ,nA / ,nm / ,nM ---------------------------------------------------------
-- kind: "code" | "md"    where: "below" | "above"
function M.add_cell(kind, where)
	local m = marker_for(vim.bo.filetype)
	if not m then
		return
	end
	local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
	local this, nxt = current(lines, m.code, vim.fn.line("."))

	-- 0-based insertion row
	local at = (where == "above") and (this > 0 and this - 1 or 0) or ((nxt or #lines + 1) - 1)

	-- strip blank lines already sitting at the insertion point, then re-add exactly one
	while at > 0 and lines[at]:match("^%s*$") do
		at = at - 1
	end

	local marker = (kind == "md") and m.md or m.code
	local body = (kind == "md") and m.comment or ""
	local new = { "", marker, body, "" }
	if at == 0 then
		table.remove(new, 1)
	end -- no leading blank at top of file

	vim.api.nvim_buf_set_lines(0, at, at + (nxt and 0 or 0), false, new)
	local row = at + #new - 1 -- the body line (1-based)
	vim.fn.cursor(row, #body + 1)
	vim.schedule(function()
		vim.cmd("startinsert!")
	end)
end

-- ,nn ------------------------------------------------------------------------
function M.run_and_next()
	local m = marker_for(vim.bo.filetype)
	if not m then
		return
	end
	if not has_kernel() then
		return
	end
	local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
	local this, nxt = current(lines, m.code, vim.fn.line("."))

	local start = this + 1
	local stop = trim_stop(lines, start, (nxt or #lines + 1) - 1)
	local is_code = this == 0 or not is_markdown(lines[this])
	if is_code and stop >= start then
		vim.fn.MoltenEvaluateRange(start, stop)
	end
	if nxt then
		vim.fn.cursor(nxt + 1, 1)
	end
end

-- ,nB ------------------------------------------------------------------------
function M.run_all()
	local m = marker_for(vim.bo.filetype)
	if not m then
		return
	end
	if not has_kernel() then
		return
	end
	local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)

	local n = 0
	for _, c in ipairs(scan(lines, m.code)) do
		local stop = trim_stop(lines, c.start, c.stop)
		if c.code and stop >= c.start then
			vim.fn.MoltenEvaluateRange(c.start, stop)
			n = n + 1
		end
	end
	vim.notify(("queued %d cells"):format(n))
end

return M
