-- Local checkout by default. Override with CODECHUMAN_INFRA_NVIM_DIR on other machines.
local dir = vim.env.CODECHUMAN_INFRA_NVIM_DIR or "/Volumes/ZX10/Developments/codechuman-infra.nvim"
local lw = vim.fn.expand("~/.local/dit/bin/lw")
if vim.fn.isdirectory(dir) ~= 1 then
  vim.schedule(function() vim.notify("Missing codechuman-infra.nvim checkout: " .. dir, vim.log.levels.WARN) end)
  return {}
end

return {
  {
    name = "codechuman-infra.nvim",
    dir = dir,
    lazy = false,
    main = "lw_infra",
    config = function(_, opts)
      require("lw_infra").setup(opts)
      require("dit_terminal").setup(opts.codex_prefix)
    end,
    opts = {
      lw_path = lw,
      project_roots = { vim.env.LEARNING_INFRA_ROOT or "/Volumes/ZX10/Developments/learning-platform-infrastructure" },
      mappings = true,
      codex_prefix = "k",
      main_authority_file = vim.env.DIT_MAIN_AUTHORITY_FILE,
      main_authority_sha256 = vim.env.DIT_MAIN_AUTHORITY_SHA256,
      main_access_file = vim.env.DIT_MAIN_ACCESS_FILE,
      main_access_sha256 = vim.env.DIT_MAIN_ACCESS_SHA256,
    },
  },
}
