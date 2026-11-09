-- ~/.config/nvim/lua/notebook_kernel.lua
-- Auto-detect the project's environment and start a molten kernel for it.
--   Python: <root>/.venv/bin/python  -> writes a kernelspec pointing at it
--   OCaml : <root>/_opam             -> copies the spec ocaml-jupyter generated for that switch
-- Kernelspecs are small pointer files in ~/.local/share/jupyter/kernels/<name>/;
-- the interpreter stays inside the project.

local M = {}

local kernels_dir = vim.fn.expand("~/.local/share/jupyter/kernels")

local function project_root()
  local markers = { ".venv", "_opam", "dune-project", "pyproject.toml", ".git" }
  local found = vim.fs.find(markers, { upward = true, path = vim.fn.expand("%:p:h") })[1]
  return found and vim.fs.dirname(found) or vim.fn.getcwd()
end

local function kernel_name(root, lang)
  return lang .. "-" .. vim.fs.basename(root):gsub("[^%w_-]", "-")
end

local function write_json(path, tbl)
  vim.fn.mkdir(vim.fs.dirname(path), "p")
  local f = assert(io.open(path, "w"))
  f:write(vim.json.encode(tbl))
  f:close()
end

-- Python -------------------------------------------------------------------
local function ensure_python(root)
  local py = root .. "/.venv/bin/python"
  if vim.fn.executable(py) ~= 1 then return nil, "no .venv in " .. root end

  -- ipykernel must live in the project venv; install it there if missing.
  if vim.fn.system({ py, "-c", "import ipykernel" }) ~= "" or vim.v.shell_error ~= 0 then
    vim.notify("Installing ipykernel into " .. root .. "/.venv …")
    vim.fn.system({ "uv", "pip", "install", "--python", py, "ipykernel" })
    if vim.v.shell_error ~= 0 then return nil, "uv pip install ipykernel failed" end
  end

  local name = kernel_name(root, "py")
  local spec = kernels_dir .. "/" .. name .. "/kernel.json"
  if vim.fn.filereadable(spec) ~= 1 then
    write_json(spec, {
      argv = { py, "-m", "ipykernel_launcher", "-f", "{connection_file}" },
      display_name = name,
      language = "python",
    })
  end
  return name
end

-- OCaml ---------------------------------------------------------------------
local function ensure_ocaml(root)
  if vim.fn.isdirectory(root .. "/_opam") ~= 1 then return nil, "no _opam switch in " .. root end
  local name = kernel_name(root, "ml")
  local dst = kernels_dir .. "/" .. name
  if vim.fn.filereadable(dst .. "/kernel.json") ~= 1 then
    -- ocaml-jupyter writes its spec under the switch's share dir on `opam install jupyter`
    -- + `ocaml-jupyter-opam-genspec`. We copy that exact spec; no guessing at its contents.
    local src = root .. "/_opam/share/jupyter"
    if vim.fn.filereadable(src .. "/kernel.json") ~= 1 then
      vim.notify("Generating OCaml kernelspec for " .. root .. " …")
      vim.fn.system({ "sh", "-c", "cd " .. vim.fn.shellescape(root)
        .. " && eval $(opam env) && opam install -y jupyter && ocaml-jupyter-opam-genspec" })
      if vim.v.shell_error ~= 0 or vim.fn.filereadable(src .. "/kernel.json") ~= 1 then
        return nil, "opam install jupyter / genspec failed — run it by hand in " .. root
      end
    end
    vim.fn.mkdir(dst, "p")
    vim.fn.system({ "cp", "-r", src .. "/.", dst })
  end
  return name
end

-- Entry point ---------------------------------------------------------------
function M.init()
  local root = project_root()
  local ft = vim.bo.filetype
  local name, err
  if ft == "python" then name, err = ensure_python(root)
  elseif ft == "ocaml" then name, err = ensure_ocaml(root)
  else err = "no kernel logic for filetype " .. ft end

  if not name then
    vim.notify("molten: " .. err, vim.log.levels.WARN)
    return
  end
  vim.cmd("MoltenInit " .. name)
end

return M
