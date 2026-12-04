import { describe, expect, it } from 'vitest';

import { ApiError, unwrap } from './client';

describe('unwrap', () => {
	it('returns the data of a successful answer', () => {
		expect(unwrap({ data: [1], response: new Response(null, { status: 200 }) })).toEqual([1]);
	});

	it('throws the status and code of a problem', () => {
		const result = {
			error: { status: 409, title: 'Conflict', code: 'version_conflict' },
			response: new Response(null, { status: 409 })
		};
		expect(() => unwrap(result)).toThrow(ApiError);
		try {
			unwrap(result);
		} catch (error) {
			expect(error).toMatchObject({ status: 409, code: 'version_conflict' });
		}
	});

	it('copes with an answer that is not a problem', () => {
		const result = { error: 'Bad Gateway', response: new Response(null, { status: 502 }) };
		expect(() => unwrap(result)).toThrow(new ApiError(502));
	});
});
