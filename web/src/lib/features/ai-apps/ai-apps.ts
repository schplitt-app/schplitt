// AI apps such as Claude, Gemini or Le Chat use Schplitt for the user
// through the server's MCP endpoint (ADR 0012). The user pastes its
// address into the AI app once and signs in there with their account.

/** Where the server describes its MCP endpoint (RFC 9728). */
export const RESOURCE_METADATA_PATH = '/.well-known/oauth-protected-resource/mcp';

/**
 * The MCP endpoint's address, or `null` if the server offers none
 * (`MCP=off`, or a server before it). Like the legal links, it never
 * keeps the page from loading.
 */
export async function fetchAgentEndpoint(fetcher: typeof fetch = fetch): Promise<string | null> {
	try {
		const response = await fetcher(RESOURCE_METADATA_PATH, {
			headers: { accept: 'application/json' }
		});
		if (!response.ok) {
			return null;
		}
		const metadata: unknown = await response.json();
		return endpointOf(metadata);
	} catch {
		return null;
	}
}

/** The `resource` of the metadata, if it is an https or http URL. */
export function endpointOf(metadata: unknown): string | null {
	if (typeof metadata !== 'object' || metadata === null || !('resource' in metadata)) {
		return null;
	}
	const { resource } = metadata;
	if (typeof resource !== 'string') {
		return null;
	}
	try {
		const url = new URL(resource);
		return url.protocol === 'https:' || url.protocol === 'http:' ? url.href : null;
	} catch {
		return null;
	}
}
