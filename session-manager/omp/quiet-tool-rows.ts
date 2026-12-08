// Draws each tool call's one-line row in blue and grey, so the agent's answers stand out from its tool activity.
//
// omp's own row colors the time and the tool name but leaves the description in the default text
// color, the same color as an answer. No theme color covers the description, so this replaces the
// row's text: the tool name in the theme's link color (blue) and the description in grey, after omp's
// grey bullet. A call still running gets a "…" and a failed one a red "✗" and a red name. The time of
// day and the duration that omp's row shows are not available to an extension and are left out.
//
// Active only while `display.toolActivity` is `concise` and `extensionRenderers.transcriptPresenters`
// is on. Delete this file to get omp's own rows back.
import type { ExtensionAPI } from "@oh-my-pi/pi-coding-agent";
import { lookup } from "@oh-my-pi/pi-coding-agent/config/registry";

export default function (pi: ExtensionAPI) {
	const toolActivity = lookup("display.toolActivity");
	pi.registerTranscriptPresenter(block => {
		if (block.type !== "toolCall") return undefined;
		if (toolActivity?.get(pi.pi.settings) !== "concise") return undefined;
		// `i` is the one-line intent the agent gives with every call. A call without one keeps omp's own row.
		const intent = (block.args as { i?: unknown } | undefined)?.i;
		if (typeof intent !== "string" || intent.trim() === "") return undefined;
		const mark = block.isError
			? [{ t: "✗ ", s: "error" }]
			: block.isPartial || block.result === undefined
				? [{ t: "… ", s: "accent" }]
				: [];
		return {
			compact: {
				label: [
					...mark,
					{ t: `${block.toolName} `, s: block.isError ? "error" : "mdLink" },
					{ t: intent.trim(), s: "muted" },
				],
			},
		};
	});
}
