// The categories a group's expenses can use (ADR 0005).

import { api, unwrap } from '#lib/api/client.js';
import type { components } from '#lib/api/schema.js';
import { m } from '#lib/paraglide/messages.js';

import { BUILT_IN_IDS } from './built-in-ids.js';

export type Category = components['schemas']['CategoryResponse'];

/** Built-in categories every group has until it deletes them; clients show unknown keys as `other`. */
const BUILT_IN = {
	groceries: m.category_groceries,
	restaurants: m.category_restaurants,
	transport: m.category_transport,
	accommodation: m.category_accommodation,
	activities: m.category_activities,
	shopping: m.category_shopping,
	household: m.category_household,
	rent: m.category_rent,
	utilities: m.category_utilities,
	health: m.category_health,
	gifts: m.category_gifts,
	other: m.category_other
} as const satisfies Record<keyof typeof BUILT_IN_IDS, () => string>;

export type CategoryKey = keyof typeof BUILT_IN;

/** Built-in ones in a fixed order, then the group's own by name; deleted ones are left out. */
export async function listCategories(
	groupId: string,
	fetcher: typeof fetch = fetch
): Promise<Category[]> {
	return unwrap(
		await api(fetcher).GET('/api/v1/groups/{groupId}/categories', {
			params: { path: { groupId } }
		})
	);
}

/** The built-in key to show, `other` for keys this version does not know. */
export function categoryKey(category: Pick<Category, 'key'>): CategoryKey | null {
	if (category.key == null) return null;
	return category.key in BUILT_IN ? (category.key as CategoryKey) : 'other';
}

/** The category's name in the user's language. */
export function categoryName(category: Pick<Category, 'key' | 'name'>): string {
	const key = categoryKey(category);
	return key ? BUILT_IN[key]() : (category.name ?? '');
}

/** Names of a group's own categories have 1 to 50 characters once trimmed, as the server checks. */
export const CATEGORY_NAME_MAX = 50;

export function isValidCategoryName(name: string): boolean {
	const length = [...name.trim().normalize('NFC')].length;
	return length >= 1 && length <= CATEGORY_NAME_MAX;
}

/** Whether another category of the group has [name], ignoring case, as the server compares. */
export function isCategoryNameTaken(
	categories: Category[],
	name: string,
	except: string | null = null
): boolean {
	const wanted = name.trim().normalize('NFC').toLowerCase();
	return categories.some(
		(category) =>
			category.id !== except &&
			category.name != null &&
			category.name.normalize('NFC').toLowerCase() === wanted
	);
}

/** The group's own categories by name, in the user's language. */
export function ownCategories(categories: Category[], locale: string): Category[] {
	const collator = new Intl.Collator(locale, { sensitivity: 'base' });
	return categories
		.filter((category) => category.key == null)
		.sort((a, b) => collator.compare(a.name ?? '', b.name ?? ''));
}

/** The built-in categories missing in `categories`: the group deleted them. */
export function deletedBuiltIns(categories: Category[]): Category[] {
	const ids = new Set(categories.map((category) => category.id));
	return Object.entries(BUILT_IN_IDS)
		.filter(([, id]) => !ids.has(id))
		.map(([key, id]) => ({ id, key, version: 1 }));
}

/** Adds a category of the group's own; every member may (ADR 0005). */
export async function addCategory(
	groupId: string,
	name: string,
	icon: string | null = null
): Promise<Category> {
	return unwrap(
		await api().POST('/api/v1/groups/{groupId}/categories', {
			params: { path: { groupId } },
			body: { name: name.trim(), ...(icon == null ? {} : { icon }) }
		})
	);
}

/**
 * Renames a category of the group's own, based on its `version`, and gives it
 * `icon`; without one it keeps its own.
 */
export async function renameCategory(
	groupId: string,
	category: Pick<Category, 'id' | 'version'>,
	name: string,
	icon: string | null = null
): Promise<Category> {
	return unwrap(
		await api().PATCH('/api/v1/groups/{groupId}/categories/{categoryId}', {
			params: { path: { groupId, categoryId: category.id } },
			body: { name: name.trim(), version: category.version, ...(icon == null ? {} : { icon }) }
		})
	);
}

/** Deletes a category, the group's own or a built-in one; its expenses keep no category. */
export async function deleteCategory(
	groupId: string,
	category: Pick<Category, 'id' | 'version'>
): Promise<void> {
	unwrap(
		await api().DELETE('/api/v1/groups/{groupId}/categories/{categoryId}', {
			params: { path: { groupId, categoryId: category.id }, query: { version: category.version } }
		})
	);
}

/** Brings back a built-in category; expenses that lost it stay without one. */
export async function restoreCategory(
	groupId: string,
	category: Pick<Category, 'id'>
): Promise<void> {
	unwrap(
		await api().POST('/api/v1/groups/{groupId}/categories/{categoryId}/restore', {
			params: { path: { groupId, categoryId: category.id } }
		})
	);
}
