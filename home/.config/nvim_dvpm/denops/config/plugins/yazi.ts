// =============================================================================
// File        : yazi.ts
// Author      : yukimemi
// Last Change : 2026/01/17 23:00:29.
// =============================================================================

import type { Plug } from "@yukimemi/dvpm";

import { selections } from "../pluginstatus.ts";

export const yazi: Plug[] = [
  {
    url: "https://github.com/mikavilpas/yazi.nvim",
    enabled: selections.filer === "yazi",
    profiles: ["filer"],
    dependencies: ["https://github.com/nvim-lua/plenary.nvim"],
    cache: { afterFile: `~/.config/nvim/rc/after/yazi.lua` },
  },
];
