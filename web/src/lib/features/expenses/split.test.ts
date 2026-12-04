import { describe, expect, it } from 'vitest';

import { equalParts, fillOpen, parseValue, previewSplit } from './split';

const a = '00000000-0000-7000-8000-00000000000a';
const b = '00000000-0000-7000-8000-00000000000b';
const c = '00000000-0000-7000-8000-00000000000c';

describe('parseValue', () => {
	it('reads weights as whole numbers from one', () => {
		expect(parseValue('shares', '2', 2, 'de')).toBe(2);
		expect(parseValue('shares', ' 1 ', 2, 'de')).toBe(1);
		expect(parseValue('shares', '0', 2, 'de')).toBeNull();
		expect(parseValue('shares', '1,5', 2, 'de')).toBeNull();
		expect(parseValue('shares', '4294967296', 2, 'de')).toBeNull();
	});

	it('reads percentages as basis points', () => {
		expect(parseValue('percent', '33,33', 2, 'de')).toBe(3333);
		expect(parseValue('percent', '50', 2, 'en')).toBe(5000);
		expect(parseValue('percent', '100', 2, 'en')).toBe(10000);
		expect(parseValue('percent', '100,01', 2, 'de')).toBeNull();
		expect(parseValue('percent', '33,333', 2, 'de')).toBeNull();
	});

	it('reads exact amounts in minor units of the currency', () => {
		expect(parseValue('exact', '12,30', 2, 'de')).toBe(1230);
		expect(parseValue('exact', '500', 0, 'de')).toBe(500);
		expect(parseValue('exact', '0', 2, 'de')).toBeNull();
	});
});

describe('previewSplit', () => {
	it('splits equally without values', () => {
		const preview = previewSplit(
			'equal',
			100,
			[
				{ member: b, value: '' },
				{ member: a, value: '7' }
			],
			2,
			'de'
		);
		expect(preview).toEqual({
			ok: true,
			shares: new Map([
				[b, 50],
				[a, 50]
			]),
			request: [{ memberId: b }, { memberId: a }]
		});
	});

	it('splits by weights and sends them along', () => {
		const preview = previewSplit(
			'shares',
			9000,
			[
				{ member: a, value: '2' },
				{ member: b, value: '1' }
			],
			2,
			'de'
		);
		expect(preview).toEqual({
			ok: true,
			shares: new Map([
				[a, 6000],
				[b, 3000]
			]),
			request: [
				{ memberId: a, value: 2 },
				{ memberId: b, value: 1 }
			]
		});
	});

	it('says how many percent are still open', () => {
		const participants = [
			{ member: a, value: '33,33' },
			{ member: b, value: '33,33' },
			{ member: c, value: '33,33' }
		];
		expect(previewSplit('percent', 100, participants, 2, 'de')).toEqual({
			ok: false,
			problem: 'percent_sum',
			missing: 1
		});
		participants[2].value = '33,34';
		const preview = previewSplit('percent', 100, participants, 2, 'de');
		expect(preview.ok && [...preview.shares.values()]).toEqual([33, 33, 34]);
	});

	it('counts empty fields as nothing while percentages are open', () => {
		const participants = [
			{ member: a, value: '50' },
			{ member: b, value: '' }
		];
		expect(previewSplit('percent', 100, participants, 2, 'de')).toEqual({
			ok: false,
			problem: 'percent_sum',
			missing: 5000
		});
		// Complete without the empty field, which still needs a value.
		participants[0].value = '100';
		expect(previewSplit('percent', 100, participants, 2, 'de')).toEqual({
			ok: false,
			problem: 'invalid_value',
			members: [b]
		});
	});

	it('names values that are no numbers before the sum', () => {
		expect(
			previewSplit(
				'exact',
				100,
				[
					{ member: a, value: 'abc' },
					{ member: b, value: '1' }
				],
				2,
				'de'
			)
		).toEqual({ ok: false, problem: 'invalid_value', members: [a] });
	});

	it('says how much of the amount exact shares leave open', () => {
		const participants = [
			{ member: a, value: '30' },
			{ member: b, value: '50' }
		];
		expect(previewSplit('exact', 9000, participants, 2, 'de')).toEqual({
			ok: false,
			problem: 'exact_sum',
			missing: 1000
		});
		participants[1].value = '70';
		expect(previewSplit('exact', 9000, participants, 2, 'de')).toEqual({
			ok: false,
			problem: 'exact_sum',
			missing: -1000
		});
		participants[1].value = '60';
		expect(previewSplit('exact', 9000, participants, 2, 'de')).toMatchObject({ ok: true });
	});

	it('names members whose value does not fit', () => {
		expect(
			previewSplit(
				'shares',
				100,
				[
					{ member: a, value: '1' },
					{ member: b, value: '' }
				],
				2,
				'de'
			)
		).toEqual({ ok: false, problem: 'invalid_value', members: [b] });
	});

	it('needs a positive value for everyone who shares', () => {
		expect(
			previewSplit(
				'percent',
				100,
				[
					{ member: a, value: '100' },
					{ member: b, value: '0' }
				],
				2,
				'de'
			)
		).toEqual({ ok: false, problem: 'zero_value', members: [b] });
	});

	it('needs someone to share', () => {
		expect(previewSplit('equal', 100, [], 2, 'de')).toEqual({
			ok: false,
			problem: 'no_participants',
			members: []
		});
	});
});

