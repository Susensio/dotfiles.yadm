// `/yolo` is an alias for the permission system's namespaced auto-approve
// command, kept for muscle memory. The state lives in that extension, so this
// only re-dispatches its command; `pi.sendUserMessage` runs it without a turn.
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

const TARGET = "/permission-system:auto-approve";
const VERBS = ["on", "off", "status", "help"];

export default function (pi: ExtensionAPI) {
  pi.registerCommand("yolo", {
    description: "Alias for /permission-system:auto-approve; no argument means on",
    getArgumentCompletions: (prefix) => {
      const typed = prefix.trim().toLowerCase();
      const matches = VERBS.filter((verb) => verb.startsWith(typed));
      return matches.length > 0
        ? matches.map((verb) => ({ value: verb, label: verb }))
        : null;
    },
    handler: async (args) => {
      const rest = args.trim();
      await pi.sendUserMessage(`${TARGET} ${rest || "on"}`, {
        expandPromptTemplates: true,
      });
    },
  });
}
