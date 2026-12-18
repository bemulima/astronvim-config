-- Only load the managed release reported by the pinned DIT launcher.
local prefix = vim.fn.expand("~/.local/dit")
local lw = prefix .. "/bin/lw"
if vim.fn.executable(lw) ~= 1 then return {} end
local result = vim.system({ lw, "install", "status", "--prefix", prefix, "--json" }, { text = true }):wait(5000)
local ok, status = pcall(vim.json.decode, result.stdout or "")
if result.code ~= 0 or not ok or type(status) ~= "table" or status.status ~= "PASS"
    or type(status.nvim_dir) ~= "string" or not vim.startswith(status.nvim_dir, prefix .. "/releases/") then
  vim.schedule(function() vim.notify("DIT unavailable: run make dit-check in Infrastructure", vim.log.levels.WARN) end)
  return {}
end

return {
  {
    name = "lw-infra.nvim",
    dir = status.nvim_dir,
    lazy = false,
    main = "lw_infra",
    config = function(_, opts)
      require("lw_infra").setup(opts)
      require("dit_terminal").setup(opts.codex_prefix)
    end,
    opts = {
      lw_path = lw,
      mappings = true,
      codex_prefix = "k",
      main_authority_file = vim.env.DIT_MAIN_AUTHORITY_FILE,
      main_authority_sha256 = vim.env.DIT_MAIN_AUTHORITY_SHA256,
      main_access_file = vim.env.DIT_MAIN_ACCESS_FILE,
      main_access_sha256 = vim.env.DIT_MAIN_ACCESS_SHA256,
    },
  },
}
