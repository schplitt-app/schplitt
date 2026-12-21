import { tick } from 'svelte';

/** A field marked invalid, a field's error text or a form's error alert. */
const PROBLEM = '[aria-invalid="true"], .text-danger, [role="alert"]';

/**
 * Brings the first problem in a form into view after a failed save. Save
 * stays in view while the form scrolls, so the problem may be far from it.
 * A field gets focus, which also scrolls it in; a text is scrolled to.
 */
export async function revealProblem(form: HTMLFormElement): Promise<void> {
	await tick();
	const problem = form.querySelector<HTMLElement>(PROBLEM);
	if (!problem) return;
	if (problem.matches('input, select, textarea')) problem.focus();
	else problem.scrollIntoView({ block: 'center' });
}
