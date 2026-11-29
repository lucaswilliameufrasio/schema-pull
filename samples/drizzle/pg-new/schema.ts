import { pgTable, unique, bigint, varchar, boolean, timestamp, index, foreignKey, numeric, text } from "drizzle-orm/pg-core"
import { sql } from "drizzle-orm"



export const customers = pgTable("customers", {
	// You can use { mode: "bigint" } if numbers are exceeding js number limitations
	id: bigint({ mode: "number" }).primaryKey().generatedByDefaultAsIdentity({ name: "customers_id_seq", startWith: 1, increment: 1, minValue: 1, maxValue: 9223372036854775807, cache: 1 }),
	name: varchar({ length: 120 }).notNull(),
	email: varchar({ length: 180 }),
	active: boolean().default(true).notNull(),
	created_at: timestamp({ withTimezone: true, mode: 'string' }).defaultNow().notNull(),
}, (table) => [
	unique("customers_email_key").on(table.email),
]);

export const orders = pgTable("orders", {
	// You can use { mode: "bigint" } if numbers are exceeding js number limitations
	id: bigint({ mode: "number" }).primaryKey().generatedByDefaultAsIdentity({ name: "orders_id_seq", startWith: 1, increment: 1, minValue: 1, maxValue: 9223372036854775807, cache: 1 }),
	// You can use { mode: "bigint" } if numbers are exceeding js number limitations
	customer_id: bigint({ mode: "number" }).notNull(),
	total: numeric({ precision: 12, scale:  2 }).notNull(),
	note: text(),
	created_at: timestamp({ withTimezone: true, mode: 'string' }).defaultNow().notNull(),
}, (table) => [
	index("orders_customer_id_idx").using("btree", table.customer_id.asc().nullsLast().op("int8_ops")),
	foreignKey({
			columns: [table.customer_id],
			foreignColumns: [customers.id],
			name: "orders_customer_id_fkey"
		}),
]);