describe('equalParts', () => {
	it('gives the units left over to the first', () => {
		expect(equalParts(500, 2)).toEqual([250, 250]);
		expect(equalParts(500, 3)).toEqual([167, 167, 166]);
		expect(equalParts(10_000, 3)).toEqual([3334, 3333, 3333]);
		expect(equalParts(2, 3)).toEqual([1, 1, 0]);
		expect(equalParts(500, 0)).toEqual([]);
	});
});

/** Open fields with the given text. */
function open(...values: string[]) {
	return values.map((value) => ({ value, locked: false }));
}

describe('fillOpen', () => {
	it('fills one share each, or equal parts of 100 % or of the amount', () => {
		expect(fillOpen('shares', null, open('', ''), 2, 'de')).toEqual(['1', '1']);
		expect(fillOpen('percent', null, open('', ''), 2, 'de')).toEqual(['50', '50']);
		expect(fillOpen('percent', null, open('', '', ''), 2, 'de')).toEqual([
			'33,34',
			'33,33',
			'33,33'
		]);
		expect(fillOpen('percent', null, open('', '', ''), 2, 'en')).toEqual([
			'33.34',
			'33.33',
			'33.33'
		]);
		expect(fillOpen('exact', 500, open('', ''), 2, 'de')).toEqual(['2,50', '2,50']);
		expect(fillOpen('exact', 500, open('9', '', ''), 2, 'de')).toEqual(['1,67', '1,67', '1,66']);
		expect(fillOpen('exact', 1000, open('', '', ''), 0, 'de')).toEqual(['334', '333', '333']);
	});

	it('shares out what the locked values leave', () => {
		const fields = [{ value: '40', locked: true }, ...open('', '')];
		expect(fillOpen('percent', null, fields, 2, 'de')).toEqual(['40', '30', '30']);
		const amounts = [...open('1'), { value: '6,50', locked: true }, ...open('1')];
		expect(fillOpen('exact', 1000, amounts, 2, 'de')).toEqual(['1,75', '6,50', '1,75']);
		const shares = [{ value: '3', locked: true }, ...open('7')];
		expect(fillOpen('shares', null, shares, 2, 'de')).toEqual(['3', '1']);
	});

	it('leaves nothing for the open values when the locked ones take all or more', () => {
		const fields = [{ value: '120', locked: true }, ...open('5')];
		expect(fillOpen('exact', 100, fields, 0, 'de')).toEqual(['120', '0']);
		const percent = [{ value: '70', locked: true }, { value: '30', locked: true }, ...open('5')];
		expect(fillOpen('percent', null, percent, 2, 'de')).toEqual(['70', '30', '0']);
	});

	it('counts an empty or zero locked value as nothing', () => {
		const fields = [{ value: '', locked: true }, ...open('', '')];
		expect(fillOpen('percent', null, fields, 2, 'de')).toEqual(['', '50', '50']);
		const zero = [{ value: '0,00', locked: true }, ...open('', '')];
		expect(fillOpen('exact', 500, zero, 2, 'de')).toEqual(['0,00', '2,50', '2,50']);
	});

	it('changes nothing for an equal split or while a locked value is invalid', () => {
		expect(fillOpen('equal', 500, open('x', ''), 2, 'de')).toEqual(['x', '']);
		const fields = [{ value: 'x', locked: true }, ...open('7')];
		expect(fillOpen('percent', null, fields, 2, 'de')).toEqual(['x', '7']);
	});

	it('empties open amounts without an amount', () => {
		const fields = [{ value: '2', locked: true }, ...open('7')];
		expect(fillOpen('exact', null, fields, 2, 'de')).toEqual(['2', '']);
	});

	it('adds up to what it splits, as the form checks', () => {
		for (const count of [1, 2, 3, 6, 7]) {
			const blank = Array.from({ length: count }, () => '');
			const participants = fillOpen('percent', null, open(...blank), 2, 'de').map(
				(value, index) => ({ member: `m${index}`, value })
			);
			expect(previewSplit('percent', 1001, participants, 2, 'de').ok).toBe(true);
			const exact = fillOpen('exact', 1001, open(...blank), 2, 'de').map((value, index) => ({
				member: `m${index}`,
				value
			}));
			expect(previewSplit('exact', 1001, exact, 2, 'de').ok).toBe(true);
		}
	});
});
