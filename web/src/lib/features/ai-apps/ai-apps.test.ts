import { describe, expect, it, vi } from 'vitest';

import { endpointOf, fetchAgentEndpoint, RESOURCE_METADATA_PATH } from './ai-apps.js';

describe('endpointOf', () => {
	it('takes the resource of the metadata', () => {
		expect(endpointOf({ resource: 'https://schplitt.example/mcp' })).toBe(
			'https://schplitt.example/mcp'
		);
	});

	it('refuses anything else', () => {
		for (const metadata of [
			null,
			'https://schplitt.example/mcp',
			{},
			{ resource: 42 },
			{ resource: 'not a url' },
			{ resource: 'javascript:alert(1)' }
		]) {
			expect(endpointOf(metadata), JSON.stringify(metadata)).toBeNull();
		}
	});
});

describe('fetchAgentEndpoint', () => {
	it('asks the server', async () => {
		const fetcher = vi.fn(async () => Response.json({ resource: 'https://schplitt.example/mcp' }));
		expect(await fetchAgentEndpoint(fetcher)).toBe('https://schplitt.example/mcp');
		expect(fetcher).toHaveBeenCalledWith(RESOURCE_METADATA_PATH, expect.anything());
	});

	it('gives none when the server offers none or fails', async () => {
		expect(await fetchAgentEndpoint(async () => new Response(null, { status: 404 }))).toBeNull();
		expect(
			await fetchAgentEndpoint(async () => {
				throw new TypeError('offline');
			})
		).toBeNull();
	});
});
