// The icons a group's own category can have (ADR 0005), by the keys in
// api/category-icons.json and in its order; a test compares them. Keys
// this version does not know show as `tag`.

import Baby from '@lucide/svelte/icons/baby';
import Bed from '@lucide/svelte/icons/bed';
import Bike from '@lucide/svelte/icons/bike';
import Bus from '@lucide/svelte/icons/bus';
import Camera from '@lucide/svelte/icons/camera';
import Car from '@lucide/svelte/icons/car';
import Clapperboard from '@lucide/svelte/icons/clapperboard';
import Coffee from '@lucide/svelte/icons/coffee';
import Dumbbell from '@lucide/svelte/icons/dumbbell';
import Fuel from '@lucide/svelte/icons/fuel';
import Gamepad2 from '@lucide/svelte/icons/gamepad-2';
import Gift from '@lucide/svelte/icons/gift';
import GraduationCap from '@lucide/svelte/icons/graduation-cap';
import Guitar from '@lucide/svelte/icons/guitar';
import HandHeart from '@lucide/svelte/icons/hand-heart';
import HeartPulse from '@lucide/svelte/icons/heart-pulse';
import House from '@lucide/svelte/icons/house';
import KeyRound from '@lucide/svelte/icons/key-round';
import Landmark from '@lucide/svelte/icons/landmark';
import MountainSnow from '@lucide/svelte/icons/mountain-snow';
import ParkingMeter from '@lucide/svelte/icons/parking-meter';
import PawPrint from '@lucide/svelte/icons/paw-print';
import Pill from '@lucide/svelte/icons/pill';
import Plane from '@lucide/svelte/icons/plane';
import Scissors from '@lucide/svelte/icons/scissors';
import ShieldCheck from '@lucide/svelte/icons/shield-check';
import Shirt from '@lucide/svelte/icons/shirt';
import ShoppingBag from '@lucide/svelte/icons/shopping-bag';
import ShoppingCart from '@lucide/svelte/icons/shopping-cart';
import Smartphone from '@lucide/svelte/icons/smartphone';
import SprayCan from '@lucide/svelte/icons/spray-can';
import Tag from '@lucide/svelte/icons/tag';
import Ticket from '@lucide/svelte/icons/ticket';
import TrainFront from '@lucide/svelte/icons/train-front';
import TreePalm from '@lucide/svelte/icons/tree-palm';
import Utensils from '@lucide/svelte/icons/utensils';
import Wifi from '@lucide/svelte/icons/wifi';
import Wine from '@lucide/svelte/icons/wine';
import Wrench from '@lucide/svelte/icons/wrench';
import Zap from '@lucide/svelte/icons/zap';

import { m } from '#lib/paraglide/messages.js';

import type { CategoryKey } from './categories.js';

export const CATEGORY_ICONS = {
	basket: { icon: ShoppingCart, label: m.category_icon_basket },
	restaurant: { icon: Utensils, label: m.category_icon_restaurant },
	bus: { icon: Bus, label: m.category_icon_bus },
	bed: { icon: Bed, label: m.category_icon_bed },
	ticket: { icon: Ticket, label: m.category_icon_ticket },
	bag: { icon: ShoppingBag, label: m.category_icon_bag },
	home: { icon: House, label: m.category_icon_home },
	key: { icon: KeyRound, label: m.category_icon_key },
	bolt: { icon: Zap, label: m.category_icon_bolt },
	health: { icon: HeartPulse, label: m.category_icon_health },
	gift: { icon: Gift, label: m.category_icon_gift },
	tag: { icon: Tag, label: m.category_icon_tag },
	fuel: { icon: Fuel, label: m.category_icon_fuel },
	car: { icon: Car, label: m.category_icon_car },
	parking: { icon: ParkingMeter, label: m.category_icon_parking },
	plane: { icon: Plane, label: m.category_icon_plane },
	train: { icon: TrainFront, label: m.category_icon_train },
	bike: { icon: Bike, label: m.category_icon_bike },
	coffee: { icon: Coffee, label: m.category_icon_coffee },
	drinks: { icon: Wine, label: m.category_icon_drinks },
	ski: { icon: MountainSnow, label: m.category_icon_ski },
	beach: { icon: TreePalm, label: m.category_icon_beach },
	sport: { icon: Dumbbell, label: m.category_icon_sport },
	music: { icon: Guitar, label: m.category_icon_music },
	culture: { icon: Landmark, label: m.category_icon_culture },
	pet: { icon: PawPrint, label: m.category_icon_pet },
	child: { icon: Baby, label: m.category_icon_child },
	education: { icon: GraduationCap, label: m.category_icon_education },
	phone: { icon: Smartphone, label: m.category_icon_phone },
	wifi: { icon: Wifi, label: m.category_icon_wifi },
	tools: { icon: Wrench, label: m.category_icon_tools },
	cleaning: { icon: SprayCan, label: m.category_icon_cleaning },
	clothes: { icon: Shirt, label: m.category_icon_clothes },
	haircut: { icon: Scissors, label: m.category_icon_haircut },
	pharmacy: { icon: Pill, label: m.category_icon_pharmacy },
	donation: { icon: HandHeart, label: m.category_icon_donation },
	insurance: { icon: ShieldCheck, label: m.category_icon_insurance },
	camera: { icon: Camera, label: m.category_icon_camera },
	game: { icon: Gamepad2, label: m.category_icon_game },
	film: { icon: Clapperboard, label: m.category_icon_film }
} as const;

export type CategoryIconKey = keyof typeof CATEGORY_ICONS;

/** The icon of each built-in category of servers before 0.1.0-rc.15. */
export const BUILT_IN_ICONS: Record<CategoryKey, CategoryIconKey> = {
	groceries: 'basket',
	restaurants: 'restaurant',
	transport: 'bus',
	accommodation: 'bed',
	activities: 'ticket',
	shopping: 'bag',
	household: 'home',
	rent: 'key',
	utilities: 'bolt',
	health: 'health',
	gifts: 'gift',
	other: 'tag'
};

/** The icon to show for [key], `tag` for keys this version does not know. */
export function iconKey(key: string | null | undefined): CategoryIconKey {
	return key != null && key in CATEGORY_ICONS ? (key as CategoryIconKey) : 'tag';
}
